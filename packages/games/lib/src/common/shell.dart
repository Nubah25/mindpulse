import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core.dart';
import 'haptics.dart';
import 'host.dart';
import 'look.dart';
import 'sound.dart';

/// A soft stat for the end sheet ("6 pairs found", "2 min"). Never a score to beat, never "you lost".
typedef SoftStat = (String label, String value);

/// What a game uses from its shell: pause state, sound, haptics, progress, and how to finish.
class ShellController extends ChangeNotifier {
  ShellController._(this._shell, GameSettingsData settings)
      : sound = GameSound(settings, gain: _shell.widget.ctx.host.softerEffects ? 0.5 : 1),
        haptics = GameHaptics(enabled: settings.hapticsOn);

  final _GameShellState _shell;
  final GameSound sound;
  final GameHaptics haptics;
  final paused = ValueNotifier(false);

  Map<String, dynamic>? _latest;

  /// The game's latest saved progress — from this visit (e.g. before "Play again"), or from last time.
  Map<String, dynamic>? get savedProgress => _latest ?? _shell.widget.ctx.host.progress;

  /// Save the game's in-progress state (the host syncs it between phone and web).
  void saveProgress(Map<String, dynamic> state) {
    _latest = state;
    _shell.widget.ctx.host.onProgress?.call(state);
  }

  /// How the game reports where it is if the person leaves early (for the session log and the end sheet).
  /// Returning null means there's nothing to log (e.g. Candy Bloom's garden path, between levels).
  void setPartial(GameResult? Function() partial, {List<SoftStat> Function()? stats}) {
    _shell._partial = partial;
    _shell._partialStats = stats;
  }

  /// The game is finished: show the end sheet (warm message, soft stats, Play again / Back to games).
  void finish(GameResult result, {List<SoftStat> stats = const [], String? message}) => _shell._finish(result, stats, message, completed: true);

  /// A part of the game is done (a Candy Bloom level): log it as its own session and keep playing, no end sheet.
  /// The session clock starts over for the next part.
  void logSession(GameResult result) => _shell._logPart(result);
}

/// The frame every game runs in (all five games): a top bar (back, title, sound, pause), a pause sheet (Resume ·
/// How to play · volumes · Restart · Exit), an end sheet (a warm line, soft stats, an optional "How do you feel
/// now?" at most twice a day, Play again · Back to games), session timing, auto-pause when the app or tab goes to
/// the background, and back = pause first, then exit. No fail screens, timers that punish, lives or rankings.
class GameShell extends StatefulWidget {
  const GameShell({
    super.key,
    required this.ctx,
    required this.gameId,
    required this.title,
    required this.howToPlay,
    required this.builder,
    this.mode,
    this.background,
    this.toggles = const {},
  });

  final GameContext ctx;
  /// The game's id: its logo shows in the top bar and on the end sheet.
  final String gameId;
  final String title;
  final String howToPlay;
  final String? mode;

  final Color? background;

  /// The game's own on/off settings for the pause sheet (option key → label), saved in the settings' `options`
  /// (e.g. Fresh Slash's "Tap to slice").
  final Map<String, String> toggles;
  final Widget Function(BuildContext context, ShellController shell) builder;

  /// Leaving within this time logs the session and closes straight away; after it, the end sheet comes first.
  static const endSheetAfter = Duration(seconds: 30);

  /// How often the session so far goes to the host as a draft ([GameHost.onCheckpoint]).
  static const checkpointEvery = Duration(seconds: 15);

  @override
  State<GameShell> createState() => _GameShellState();
}

enum _Sheet { none, pause, end, howTo }

class _GameShellState extends State<GameShell> with WidgetsBindingObserver {
  late GameSettingsData settings = widget.ctx.host.startMuted ? widget.ctx.host.settings.copyWith(soundOn: false) : widget.ctx.host.settings;

  /// Muted only because the phone is on silent; cleared once the person touches the sound switch.
  late bool _silentStart = widget.ctx.host.startMuted;
  late final ShellController controller = ShellController._(this, settings);
  DateTime startedAt = clock.now();
  int generation = 0;
  // First launch: "How to play" first (the game waits behind it).
  late _Sheet sheet = widget.ctx.host.firstLaunch ? _Sheet.howTo : _Sheet.none;
  bool showHowTo = false;
  GameResult? Function()? _partial;
  List<SoftStat> Function()? _partialStats;

  // The end sheet.
  GameResult? _ended;
  List<SoftStat> _stats = const [];
  String? _message;
  int? _feeling;
  bool _recorded = false;
  Timer? _checkpoints;
  /// "How do you feel now?" prompts left today (at most two a day across all games).
  late int _feelingLeft = widget.ctx.host.feelingPromptsLeft;

  GameContext get c => widget.ctx;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    WidgetsBinding.instance.addObserver(this);
    if (sheet == _Sheet.howTo) controller.paused.value = true;
    if (c.host.onCheckpoint != null) _checkpoints = Timer.periodic(GameShell.checkpointEvery, (_) => _checkpoint());
  }

  @override
  void dispose() {
    _checkpoints?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    WidgetsBinding.instance.removeObserver(this);
    controller.sound.dispose();
    controller.paused.dispose();
    controller.dispose();
    super.dispose();
  }

  /// The app went to the background, a call came in, or the browser tab was hidden: pause.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden || state == AppLifecycleState.inactive) {
      if (sheet == _Sheet.none) _pause();
      _checkpoint(); // the tab or app may not come back
    }
  }

  /// The session so far, for the host to keep as a draft. On the end sheet that's the finished result (until it's
  /// logged); otherwise what the game has done up to now.
  void _checkpoint() {
    final send = c.host.onCheckpoint;
    if (send == null || !mounted) return;
    final r = sheet == _Sheet.end ? (_recorded ? null : _ended) : _withMetricsOrNull(_partialResult());
    if (r != null) send(r);
  }

  int get _seconds => clock.now().difference(startedAt).inSeconds;

  void _pause() {
    controller.paused.value = true;
    controller.sound.pause();
    setState(() {
      sheet = _Sheet.pause;
      showHowTo = false;
    });
  }

  void _resume() {
    controller.paused.value = false;
    controller.sound.resume();
    setState(() => sheet = _Sheet.none);
  }

  GameResult _withShellMetrics(GameResult r) => r.copyWith(
        metrics: {...r.metrics, 'sessionLengthS': _seconds},
        mode: r.mode ?? widget.mode ?? widget.ctx.mode,
      );

  void _finish(GameResult? result, List<SoftStat> stats, String? message, {required bool completed}) {
    controller.paused.value = true;
    controller.sound.play('fx_finish');
    controller.haptics.bump();
    setState(() {
      _ended = _withMetricsOrNull(result);
      _stats = stats;
      _message = message;
      _feeling = null;
      _recorded = false;
      sheet = _Sheet.end;
    });
  }

  GameResult? _partialResult() => _partial == null ? const GameResult(completed: false, metrics: {}) : _partial!();

  GameResult? _withMetricsOrNull(GameResult? r) => r == null ? null : _withShellMetrics(r);

  void _logPart(GameResult result) {
    c.host.onSession(_withShellMetrics(result));
    startedAt = clock.now();
  }

  /// Log this session once (with the feeling, if answered).
  void _record() {
    if (_recorded || _ended == null) return;
    _recorded = true;
    if (_feeling != null) _feelingLeft--;
    c.host.onSession(_feeling == null ? _ended! : _ended!.copyWith(feelingAfter: _feeling));
  }

  /// Back / Exit: a short visit just closes (and is logged as unfinished); after a while, the end sheet first.
  void _leave() {
    if (sheet == _Sheet.end) {
      _record();
      c.host.onExit();
      return;
    }
    if (clock.now().difference(startedAt) < GameShell.endSheetAfter) {
      _ended = _withMetricsOrNull(_partialResult());
      _record();
      c.host.onExit();
      return;
    }
    _finish(_partialResult(), _partialStats?.call() ?? const [], c.t('Thanks for taking a moment for yourself.', 'নিজের জন্য একটু সময় দেওয়ার জন্য ধন্যবাদ।'), completed: false);
  }

  void _restart({bool record = false}) {
    if (record) _record();
    controller.paused.value = false;
    controller.sound.resume();
    setState(() {
      generation++;
      startedAt = clock.now();
      sheet = _Sheet.none;
      _ended = null;
      _partial = null;
      _partialStats = null;
    });
  }

  void _setSettings(GameSettingsData s) {
    setState(() => settings = s);
    controller.sound.update(s);
    controller.haptics.enabled = s.hapticsOn;
    // Muted by the phone's silent mode: other changes are saved, but not that mute.
    c.host.onSettingsChanged?.call(_silentStart ? s.copyWith(soundOn: c.host.settings.soundOn) : s);
  }

  /// The sound switch (top bar and pause sheet).
  void _setSound(bool on) {
    _silentStart = false;
    _setSettings(settings.copyWith(soundOn: on));
  }

  /// In the browser, Escape reaches the game once it has focus, so it does what back does on a phone. A dialog or
  /// menu open on top closes itself first.
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return false;
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return false;
    _back();
    return true;
  }

  /// Back (and Escape on a keyboard): the pause sheet first; a second back leaves.
  void _back() {
    if (sheet == _Sheet.none) return _pause();
    if (sheet == _Sheet.howTo) return _resume();
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Material(
        color: widget.background ?? Calm.sand,
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _topBar(),
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: KeyedSubtree(key: ValueKey(generation), child: Builder(builder: (ctx) => widget.builder(ctx, controller)))),
                if (sheet != _Sheet.none) Positioned.fill(child: _scrim()),
                if (sheet == _Sheet.pause) Align(alignment: Alignment.bottomCenter, child: _pauseSheet()),
                if (sheet == _Sheet.end) Align(alignment: Alignment.bottomCenter, child: _endSheet()),
                if (sheet == _Sheet.howTo) Align(alignment: Alignment.bottomCenter, child: _howToSheet()),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _topBar() {
    final muted = !settings.soundOn;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Row(children: [
        IconButton(tooltip: c.t('Back', 'ফিরে যান'), iconSize: 26, onPressed: sheet == _Sheet.none ? _pause : _leave, icon: const Icon(Icons.arrow_back_rounded, color: Calm.sageDeep)),
        GameLogo(widget.gameId, size: 28),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Calm.sageDeep)),
          ),
        ),
        IconButton(
          tooltip: muted ? c.t('Sound off — turn on', 'শব্দ বন্ধ — চালু করুন') : c.t('Sound on — turn off', 'শব্দ চালু — বন্ধ করুন'),
          iconSize: 26,
          onPressed: () => _setSound(muted),
          icon: Icon(muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Calm.sageDeep),
        ),
        IconButton(
          tooltip: c.t('Pause', 'বিরতি'),
          iconSize: 26,
          onPressed: sheet == _Sheet.none ? _pause : null,
          icon: const Icon(Icons.pause_circle_outline_rounded, color: Calm.sageDeep),
        ),
      ]),
    );
  }

  /// The dimmed backdrop (tap to resume). Hidden from screen readers — it would read as an unlabelled button over
  /// the whole screen (and, on the web, sit on top of the sheet's buttons); "Resume" is the accessible way back.
  Widget _scrim() => ExcludeSemantics(
        child: GestureDetector(
          onTap: sheet == _Sheet.pause || sheet == _Sheet.howTo ? _resume : null,
          child: Container(color: Colors.black.withValues(alpha: 0.28)),
        ),
      );

  /// A sheet over the game. A plain labelled container in the semantics tree (not a route scope: on the web a
  /// route scope becomes a full-screen layer that would sit over the sheet's own buttons).
  Widget _panel({required List<Widget> children, required String label}) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 24, offset: Offset(0, 8))],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      );

  Widget _pauseSheet() {
    final title = c.t('Paused', 'বিরতি');
    return _panel(label: title, children: [
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Calm.ink)),
      const SizedBox(height: 12),
      CalmButton(label: c.t('Resume', 'আবার খেলুন'), icon: Icons.play_arrow_rounded, onPressed: _resume),
      const SizedBox(height: 8),
      CalmButton(secondary: true, label: c.t('How to play', 'কীভাবে খেলবেন'), icon: Icons.help_outline_rounded, onPressed: () => setState(() => showHowTo = !showHowTo)),
      if (showHowTo) Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 4), child: Text(widget.howToPlay, style: const TextStyle(fontSize: 16, height: 1.5, color: Calm.ink))),
      const SizedBox(height: 12),
      // One sound setting, the same one as the top bar's switch and the Games hub's.
      Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(c.t('Sound', 'শব্দ'), style: const TextStyle(fontSize: 16, color: Calm.ink)),
          value: settings.soundOn,
          activeThumbColor: Calm.sage,
          onChanged: _setSound,
        ),
      ),
      _volume(c.t('Volume', 'ভলিউম'), settings.volume, (v) => settings.copyWith(volume: v)),
      for (final MapEntry(:key, :value) in widget.toggles.entries)
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(value, style: const TextStyle(fontSize: 16, color: Calm.ink)),
            value: settings.options[key] == true,
            activeThumbColor: Calm.sage,
            onChanged: (v) => _setSettings(settings.copyWith(options: {...settings.options, key: v})),
          ),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: CalmButton(secondary: true, label: c.t('Restart', 'আবার শুরু'), icon: Icons.replay_rounded, onPressed: _restart)),
        const SizedBox(width: 8),
        Expanded(child: CalmButton(secondary: true, label: c.t('Exit', 'বের হন'), icon: Icons.logout_rounded, onPressed: _leave)),
      ]),
    ]);
  }

  /// A volume slider: moves live; the new volume is applied and saved when the finger lifts.
  /// Shown by itself the first time a game is opened.
  Widget _howToSheet() {
    final title = c.t('How to play', 'কীভাবে খেলবেন');
    return _panel(label: title, children: [
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Calm.ink)),
      const SizedBox(height: 10),
      Text(widget.howToPlay, style: const TextStyle(fontSize: 16, height: 1.5, color: Calm.ink)),
      const SizedBox(height: 16),
      CalmButton(label: c.t("Let's play", 'খেলা শুরু করি'), icon: Icons.play_arrow_rounded, onPressed: _resume),
    ]);
  }

  Widget _volume(String label, double value, GameSettingsData Function(double v) withValue) => Row(children: [
        SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 15, color: Calm.ink))),
        Expanded(
          child: Slider(
            value: value.clamp(0, 1),
            onChanged: settings.soundOn ? (v) => setState(() => settings = withValue(v)) : null,
            onChangeEnd: settings.soundOn ? (v) => _setSettings(withValue(v)) : null,
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()}%',
            activeColor: Calm.sage,
          ),
        ),
      ]);

  Widget _endSheet() {
    final ended = _ended;
    final completed = ended?.completed ?? false;
    final message = _message ?? (completed ? c.t('Lovely — well done.', 'চমৎকার — খুব ভালো করেছেন।') : c.t('Thanks for taking a moment for yourself.', 'নিজের জন্য একটু সময় দেওয়ার জন্য ধন্যবাদ।'));
    return _panel(label: message, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        GameLogo(widget.gameId, size: 36),
        const SizedBox(width: 10),
        Flexible(child: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Calm.sageDeep))),
      ]),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w600, color: Calm.ink)),
      if (_stats.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
          for (final (label, value) in _stats)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Calm.sageLight, borderRadius: BorderRadius.circular(16)),
              child: Text('${c.digits(value)} $label', style: const TextStyle(fontSize: 15, color: Calm.sageDeep, fontWeight: FontWeight.w600)),
            ),
        ]),
      ],
      if (_feelingLeft > 0 && _ended != null) ...[const SizedBox(height: 16), _feelingRow()],
      const SizedBox(height: 16),
      CalmButton(label: c.t('Play again', 'আবার খেলুন'), icon: Icons.replay_rounded, onPressed: () => _restart(record: true)),
      const SizedBox(height: 8),
      CalmButton(secondary: true, label: c.t('Back to games', 'গেমে ফিরে যান'), icon: Icons.grid_view_rounded, onPressed: _leave),
    ]);
  }

  /// "How do you feel now?" — five faces, skippable (just don't pick one).
  Widget _feelingRow() {
    final faces = [
      (Icons.sentiment_very_dissatisfied_rounded, c.t('Low', 'খারাপ')),
      (Icons.sentiment_dissatisfied_rounded, c.t('Not great', 'তেমন ভালো না')),
      (Icons.sentiment_neutral_rounded, c.t('Okay', 'মোটামুটি')),
      (Icons.sentiment_satisfied_rounded, c.t('Good', 'ভালো')),
      (Icons.sentiment_very_satisfied_rounded, c.t('Great', 'খুব ভালো')),
    ];
    return Column(children: [
      Text(c.t('How do you feel now? (optional)', 'এখন কেমন লাগছে? (ঐচ্ছিক)'), style: const TextStyle(fontSize: 16, color: Calm.ink)),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < faces.length; i++)
          Semantics(
            container: true,
            button: true,
            selected: _feeling == i + 1,
            label: faces[i].$2,
            // The tap lives on this node too: excludeSemantics hides the InkWell's own tap from screen readers.
            onTap: () => setState(() => _feeling = _feeling == i + 1 ? null : i + 1),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => setState(() => _feeling = _feeling == i + 1 ? null : i + 1),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(faces[i].$1, size: 36, color: _feeling == i + 1 ? Calm.sage : Calm.ink.withValues(alpha: 0.45)),
              ),
            ),
          ),
      ]),
    ]);
  }
}
