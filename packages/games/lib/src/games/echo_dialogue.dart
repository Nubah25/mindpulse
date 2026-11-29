import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core.dart';

class _Scene {
  _Scene(this.scene, this.harsh, this.kind);
  final String scene, harsh, kind;
}

/// Everyday moments: pick the inner voice you'd usually hear. The kind echo always answers.
class EchoDialogueGame extends StatefulWidget {
  const EchoDialogueGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<EchoDialogueGame> createState() => _EchoDialogueGameState();
}

class _EchoDialogueGameState extends State<EchoDialogueGame> {
  late final GameContext c = widget.ctx;
  late final List<_Scene> story = () {
    final v = c.config['story'];
    if (v is List) {
      return [
        for (final s in v)
          if (s is Map) _Scene('${s['scene'] ?? ''}', '${s['harsh'] ?? ''}', '${s['kind'] ?? ''}'),
      ];
    }
    return [_Scene('A friend did not reply to your message.', 'They must hate me.', 'They might just be busy.')];
  }();
  final sw = Stopwatch()..start();
  final times = <int>[];
  int i = 0, harshCount = 0;
  bool? pickedHarsh;
  late List<bool> order = _order();

  List<bool> _order() => (math.Random().nextBool() ? [true, false] : [false, true]); // harsh-first or kind-first

  bool get done => i >= story.length;

  void pick(bool harsh) {
    if (pickedHarsh != null) return;
    times.add(sw.elapsedMilliseconds);
    if (harsh) harshCount++;
    setState(() => pickedHarsh = harsh);
  }

  void next() => setState(() {
        i++;
        pickedHarsh = null;
        order = _order();
        sw
          ..reset()
          ..start();
      });

  GameResult result() => GameResult(completed: done, metrics: {
        'answered': times.length,
        if (times.isNotEmpty) 'selfBlameShare': round(harshCount / times.length, 2),
        if (times.isNotEmpty) 'decisionTimeMs': stats(times).mean.round(),
      });

  @override
  Widget build(BuildContext context) {
    return GameFrame(
      title: c.t('Echo Dialogue', 'প্রতিধ্বনি সংলাপ'),
      subtitle: done ? null : c.t('Which voice would you usually hear? There is no wrong answer.', 'সাধারণত কোন কণ্ঠটা শুনতে পান? কোনো ভুল উত্তর নেই।'),
      onExit: () => c.onDone(result()),
      child: done
          ? GameFinished(
              message: c.t('The kind voice is always there, even when it is quiet. You can practise listening to it.', 'সদয় কণ্ঠটা সবসময় আছে, চুপ থাকলেও। একে শোনার অভ্যাস করা যায়।'),
              closeLabel: c.t('Finish', 'শেষ করুন'),
              onClose: () => c.onDone(result()),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  shrinkWrap: true,
                  children: [
                    Text('${i + 1} / ${story.length}', style: const TextStyle(color: Colors.black45)),
                    const SizedBox(height: 6),
                    Text(story[i].scene, style: const TextStyle(fontSize: 22, height: 1.35, fontWeight: FontWeight.w700, color: Calm.ink)),
                    const SizedBox(height: 20),
                    for (final harsh in order) ...[
                      _Voice(
                        text: harsh ? story[i].harsh : story[i].kind,
                        selected: pickedHarsh == harsh,
                        dimmed: pickedHarsh != null && pickedHarsh != harsh,
                        onTap: () => pick(harsh),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (pickedHarsh != null) ...[
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: Calm.sageLight, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          pickedHarsh!
                              ? c.t('That voice can be loud. Here is a kinder echo: “${story[i].kind}”', 'ওই কণ্ঠটা জোরে বাজতে পারে। একটা সদয় প্রতিধ্বনি: “${story[i].kind}”')
                              : c.t('That is a kind way to talk to yourself.', 'নিজের সাথে কথা বলার একটা সদয় উপায়।'),
                          style: const TextStyle(fontSize: 17, height: 1.4, color: Calm.sageDeep),
                        ),
                      ),
                      const SizedBox(height: 16),
                      CalmButton(label: c.t('Next', 'পরবর্তী'), onPressed: next),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _Voice extends StatelessWidget {
  const _Voice({required this.text, required this.selected, required this.dimmed, required this.onTap});
  final String text;
  final bool selected, dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: selected ? Calm.sage : Calm.sand2, width: 2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              const Icon(Icons.chat_bubble_outline_rounded, color: Calm.sage),
              const SizedBox(width: 12),
              Expanded(child: Text('“$text”', style: const TextStyle(fontSize: 18, height: 1.35))),
            ]),
          ),
        ),
      ),
    );
  }
}
