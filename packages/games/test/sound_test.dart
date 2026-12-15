// The games' sound service: effects only, once per action, and never noisy (no audio device needed).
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
}
