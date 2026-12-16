import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindpulse/features/games/games_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      calls.add(c);
      return null;
    });
  });

  List<String> names() => [for (final c in calls) '${c.method} ${c.arguments}'];
  const phone = Size(392, 850), tablet = Size(800, 1280);

  test('a game on an Android phone: full screen and upright', () {
    enterGameScreen('candy_bloom', platform: TargetPlatform.android, screen: phone);
    expect(names(), contains(startsWith('SystemChrome.setEnabledSystemUIMode SystemUiMode.immersiveSticky')));
    expect(names(), contains('SystemChrome.setPreferredOrientations [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]'));
  });

  test('MoodCanvas on a phone and any game on a tablet may rotate', () {
    enterGameScreen('mood_canvas', platform: TargetPlatform.android, screen: phone);
    enterGameScreen('mindword', platform: TargetPlatform.android, screen: tablet);
    expect(names().where((n) => n.startsWith('SystemChrome.setPreferredOrientations')), isEmpty);
    expect(names().where((n) => n.contains('immersiveSticky')), hasLength(2));
  });

  test('leaving a game: edge to edge again, any orientation', () {
    leaveGameScreen(platform: TargetPlatform.android);
    expect(names(), contains(startsWith('SystemChrome.setEnabledSystemUIMode SystemUiMode.edgeToEdge')));
    expect(names(), contains('SystemChrome.setPreferredOrientations []'));
  });

  test('nothing changes off Android (the web build uses its own page)', () {
    enterGameScreen('candy_bloom', platform: TargetPlatform.iOS, screen: phone);
    leaveGameScreen(platform: TargetPlatform.iOS);
    expect(calls, isEmpty);
  });
}
