import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the phone's media controls can ask the player to do.
abstract class MusicControls {
  /// Play (resume) from the lock screen.
  void mediaPlay();
  void pause();
  void next();
  void previous();
  void seek(Duration d);
  void stop();
  bool get playing;
}

/// The phone's media controls (lock screen, the notification, headset and Bluetooth buttons) and the
/// foreground service that keeps music playing with the screen off. The player tells it what is playing;
/// a press on the lock screen comes back through [controls].
class MusicMediaHandler extends BaseAudioHandler with SeekHandler {
  MusicControls? controls;

  @override
  Future<void> play() async => controls?.mediaPlay();
  @override
  Future<void> pause() async => controls?.pause();
  @override
  Future<void> skipToNext() async => controls?.next();
  @override
  Future<void> skipToPrevious() async => controls?.previous();
  @override
  Future<void> seek(Duration position) async => controls?.seek(position);
  @override
  Future<void> stop() async => controls?.stop();

  /// The app swiped away from Recents: paused music ends there; playing music carries on (the notification
  /// stays, so it can be stopped).
  @override
  Future<void> onTaskRemoved() async {
    if (controls?.playing != true) controls?.stop();
  }
}

MusicMediaHandler? _media;

/// Started once from main() (never in tests). If the phone refuses, music still plays while the app is open.
Future<void> startMusicMedia() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    _media = await AudioService.init(
      builder: MusicMediaHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'dev.mindpulse.music',
        androidNotificationChannelName: 'Music',
        androidNotificationChannelDescription: 'What is playing, with play, pause and skip',
        androidNotificationIcon: 'drawable/ic_stat_mindpulse',
      ),
    );
  } catch (e) {
    debugPrint('MindPulse: media controls unavailable: $e');
  }
}

/// The media handler once it has started (null before, and in tests unless overridden).
final musicMediaProvider = Provider<MusicMediaHandler? Function()>((_) => () => _media);
