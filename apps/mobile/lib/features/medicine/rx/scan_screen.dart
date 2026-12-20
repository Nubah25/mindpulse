// Scan a prescription: the first time, the patient agrees to how scanning works (or enters it by hand); then they
// add up to 3 pages (camera, gallery or PDF), turn or crop them, see a warning if a photo looks too dark, blurry or
// small, and send them to be read. Nothing is saved as a medicine here — the patient checks everything next.

import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/i18n.dart';
import '../../../core/realtime.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import 'image_prep.dart';
import 'rx_common.dart';

/// Set at sign-up ("Scan my prescription after signing up"); the Today screen opens the scan once and clears it.
const scanAfterSignupKey = 'mp.scanAfterSignup';

/// A random UUID (v4) so that sending the same scan again returns the same scan.
String newUuid([Random? r]) {
  final rnd = r ?? Random.secure();
  final b = List<int>.generate(16, (_) => rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class ScanScreen extends ConsumerWidget {
  const ScanScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final settings = ref.watch(medicineSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t('rx.scanTitle'))),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(padding: const EdgeInsets.all(20), child: ErrorBanner(friendlyError(e, t), onRetry: () => ref.invalidate(medicineSettingsProvider))),
        data: (s) => s.scanConsentAt == null ? const _Consent() : const _Capture(),
      ),
    );
  }
}

class _Consent extends ConsumerStatefulWidget {
  const _Consent();
  @override
  ConsumerState<_Consent> createState() => _ConsentState();
}

class _ConsentState extends ConsumerState<_Consent> {
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.document_scanner_outlined, size: 48, color: MpColors.sage),
      const SizedBox(height: 12),
      Semantics(header: true, child: Text(t('rx.consentTitle'), style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center)),
      const SizedBox(height: 12),
      Text(t('rx.consentBody'), style: const TextStyle(fontSize: 17, height: 1.4)),
      if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _busy
            ? null
            : () async {
                setState(() {
                  _busy = true;
                  _error = null;
                });
                try {
                  await ref.read(apiProvider).sendJson('PUT', '/me/medicine-settings', {'scanConsent': true});
                  ref.invalidate(medicineSettingsProvider);
                } catch (e) {
                  if (mounted) setState(() => _error = rxErrorText(e, ref.read(tProvider)));
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        child: Text(t('rx.agree')),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () => backToMedicine(context, ref, manual: true), child: Text(t('rx.enterManually'))),
    ]);
  }
}

class _Capture extends ConsumerStatefulWidget {
  const _Capture();
  @override
  ConsumerState<_Capture> createState() => _CaptureState();
}

class _CaptureState extends ConsumerState<_Capture> {
  final _pages = <PrepPage>[];
  final _clientScanId = newUuid();
  String? _error;
  bool _working = false;
  bool _sending = false;

  void _fail(Object e) => setState(() => _error = rxErrorText(e, ref.read(tProvider)));

  Future<void> _add(Uint8List bytes, {int? replace}) async {
    setState(() => _error = null);
    try {
      if (replace == null && _pages.length >= maxPages) throw const PrepError('too_many');
      final mime = checkFile(bytes);
      final page = PrepPage(id: newUuid(), bytes: bytes, mime: mime);
      setState(() => _working = true);
      if (!page.isPdf) {
        final (issues, preview) = await inspectPhoto(bytes, 0, CropBox.full);
        page
          ..issues = issues
          ..preview = preview;
      }
      if (!mounted) return;
      setState(() => replace == null ? _pages.add(page) : _pages[replace] = page);
    } catch (e) {
      if (mounted) _fail(e is PrepError ? e : const PrepError('damaged'));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _photo(ImageSource source, {int? replace}) async {
    try {
      // The picker hands back a JPEG (an iPhone's HEIC is converted), without location details.
      final x = await ImagePicker().pickImage(source: source, maxWidth: 3000, maxHeight: 3000, imageQuality: 92, requestFullMetadata: false);
      if (x == null) return;
      await _add(await x.readAsBytes(), replace: replace);
    } catch (e) {
      if (mounted) _fail(e);
    }
  }

  Future<void> _pdf() async {
    try {
      final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'], withData: true);
      final f = picked?.files.firstOrNull;
      if (f?.bytes == null) return;
      await _add(f!.bytes!);
    } catch (e) {
      if (mounted) _fail(e);
    }
  }

  Future<void> _turn(PrepPage p, int by) async {
    p.quarterTurns = (p.quarterTurns + by) % 4;
    p.crop = CropBox.full; // a crop box belongs to one way up
    await _refresh(p);
  }

  Future<void> _refresh(PrepPage p) async {
    setState(() => _working = true);
    try {
      final (issues, preview) = await inspectPhoto(p.bytes, p.quarterTurns, p.crop);
      p
        ..issues = issues
        ..preview = preview;
    } catch (e) {
      _fail(e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _crop(PrepPage p) async {
    setState(() => _working = true);
    Uint8List? whole;
    try {
      whole = (await inspectPhoto(p.bytes, p.quarterTurns, CropBox.full)).$2;
    } catch (e) {
      _fail(e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
    if (!mounted || whole == null) return;
    final picture = whole;
    final box = await Navigator.of(context).push<CropBox>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => CropScreen(image: picture, initial: p.crop)));
    if (box == null) return;
    p.crop = box;
    await _refresh(p);
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final files = await prepareUpload(_pages);
      final scan = await ref.read(apiProvider).uploadScan(_clientScanId, files);
      ref.read(dataVersionProvider.notifier).state++;
      if (mounted) context.pushReplacement('/medicine/prescriptions/${scan.id}');
    } catch (e) {
      if (mounted) _fail(e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final scheme = Theme.of(context).colorScheme;
    final full = _pages.length >= maxPages;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 32), children: [
      // Tips, with a picture of the page lined up in a frame.
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _FrameIcon(),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              label: t('rx.tipsLabel'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final k in const ['tipFlat', 'tipLight', 'tipWhole']) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• ${t('rx.$k')}')),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < _pages.length; i++) _PageCard(
        page: _pages[i],
        n: i + 1,
        busy: _working || _sending,
        onTurnLeft: () => _turn(_pages[i], 3),
        onTurnRight: () => _turn(_pages[i], 1),
        onCrop: () => _crop(_pages[i]),
        onRetake: () => _photo(ImageSource.camera, replace: i),
        onRemove: () => setState(() => _pages.removeAt(i)),
      ),
      if (!full) ...[
        if (_pages.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t('rx.addPage', {'n': _pages.length + 1, 'max': maxPages}))),
        FilledButton.icon(onPressed: _working || _sending ? null : () => _photo(ImageSource.camera), icon: const Icon(Icons.photo_camera_outlined), label: Text(t('rx.takePhoto'))),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _working || _sending ? null : () => _photo(ImageSource.gallery), icon: const Icon(Icons.photo_library_outlined), label: Text(t('rx.fromGallery')))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: _working || _sending ? null : _pdf, icon: const Icon(Icons.picture_as_pdf_outlined), label: Text(t('rx.choosePdf')))),
        ]),
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(t('rx.fileRules'), style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center)),
      ],
      if (_working) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
      if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
      const SizedBox(height: 16),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: _pages.isEmpty || _working || _sending ? null : _send,
        child: Text(_sending ? t('rx.sending') : t('rx.send')),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => backToMedicine(context, ref, manual: true), child: Text(t('rx.enterManually'))),
    ]);
  }
}

/// A page outline inside four corner marks: how to line the page up.
class _FrameIcon extends StatelessWidget {
  const _FrameIcon();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: 52,
          height: 64,
          child: CustomPaint(painter: _FramePainter(Theme.of(context).colorScheme.primary)),
        ),
      );
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const k = 12.0;
    for (final (x, y, dx, dy) in [(0.0, 0.0, 1, 1), (s.width, 0.0, -1, 1), (0.0, s.height, 1, -1), (s.width, s.height, -1, -1)]) {
      canvas.drawLine(Offset(x, y), Offset(x + dx * k, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + dy * k), p);
    }
    final page = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(9, 9, s.width - 9, s.height - 9), const Radius.circular(3)), page);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color;
}

class _PageCard extends ConsumerWidget {
  const _PageCard({required this.page, required this.n, required this.busy, required this.onTurnLeft, required this.onTurnRight, required this.onCrop, required this.onRetake, required this.onRemove});
  final PrepPage page;
  final int n;
  final bool busy;
  final VoidCallback onTurnLeft, onTurnRight, onCrop, onRetake, onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 80,
                height: 104,
                color: scheme.surfaceContainerHighest,
                child: page.preview != null
                    ? Image.memory(page.preview!, fit: BoxFit.contain, semanticLabel: t('rx.preview'))
                    : const Icon(Icons.picture_as_pdf_outlined, size: 36),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t('rx.page', {'n': n}), style: const TextStyle(fontWeight: FontWeight.w600)),
                if (page.isPdf) Text(t('rx.pdfFile')),
                for (final issue in page.issues)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.warning_amber_rounded, size: 18),
                      const SizedBox(width: 4),
                      Expanded(child: Text(t('rx.issue.$issue'))),
                    ]),
                  ),
              ]),
            ),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 4, runSpacing: 4, children: [
            if (!page.isPdf) ...[
              IconButton.filledTonal(tooltip: t('rx.rotateLeft', {'n': n}), onPressed: busy ? null : onTurnLeft, icon: const Icon(Icons.rotate_left)),
              IconButton.filledTonal(tooltip: t('rx.rotateRight', {'n': n}), onPressed: busy ? null : onTurnRight, icon: const Icon(Icons.rotate_right)),
              FilledButton.tonal(onPressed: busy ? null : onCrop, child: Text(t('rx.crop'))),
              if (page.issues.isNotEmpty) OutlinedButton(onPressed: busy ? null : onRetake, child: Text(t('rx.retake'))),
            ],
            TextButton(style: TextButton.styleFrom(foregroundColor: MpColors.roseText(context)), onPressed: busy ? null : onRemove, child: Text(t('rx.removePage'))),
          ]),
        ]),
      ),
    );
  }
}

/// Drag a box around the prescription to keep just that part (corners resize, the middle moves it).
class CropScreen extends ConsumerStatefulWidget {
  const CropScreen({super.key, required this.image, required this.initial});
  final Uint8List image;
  final CropBox initial;
  @override
  ConsumerState<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends ConsumerState<CropScreen> {
  late Rect _r = Rect.fromLTWH(widget.initial.x, widget.initial.y, widget.initial.w, widget.initial.h);
  Size? _img;

  @override
  void initState() {
    super.initState();
    decodeImageFromList(widget.image).then((im) {
      if (mounted) setState(() => _img = Size(im.width.toDouble(), im.height.toDouble()));
      im.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('rx.crop')),
        actions: [
          TextButton(onPressed: () => setState(() => _r = const Rect.fromLTWH(0, 0, 1, 1)), child: Text(t('rx.cropReset'))),
          TextButton(onPressed: () => Navigator.pop(context, CropBox(_r.left, _r.top, _r.width, _r.height)), child: Text(t('rx.cropDone'))),
        ],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: Text(t('rx.cropHint'))),
        Expanded(
          child: _img == null
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(builder: (context, c) {
                  final s = min((c.maxWidth - 32) / _img!.width, (c.maxHeight - 32) / _img!.height);
                  final w = _img!.width * s, h = _img!.height * s;
                  final shown = Rect.fromLTWH((c.maxWidth - w) / 2, (c.maxHeight - h) / 2, w, h);
                  final box = Rect.fromLTWH(shown.left + _r.left * w, shown.top + _r.top * h, _r.width * w, _r.height * h);
                  void move(Offset d, {bool l = false, bool tp = false, bool r = false, bool b = false}) {
                    final dx = d.dx / w, dy = d.dy / h;
                    const minSide = 0.1;
                    var left = _r.left, top = _r.top, right = _r.right, bottom = _r.bottom;
                    if (!l && !tp && !r && !b) {
                      final mx = dx.clamp(-left, 1 - right), my = dy.clamp(-top, 1 - bottom);
                      left += mx;
                      right += mx;
                      top += my;
                      bottom += my;
                    } else {
                      if (l) left = (left + dx).clamp(0.0, right - minSide);
                      if (r) right = (right + dx).clamp(left + minSide, 1.0);
                      if (tp) top = (top + dy).clamp(0.0, bottom - minSide);
                      if (b) bottom = (bottom + dy).clamp(top + minSide, 1.0);
                    }
                    setState(() => _r = Rect.fromLTRB(left, top, right, bottom));
                  }

                  Widget handle(Offset at, {bool l = false, bool tp = false, bool r = false, bool b = false}) => Positioned(
                        left: at.dx - 24,
                        top: at.dy - 24,
                        child: GestureDetector(
                          onPanUpdate: (d) => move(d.delta, l: l, tp: tp, r: r, b: b),
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            child: Container(width: 20, height: 20, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: MpColors.sage, width: 3))),
                          ),
                        ),
                      );
                  return Stack(children: [
                    Positioned.fromRect(rect: shown, child: Image.memory(widget.image, fit: BoxFit.fill)),
                    Positioned.fromRect(
                      rect: box,
                      child: GestureDetector(
                        onPanUpdate: (d) => move(d.delta),
                        child: Container(decoration: BoxDecoration(border: Border.all(color: MpColors.sage, width: 3), color: const Color(0x222F6F6A))),
                      ),
                    ),
                    handle(box.topLeft, l: true, tp: true),
                    handle(box.topRight, r: true, tp: true),
                    handle(box.bottomLeft, l: true, b: true),
                    handle(box.bottomRight, r: true, b: true),
                  ]);
                }),
        ),
      ]),
    );
  }
}
