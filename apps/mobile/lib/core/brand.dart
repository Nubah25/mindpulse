import 'dart:async';

import 'package:flutter/material.dart';

/// The MindPulse logo: the mark on its rounded tile. One source for both apps: assets/brand at the repo root
/// (`npm run brand:icons` makes assets/brand/mindpulse-icon.png and its 2x–4x versions here).
class MindPulseLogo extends StatelessWidget {
  const MindPulseLogo({super.key, this.size = 60, this.label});

  static const asset = 'assets/brand/mindpulse-icon.png';

  final double size;

  /// Read out by TalkBack when the logo stands alone ("MindPulse"); null when the name is written next to it.
  final String? label;

  /// Decodes the logo before the first frame, so the loading and sign-in screens never show an empty box.
  static Future<void> precache() async {
    final binding = WidgetsBinding.instance;
    binding.deferFirstFrame();
    try {
      final views = binding.platformDispatcher.views;
      final ratio = views.isEmpty ? 1.0 : views.first.devicePixelRatio;
      final stream = const AssetImage(asset).resolve(ImageConfiguration(devicePixelRatio: ratio));
      final done = Completer<void>();
      late final ImageStreamListener listener;
      void finish() {
        if (!done.isCompleted) done.complete();
        stream.removeListener(listener);
      }
      listener = ImageStreamListener((_, __) => finish(), onError: (_, __) => finish());
      stream.addListener(listener);
      await done.future.timeout(const Duration(seconds: 2), onTimeout: () {});
    } finally {
      binding.allowFirstFrame();
    }
  }

  @override
  Widget build(BuildContext context) => Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain, // fills [size] (an Image only shrinks by default, never grows)
        filterQuality: FilterQuality.medium,
        semanticLabel: label,
        excludeFromSemantics: label == null,
      );
}
