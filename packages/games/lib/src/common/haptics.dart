import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Light, short haptics on key moments (Android); off when the person turns haptics off, and a no-op on the web.
class GameHaptics {
  GameHaptics({required this.enabled});
  bool enabled;

  bool get _on => enabled && !kIsWeb;

  /// A tap, a flip, a match.
  void tick() {
    if (_on) HapticFeedback.selectionClick();
  }

  /// Something a little bigger (a special piece, a combo, finishing).
  void bump() {
    if (_on) HapticFeedback.lightImpact();
  }
}
