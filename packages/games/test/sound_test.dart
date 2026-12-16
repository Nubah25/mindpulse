// The games' sound service: effects only, once per action, and never noisy (no audio device needed).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse_games/mindpulse_games.dart';

void main() {
  late List<String> played;
  setUp(() {
    GameSound.enabled = false; // no real audio in tests; the limits still apply
    played = [];
    GameSound.debugOnPlay = played.add;
  });
  tearDown(() => GameSound.debugOnPlay = null);

  DateTime t0 = DateTime(2026, 12, 15, 9);
  T at<T>(int ms, T Function() f) => withClock(Clock.fixed(t0.add(Duration(milliseconds: ms))), f);

  test('a sound for an action plays once; there are only short effects, no loops or music', () {
    final s = GameSound(const GameSettingsData());
    expect(at(0, () => s.play('fx_flip')), isTrue);
    expect(played, ['fx_flip']);
    expect(GameSound.effects, everyElement(startsWith('fx_')));
    expect(s.play('rain'), isFalse); // not an effect: nothing plays
  });

  test('the same sound at most once every 60 ms; extra ones are dropped, not queued', () {
    final s = GameSound(const GameSettingsData());
    expect(at(0, () => s.play('fx_flip')), isTrue);
    expect(at(30, () => s.play('fx_flip')), isFalse);
    expect(at(59, () => s.play('fx_flip')), isFalse);
    expect(at(60, () => s.play('fx_flip')), isTrue);
    expect(at(61, () => s.play('fx_match')), isTrue); // a different sound is fine
    expect(played, ['fx_flip', 'fx_flip', 'fx_match']);
  });

  test('at most 4 sounds at once; a voice frees up when its sound ends', () {
    final s = GameSound(const GameSettingsData());
    for (var i = 0; i < 4; i++) {
      expect(at(i * 100, () => s.play('fx_finish')), isTrue, reason: 'sound $i'); // each lasts 800 ms
    }
    expect(at(450, () => s.play('fx_match')), isFalse); // a fifth is dropped
    expect(at(801, () => s.play('fx_match')), isTrue); // the first has ended
    expect(played, hasLength(5));
  });

  test('nothing plays while muted or with the app in the background', () async {
    final s = GameSound(const GameSettingsData(soundOn: false));
    expect(s.play('fx_flip'), isFalse);
    await s.update(const GameSettingsData());
    await s.pause(); // backgrounded / tab hidden / paused
    expect(at(1000, () => s.play('fx_flip')), isFalse);
    await s.resume();
    expect(at(2000, () => s.play('fx_flip')), isTrue);
    expect(played, ['fx_flip']);
  });

  testWidgets('Echoes of Joy: flip and match sounds answer taps; nothing plays while idle', (tester) async {
    await tester.pumpWidget(MaterialApp(home: buildGame('echoes_of_joy', config: const {}, lang: 'en', host: GameHost(onSession: (_) {}, onExit: () {}))));
    await tester.pumpAndSettle();
    expect(played, isEmpty); // no sound on screen load
    await tester.pump(const Duration(seconds: 10));
    expect(played, isEmpty); // silence while thinking
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Hidden card')).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(played, ['fx_flip']);
  });

  testWidgets('a phone on silent starts the game muted, without changing the saved setting', (tester) async {
    final saved = <GameSettingsData>[];
    final host = GameHost(startMuted: true, onSession: (_) {}, onExit: () {}, onSettingsChanged: saved.add);
    await tester.pumpWidget(MaterialApp(home: buildGame('echoes_of_joy', config: const {}, lang: 'en', host: host)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sound off — turn on'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Hidden card')).first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(played, isEmpty);
    // The phone's mute is never saved to the person's setting.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsOneWidget); // one volume, no music slider
    expect(find.text('Volume'), findsOneWidget);
    expect(saved, isEmpty);
    // Turning sound on is the person's choice, and it's saved.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(saved.last.soundOn, isTrue);
    expect(find.byTooltip('Sound on — turn off'), findsOneWidget);
  });

  group('the mix (levels measured from the files)', () {
    // Peak, and loudness over the loudest window (100 ms; 40 ms for the very short taps), in dB below full scale.
    (double peak, double loud) level(String name, {double window = 0.1}) {
      final b = File('assets/sounds/$name.wav').readAsBytesSync();
      final d = ByteData.sublistView(b);
      expect(d.getUint16(22, Endian.little), 1, reason: '$name: mono');
      expect(d.getUint16(34, Endian.little), 16, reason: '$name: 16-bit');
      final rate = d.getUint32(24, Endian.little);
      var at = 12;
      while (String.fromCharCodes(b.sublist(at, at + 4)) != 'data') {
        at += 8 + d.getUint32(at + 4, Endian.little);
      }
      final n = d.getUint32(at + 4, Endian.little) ~/ 2;
      final s = [for (var i = 0; i < n; i++) d.getInt16(at + 8 + i * 2, Endian.little) / 32768];
      final peak = s.fold(0.0, (m, x) => math.max(m, x.abs()));
      final w = math.min(n, (rate * window).round());
      var best = 0.0;
      for (var i = 0; i + w <= n; i += math.max(1, w ~/ 4)) {
        var sum = 0.0;
        for (var j = i; j < i + w; j++) {
          sum += s[j] * s[j];
        }
        best = math.max(best, math.sqrt(sum / w));
      }
      double db(double v) => 20 * math.log(v) / math.ln10;
      return (db(peak), db(best));
    }

    const chimes = ['fx_match', 'fx_finish', 'fx_solve', 'fx_sparkle', 'fx_shimmer', 'fx_garden', 'fx_combo', 'fx_round', 'fx_bloom1', 'fx_bloom2', 'fx_bloom3', 'fx_bloom4', 'fx_bloom5'];
    const often = ['fx_pop', 'fx_flip', 'fx_swish', 'fx_whoosh', 'fx_slice1', 'fx_slice2', 'fx_slice3'];

    test('every effect is mono 16-bit and has headroom (peaks at -6 dB or lower, never clips)', () {
      for (final name in GameSound.effects) {
        expect(level(name).$1, lessThanOrEqualTo(-6), reason: name);
      }
    });

    test('rewards (chimes) sit together; sounds that repeat a lot are softer than them', () {
      final c = [for (final n in chimes) level(n).$2];
      expect(c.reduce(math.max) - c.reduce(math.min), lessThanOrEqualTo(4), reason: 'chimes within 4 dB of each other');
      final quietestChime = c.reduce(math.min);
      for (final n in often) {
        expect(level(n).$2, lessThanOrEqualTo(quietestChime - 2), reason: '$n is heard many times a minute');
      }
      expect({...chimes, ...often, 'fx_tap', 'fx_soft'}, GameSound.effects, reason: 'every effect has a place in the mix');
    });

    test("MindWord's wrong-letter tap peaks about 10 dB below the normal key tap", () {
      expect(level('fx_tap').$1 - level('fx_soft').$1, inInclusiveRange(9, 11));
    });
  });
}
