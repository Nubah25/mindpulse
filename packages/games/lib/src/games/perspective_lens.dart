import 'dart:ui';

import 'package:flutter/material.dart';

import '../core.dart';

/// Rate a worry, look back at something you already got through, then rate again.
class PerspectiveLensGame extends StatefulWidget {
  const PerspectiveLensGame(this.ctx, {super.key});
  final GameContext ctx;

  @override
  State<PerspectiveLensGame> createState() => _PerspectiveLensGameState();
}

class _PerspectiveLensGameState extends State<PerspectiveLensGame> with SingleTickerProviderStateMixin {
  late final GameContext c = widget.ctx;
  late final List<String> challenges = c.strings('pastChallenges', const ['A hard exam you got through']);
  late final AnimationController lens = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  final note = TextEditingController();
  int step = 0;
  double pre = 60, post = 60;
  String? challenge;

  @override
  void dispose() {
    lens.dispose();
    super.dispose();
  }

  GameResult result(bool completed) => GameResult(
        completed: completed,
        metrics: {'preRating': pre.round(), if (step >= 3) 'postRating': post.round(), if (step >= 3) 'delta': (post - pre).round(), if (challenge != null) 'challenge': challenge!},
        freeText: note.text.trim().isEmpty ? null : note.text.trim(),
      );

  Widget slider(double v, ValueChanged<double> on) => Column(
        children: [
          Text('${v.round()}', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: Calm.sage)),
          Slider(value: v, min: 0, max: 100, divisions: 20, activeColor: Calm.sage, label: '${v.round()}', onChanged: on),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(c.t('Small', 'ছোট'), style: const TextStyle(color: Colors.black54)),
            Text(c.t('Huge', 'বিশাল'), style: const TextStyle(color: Colors.black54)),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final body = switch (step) {
      0 => [
          Text(c.t('Think of something worrying you right now. How big does it feel?', 'এই মুহূর্তে আপনাকে চিন্তিত করছে এমন কিছু ভাবুন। সেটা কত বড় মনে হচ্ছে?'), style: _h),
          const SizedBox(height: 24),
          slider(pre, (v) => setState(() => pre = v)),
          const SizedBox(height: 24),
          CalmButton(label: c.t('Next', 'পরবর্তী'), onPressed: () => setState(() => step = 1)),
        ],
      1 => [
          Text(c.t('Now look back. Which of these have you already got through?', 'এবার পেছনে তাকান। এগুলোর কোনটি আপনি আগে পার করেছেন?'), style: _h),
          const SizedBox(height: 16),
          for (final ch in challenges)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ChoiceChip(label: SizedBox(width: double.infinity, child: Text(ch, style: const TextStyle(fontSize: 16))), selected: challenge == ch, onSelected: (on) => setState(() => challenge = on ? ch : null)),
            ),
          const SizedBox(height: 8),
          TextField(controller: note, maxLength: 300, maxLines: 3, decoration: InputDecoration(labelText: c.t('What helped you get through it? (optional)', 'কী আপনাকে সেটা পার হতে সাহায্য করেছিল? (ঐচ্ছিক)'))),
          const SizedBox(height: 8),
          CalmButton(
            label: c.t('Look through the lens', 'লেন্স দিয়ে দেখুন'),
            onPressed: challenge == null
                ? null
                : () {
                    setState(() => step = 2);
                    lens.forward(from: 0);
                  },
          ),
        ],
      2 => [
          AnimatedBuilder(
            animation: lens,
            builder: (_, _) {
              final blur = 12 * (1 - Curves.easeOut.transform(lens.value));
              return Container(
                height: 260,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white, Calm.sageLight])),
                padding: const EdgeInsets.all(36),
                alignment: Alignment.center,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: Text(
                    c.t('You got through “$challenge”.\nYou can get through this too — one step at a time.', 'আপনি “$challenge” পার করেছেন।\nএটাও পারবেন — এক পা এক পা করে।'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w600, color: Calm.sageDeep),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          CalmButton(label: c.t('Next', 'পরবর্তী'), onPressed: () => setState(() {
                post = pre;
                step = 3;
              })),
        ],
      _ => [
          Text(c.t('Looking at it again now — how big does the worry feel?', 'এখন আবার দেখুন — দুশ্চিন্তাটা কত বড় মনে হচ্ছে?'), style: _h),
          const SizedBox(height: 24),
          slider(post, (v) => setState(() => post = v)),
          const SizedBox(height: 12),
          Text(
            post < pre ? c.t('It shrank a little. That counts.', 'এটা একটু ছোট হয়েছে। এটাই গুরুত্বপূর্ণ।') : c.t("That's okay. Some worries need more time — be kind to yourself.", 'ঠিক আছে। কিছু দুশ্চিন্তার আরও সময় লাগে — নিজের প্রতি সদয় থাকুন।'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Colors.black54),
          ),
          const SizedBox(height: 24),
          CalmButton(label: c.t('Finish', 'শেষ করুন'), onPressed: () => c.onDone(result(true))),
        ],
    };
    return GameFrame(
      title: c.t('Perspective Lens', 'দৃষ্টিভঙ্গির লেন্স'),
      onExit: () => c.onDone(result(false)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(padding: const EdgeInsets.all(24), shrinkWrap: true, children: body),
        ),
      ),
    );
  }

  static const _h = TextStyle(fontSize: 21, height: 1.35, fontWeight: FontWeight.w700, color: Calm.ink);
}
