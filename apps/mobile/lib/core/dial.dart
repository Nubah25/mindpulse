import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'i18n.dart';

/// Opens the phone app with [phone] filled in (it never calls by itself). On a device that can't, the number is
/// shown so the person can call it another way: a support button must never do nothing.
Future<void> dial(BuildContext context, String phone) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final t = ProviderScope.containerOf(context, listen: false).read(tProvider);
  var ok = false;
  try {
    ok = await launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^+\d]'), '')));
  } catch (e) {
    debugPrint('MindPulse: the phone app could not be opened (${e.runtimeType})');
  }
  if (!ok) messenger?.showSnackBar(SnackBar(duration: const Duration(seconds: 10), content: Text(t('common.callFailed', {'number': phone}))));
}
