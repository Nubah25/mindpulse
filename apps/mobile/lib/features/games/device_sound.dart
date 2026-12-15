import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the phone is on silent, vibrate or Do Not Disturb (Android). Games then start muted for that visit.
/// Anywhere the answer isn't available (web, tests, an error), sound follows the person's saved setting.
final deviceSilentProvider = Provider<Future<bool> Function()>((ref) => _isSilent);

const _channel = MethodChannel('mindpulse/device_sound');

Future<bool> _isSilent() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    // Never hold up a game for it: no answer within 300 ms means "not silent".
    return await _channel.invokeMethod<bool>('isSilent').timeout(const Duration(milliseconds: 300), onTimeout: () => false) ?? false;
  } catch (_) {
    return false;
  }
}
