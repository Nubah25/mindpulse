import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';

import '../safebox/safebox_item.dart' show SafeboxSuggestionCard;
import '../../core/dial.dart';
import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../companion/widgets/support_bar.dart';
import '../music/music_api.dart';
import '../music/player.dart';
import '../support/emergency_screen.dart';

/// One extra card shown under an assistant reply (support options / Safe Box).
class _Notice {
  _Notice({required this.crisis, required this.fallback, this.distress = false, this.safeboxKind, this.hasSafebox = false, this.support, this.eventId});
  final bool crisis;
  final bool fallback;
  /// The person's message showed distress — show support even if only the reply failed.
  final bool distress;
  final String? safeboxKind;
  final bool hasSafebox;
  final EmergencySupport? support;
  final String? eventId;
}

/// AI companion. History is stored server-side, so it continues the latest
/// conversation — including one started on the web portal.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  final Map<String, _Notice> _notices = {}; // keyed by assistant message id
  final Map<String, String> _musicCards = {}; // assistant message id → mood of the mix to offer
  String? _convId;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  Api get _api => ref.read(apiProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLatest();
  }

  /// The keyboard opening shrinks the list: keep the newest message in view.
  @override
  void didChangeMetrics() => _scrollToEnd();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _loadFailed = false;

  Future<void> _retryLoad() {
    setState(() {
      _loading = true;
      _error = null;
    });
    return _loadLatest();
  }

  Future<void> _loadLatest() async {
    _loadFailed = false;
    try {
      final list = await _api.chat.listConversations() ?? const [];
      if (list.isNotEmpty) {
        final conv = await _api.chat.getConversation(list.first.id);
        _convId = conv?.id;
        _messages.addAll(conv?.messages ?? const []);
      }
    } catch (e) {
      if (!mounted) return;
      _loadFailed = true;
      _error = friendlyError(e, ref.read(tProvider));
    }
    if (mounted) setState(() => _loading = false);
    _scrollToEnd();
  }

  Future<void> _newConversation() async {
    if (_sending || _messages.isEmpty) return; // an empty conversation is already a new one
    final t = ref.read(tProvider);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final conv = await _api.chat.createConversation(
        createConversationRequest: CreateConversationRequest(source_: CreateConversationRequestSource_Enum.fromJson('mobile')),
      );
      _update(() {
        _convId = conv!.id;
        _messages.clear();
        _notices.clear();
        _musicCards.clear();
      });
    } catch (e) {
      _update(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Changes what is shown; after the person has left the screen there is nothing left to redraw.
  void _update(VoidCallback f) => mounted ? setState(f) : f();

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final t = ref.read(tProvider);
    // The reply keeps arriving if the person leaves meanwhile, and a support event in it must still count:
    // these outlive the screen.
    final api = _api;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _sending = true;
      _error = null;
    });
    _input.clear();
    try {
      if (_convId == null) {
        final conv = await api.chat.createConversation(
          createConversationRequest: CreateConversationRequest(source_: CreateConversationRequestSource_Enum.fromJson('mobile')),
        );
        _convId = conv!.id;
      }
      // Stream the reply: the user's message appears at once, the reply grows as words arrive.
      final watch = Stopwatch()..start();
      int? firstMs;
      final bot = ChatMessage(id: 'pending-${DateTime.now().microsecondsSinceEpoch}', role: ChatMessageRoleEnum.assistant, content: '', createdAt: DateTime.now(), crisisFlag: false);
      Map<String, dynamic> meta = const {};
      Map<String, dynamic>? done;
      var lastPaint = DateTime.fromMillisecondsSinceEpoch(0);
      _update(() => _messages.add(ChatMessage(id: 'pending-user', role: ChatMessageRoleEnum.user, content: text, createdAt: DateTime.now(), crisisFlag: false)));
      await for (final ev in api.streamChat(_convId!, text)) {
        switch (ev.event) {
          case 'meta':
            meta = ev.data;
            _update(() => _messages[_messages.length - 1] = ChatMessage.fromJson(ev.data['userMessage'])!);
            // Home may already be showing: it looks for support events again and opens Emergency Support itself.
            if (!mounted && ev.data['supportEvent'] != null) container.invalidate(pendingSupportProvider);
          case 'delta':
            firstMs ??= watch.elapsedMilliseconds;
            if (!_messages.contains(bot)) _messages.add(bot);
            bot.content += ev.data['text'] as String;
            // Repaint at most every ~50 ms while text streams in.
            if (DateTime.now().difference(lastPaint).inMilliseconds >= 50) {
              lastPaint = DateTime.now();
              _update(() {});
              _scrollToEnd();
            }
          case 'reset':
            if (!_messages.contains(bot)) _messages.add(bot);
            _update(() => bot.content = ev.data['text'] as String);
          case 'done':
            done = ev.data;
        }
      }
      if (kDebugMode) debugPrint('[chat] first text ${firstMs ?? -1} ms, total ${watch.elapsedMilliseconds} ms');
      final d = done ?? const {};
      final reply = ChatMessage.fromJson(d['assistantMessage'])!;
      final riskLevel = (d['riskLevel'] ?? meta['riskLevel']) as String?;
      final crisis = riskLevel == 'crisis';
      final fallback = d['fallback'] == true;
      final sbJson = meta['safeboxSuggestion'] as Map<String, dynamic>?;
      final eventJson = (d['supportEvent'] ?? meta['supportEvent']) as Map<String, dynamic>?;
      _update(() {
        _messages.remove(bot);
        _messages.add(reply);
        if (crisis || fallback || sbJson != null) {
          _notices[reply.id] = _Notice(
            crisis: crisis,
            fallback: fallback,
            distress: crisis || riskLevel == 'concern' || eventJson != null,
            safeboxKind: sbJson?['kind'] as String?,
            hasSafebox: sbJson != null,
            support: EmergencySupport.fromJson(d['support'] ?? meta['support']),
            eventId: eventJson?['id'] as String?,
          );
        }
        // They asked for music (or said yes to it): a card that plays a mood mix right here.
        final musicMood = d['musicMood'];
        if (musicMood is String && !crisis && !fallback) _musicCards[reply.id] = musicMood;
      });
      if (eventJson != null) container.invalidate(pendingSupportProvider);
      // A crisis opens Emergency Support straight away (same as on the web).
      if (eventJson?['level'] == 'emergency' && mounted) context.push('/support?event=${eventJson!['id']}');
    } on ApiException catch (e) {
      _messages.removeWhere((m) => m.id.startsWith('pending'));
      if (!mounted) return;
      _input.text = text; // keep what they wrote
      setState(() => _error = e.code == 429 ? t('chat.rateLimited') : friendlyError(e, t));
    } catch (e) {
      _messages.removeWhere((m) => m.id.startsWith('pending'));
      if (!mounted) return;
      _input.text = text;
      setState(() => _error = friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  /// "Try again" on a failed reply: the server regenerates it without posting the message twice.
  Future<void> _retry(String failedId) async {
    if (_convId == null || _sending) return;
    final t = ref.read(tProvider);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final r = (await _api.chat.retryChatReply(_convId!))!;
      _update(() {
        final i = _messages.indexWhere((m) => m.id == failedId);
        if (i >= 0) _messages[i] = r.assistantMessage;
        _notices.remove(failedId);
        if (r.fallback) _notices[r.assistantMessage.id] = _Notice(crisis: false, fallback: true, support: r.support);
      });
    } catch (e) {
      _update(() => _error = e is ApiException && e.code == 429 ? t('chat.rateLimited') : friendlyError(e, t));
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final waiting = _sending && (_messages.isEmpty || _messages.last.role.toJson() == 'user');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // The status bar matches the header (light or dark icons as the theme needs).
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: scheme.surface),
      child: Column(children: [
        _CompanionHeader(title: t('chat.title'), subtitle: t('chat.status'), newChatLabel: t('chat.newChat'), onNewChat: _sending ? null : _newConversation),
        // Safety shortcuts: a fixed row under the header, never over the messages (const: not rebuilt per token).
        const SupportBar(),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Semantics(
                  liveRegion: true,
                  child: ListView(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(t('chat.subtitle'), textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ),
                    if (_messages.isEmpty) _Bubble(text: t('chat.empty'), mine: false, label: t('chat.companion')),
                    for (var i = 0; i < _messages.length; i++) ...[
                      // A little more room between turns than within one person's run of messages.
                      if (i > 0) SizedBox(height: _messages[i].role == _messages[i - 1].role ? 6 : 14),
                      _Bubble(
                        text: _messages[i].content,
                        mine: _messages[i].role.toJson() == 'user',
                        label: _messages[i].role.toJson() == 'user' ? t('chat.you') : t('chat.companion'),
                        time: _messages[i].id.startsWith('pending') ? null : _messages[i].createdAt,
                      ),
                      if (_notices[_messages[i].id] != null)
                        _NoticeCard(
                          notice: _notices[_messages[i].id]!,
                          t: t,
                          onRetry: _notices[_messages[i].id]!.fallback && !_sending && _messages[i].id == _messages.last.id ? () => _retry(_messages[i].id) : null,
                        ),
                      if (_musicCards[_messages[i].id] != null) MusicCard(mood: _musicCards[_messages[i].id]!),
                    ],
                    if (waiting) ...[const SizedBox(height: 14), _TypingBubble(label: t('chat.thinking'))],
                  ]),
                ),
        ),
        if (_error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: ErrorBanner(_error!, onRetry: _loadFailed && _messages.isEmpty ? _retryLoad : null)),
        _Composer(controller: _input, hint: t('chat.placeholder'), sendLabel: t('chat.send'), sending: _sending, onSend: _send),
      ]),
    );
  }
}

/// App-bar-style header: a small friendly avatar, the title and a "here for you" line, and New conversation.
class _CompanionHeader extends StatelessWidget {
  const _CompanionHeader({required this.title, required this.subtitle, required this.newChatLabel, required this.onNewChat});
  final String title, subtitle, newChatLabel;
  final VoidCallback? onNewChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(children: [
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF3E8A84), MpColors.sage], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: const Icon(Icons.spa_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Semantics(header: true, child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.2))),
              const SizedBox(height: 2),
              Row(children: [
                // A small "online" dot, drawn (the "●" in the shared string isn't in every font).
                Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: dark ? const Color(0xFF9CCFC4) : MpColors.sage)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(subtitle.replaceFirst(RegExp(r'^●\s*'), ''), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: dark ? const Color(0xFF9CCFC4) : MpColors.sage, fontWeight: FontWeight.w600)),
                ),
              ]),
            ]),
          ),
          IconButton(tooltip: newChatLabel, onPressed: onNewChat, icon: const Icon(Icons.add_comment_outlined)),
        ]),
      ),
    );
  }
}

/// Rounded input (up to ~5 lines) with a send button that is muted when there is nothing to send.
class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.hint, required this.sendLabel, required this.sending, required this.onSend});
  final TextEditingController controller;
  final String hint, sendLabel;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: hint,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: scheme.outlineVariant)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: scheme.outlineVariant)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: scheme.primary, width: 1.5)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Rebuilds only the button as the text changes, not the whole chat.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) {
                final ready = value.text.trim().isNotEmpty && !sending;
                return Tooltip(
                  message: sendLabel,
                  child: Semantics(
                    container: true,
                    button: true,
                    enabled: ready,
                    label: sendLabel,
                    excludeSemantics: true,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: ready ? scheme.primary : scheme.surfaceContainerHighest),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: ready ? onSend : null,
                          child: Icon(Icons.send_rounded, color: ready ? scheme.onPrimary : scheme.onSurfaceVariant.withValues(alpha: 0.7)),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ]),
        ),
      ),
    );
  }
}

/// Three gently pulsing dots in a companion bubble while the first words of the reply are on their way.
class _TypingBubble extends StatefulWidget {
  const _TypingBubble({required this.label});
  final String label;

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(color: _companionBubble(context), borderRadius: _bubbleRadius(mine: false)),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Container(
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.35 + 0.55 * _dot(_c.value, i)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  /// Each dot brightens in turn.
  static double _dot(double v, int i) {
    final x = (v - i * 0.2) % 1.0;
    return x < 0.4 ? (x < 0.2 ? x / 0.2 : (0.4 - x) / 0.2) : 0;
  }
}

/// Companion bubbles: a soft surface tone, clearly different from the person's sage bubbles.
Color _companionBubble(BuildContext context) {
  final theme = Theme.of(context);
  return theme.brightness == Brightness.dark ? theme.colorScheme.surfaceContainerHigh : const Color(0xFFEDF2F0);
}

/// 18 dp corners, with a smaller one on the sender's side.
BorderRadius _bubbleRadius({required bool mine}) => BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 6),
      bottomRight: Radius.circular(mine ? 6 : 18),
    );

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine, required this.label, this.time});
  final String text;
  final bool mine;
  final String label;
  final DateTime? time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = time?.toLocal();
    final stamp = local == null ? null : '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: mine ? MpColors.sage : _companionBubble(context), borderRadius: _bubbleRadius(mine: mine)),
          child: Text(text, style: TextStyle(fontSize: 16, height: 1.45, color: mine ? Colors.white : theme.colorScheme.onSurface)),
        ),
        if (stamp != null)
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 6, right: 6),
            child: Text(stamp, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
      ]),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.t, this.onRetry});
  final _Notice notice;
  final Translate t;
  final VoidCallback? onRetry;


  @override
  Widget build(BuildContext context) {
    final n = notice;
    final s = n.support;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (n.fallback)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
              Text(t('chat.fallbackNote'), style: const TextStyle(fontStyle: FontStyle.italic)),
              if (onRetry != null) OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(t('chat.tryAgain'))),
            ]),
          ),
        if (n.hasSafebox && !n.crisis)
          SafeboxSuggestionCard(kind: n.safeboxKind, emptyTitle: t('emergency.openSafebox'), emptyBody: t('chat.safeboxEmpty')),
        if ((n.crisis || (n.fallback && n.distress)) && s != null)
          Card(
            color: MpColors.roseLight,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t('chat.supportTitle'), style: const TextStyle(color: MpColors.rose, fontWeight: FontWeight.w600, fontSize: 17)),
                const SizedBox(height: 12),
                if (s.emergencyContacts.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () => dial(context, s.emergencyContacts.first.phone),
                    icon: const Icon(Icons.call),
                    label: Text(t('emergency.callTrusted', {'name': s.emergencyContacts.first.name})),
                  ),
                if (s.emergencyNumber != null) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: MpColors.rose),
                    onPressed: () => dial(context, s.emergencyNumber!),
                    child: Text(t('emergency.callEmergency', {'number': s.emergencyNumber})),
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => context.push(n.eventId != null ? '/support?event=${n.eventId}' : '/support'),
                  child: Text(t('chat.openSupport')),
                ),
                if (n.crisis) ...[const SizedBox(height: 12), const Disclaimer()],
              ]),
            ),
          ),
      ]),
    );
  }
}

/// "🌊 Anxious · a mix for you  ▶ Play" — starts the mood mix in the mini-player without leaving the chat.
class MusicCard extends ConsumerStatefulWidget {
  const MusicCard({super.key, required this.mood});
  final String mood;
  @override
  ConsumerState<MusicCard> createState() => _MusicCardState();
}

class _MusicCardState extends ConsumerState<MusicCard> {
  bool busy = false;

  Future<void> _play() async {
    setState(() => busy = true);
    try {
      final mix = await ref.read(musicRepoProvider).mix(widget.mood);
      if (!mounted) return;
      if (mix.supportEventId != null) {
        context.push('/support?event=${mix.supportEventId}');
      } else {
        ref.read(musicPlayerProvider.notifier).play(mix.tracks, mood: widget.mood, fallback: mix.fallback);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e, ref.read(tProvider)))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Card(
      color: MpColors.sageLight,
      margin: const EdgeInsets.only(bottom: 12, right: 40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(children: [
          Text(moodEmoji[widget.mood] ?? '🎵', style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(child: Text(t('music.chatCard.title', {'mood': t('music.moods.${widget.mood}')}), style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1F2A2E)))),
          FilledButton.icon(onPressed: busy ? null : _play, icon: const Icon(Icons.play_arrow_rounded), label: Text(t('music.chatCard.play'))),
        ]),
      ),
    );
  }
}
