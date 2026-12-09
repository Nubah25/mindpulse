import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mindpulse_api/api.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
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

class _ChatScreenState extends ConsumerState<ChatScreen> {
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
    _loadLatest();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadLatest() async {
    try {
      final list = await _api.chat.listConversations() ?? const [];
      if (list.isNotEmpty) {
        final conv = await _api.chat.getConversation(list.first.id);
        _convId = conv?.id;
        _messages.addAll(conv?.messages ?? const []);
      }
    } catch (e) {
      _error = friendlyError(e, ref.read(tProvider)('common.error'));
    }
    if (mounted) setState(() => _loading = false);
    _scrollToEnd();
  }

  Future<void> _newConversation() async {
    final conv = await _api.chat.createConversation(
      createConversationRequest: CreateConversationRequest(source_: CreateConversationRequestSource_Enum.fromJson('mobile')),
    );
    setState(() {
      _convId = conv!.id;
      _messages.clear();
      _notices.clear();
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final t = ref.read(tProvider);
    setState(() {
      _sending = true;
      _error = null;
    });
    _input.clear();
    try {
      if (_convId == null) {
        final conv = await _api.chat.createConversation(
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
      setState(() => _messages.add(ChatMessage(id: 'pending-user', role: ChatMessageRoleEnum.user, content: text, createdAt: DateTime.now(), crisisFlag: false)));
      await for (final ev in _api.streamChat(_convId!, text)) {
        switch (ev.event) {
          case 'meta':
            meta = ev.data;
            setState(() => _messages[_messages.length - 1] = ChatMessage.fromJson(ev.data['userMessage'])!);
          case 'delta':
            firstMs ??= watch.elapsedMilliseconds;
            if (!_messages.contains(bot)) _messages.add(bot);
            bot.content += ev.data['text'] as String;
            // Repaint at most every ~50 ms while text streams in.
            if (DateTime.now().difference(lastPaint).inMilliseconds >= 50) {
              lastPaint = DateTime.now();
              setState(() {});
              _scrollToEnd();
            }
          case 'reset':
            if (!_messages.contains(bot)) _messages.add(bot);
            setState(() => bot.content = ev.data['text'] as String);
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
      setState(() {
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
      if (eventJson != null) ref.invalidate(pendingSupportProvider);
      // A crisis opens Emergency Support straight away (same as on the web).
      if (eventJson?['level'] == 'emergency' && mounted) context.push('/support?event=${eventJson!['id']}');
    } on ApiException catch (e) {
      _messages.removeWhere((m) => m.id.startsWith('pending'));
      _input.text = text; // keep what they wrote
      setState(() => _error = e.code == 429 ? t('chat.rateLimited') : friendlyError(e, t('common.error')));
    } catch (e) {
      _messages.removeWhere((m) => m.id.startsWith('pending'));
      _input.text = text;
      setState(() => _error = friendlyError(e, t('common.error')));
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
      setState(() {
        final i = _messages.indexWhere((m) => m.id == failedId);
        if (i >= 0) _messages[i] = r.assistantMessage;
        _notices.remove(failedId);
        if (r.fallback) _notices[r.assistantMessage.id] = _Notice(crisis: false, fallback: true, support: r.support);
      });
    } catch (e) {
      setState(() => _error = e is ApiException && e.code == 429 ? t('chat.rateLimited') : friendlyError(e, t('common.error')));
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
    final scheme = Theme.of(context).colorScheme;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(t('chat.title'), style: Theme.of(context).textTheme.headlineSmall)),
              Text(t('chat.subtitle'), style: TextStyle(color: scheme.onSurfaceVariant)),
            ]),
          ),
          IconButton(tooltip: t('chat.newChat'), onPressed: _sending ? null : _newConversation, icon: const Icon(Icons.add_comment_outlined)),
        ]),
      ),
      Expanded(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Semantics(
                liveRegion: true,
                child: ListView(controller: _scroll, padding: const EdgeInsets.all(16), children: [
                  if (_messages.isEmpty) _Bubble(text: t('chat.empty'), mine: false, label: t('chat.companion')),
                  for (final m in _messages) ...[
                    _Bubble(text: m.content, mine: m.role.toJson() == 'user', label: m.role.toJson() == 'user' ? t('chat.you') : t('chat.companion')),
                    if (_notices[m.id] != null)
                      _NoticeCard(
                        notice: _notices[m.id]!,
                        t: t,
                        onRetry: _notices[m.id]!.fallback && !_sending && m.id == _messages.last.id ? () => _retry(m.id) : null,
                      ),
                    if (_musicCards[m.id] != null) MusicCard(mood: _musicCards[m.id]!),
                  ],
                  if (_sending && (_messages.isEmpty || _messages.last.role.toJson() == 'user')) _Bubble(text: t('chat.thinking'), mine: false, label: t('chat.companion'), muted: true),
                ]),
              ),
      ),
      if (_error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: ErrorBanner(_error!)),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: 4000,
                buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(hintText: t('chat.placeholder')),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: t('chat.send'),
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              onPressed: _sending ? null : _send,
              icon: const Icon(Icons.send),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text, required this.mine, required this.label, this.muted = false});
  final String text;
  final bool mine;
  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: mine ? MpColors.sage : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(mine ? 20 : 6),
              bottomRight: Radius.circular(mine ? 6 : 20),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(fontSize: 16, color: mine ? Colors.white : scheme.onSurface, fontStyle: muted ? FontStyle.italic : null),
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.t, this.onRetry});
  final _Notice notice;
  final Translate t;
  final VoidCallback? onRetry;

  Future<void> _call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^+\d]'), '')));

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
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(t('chat.safeboxTitle')),
              // Phase 4: open the matching local Safe Box item inline.
              subtitle: Text(n.safeboxKind != null ? t('chat.safeboxBody', {'kind': t('chat.kinds.${n.safeboxKind}')}) : t('chat.safeboxEmpty')),
            ),
          ),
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
                    onPressed: () => _call(s.emergencyContacts.first.phone),
                    icon: const Icon(Icons.call),
                    label: Text(t('emergency.callTrusted', {'name': s.emergencyContacts.first.name})),
                  ),
                if (s.emergencyNumber != null) ...[
                  const SizedBox(height: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: MpColors.rose),
                    onPressed: () => _call(s.emergencyNumber!),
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyError(e, ref.read(tProvider)('common.error')))));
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
