// The prescription photo, zoomable and pannable (pinch, drag, or the buttons). When the patient picks a field, it
// moves to the part of the photo that line was read from. The photo is fetched through a short-lived link and kept
// in memory only — never written to the phone's storage.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../../core/i18n.dart';
import '../../../core/session.dart';

class Region {
  const Region(this.page, this.x, this.y, this.w, this.h);
  final int page;
  final double x, y, w, h;
  factory Region.fromApi(RxDraftMedicineRegion r) => Region(r.page, r.x.toDouble(), r.y.toDouble(), r.w.toDouble(), r.h.toDouble());
}

class _Photo {
  const _Photo(this.bytes, this.mime, this.size);
  final Uint8List bytes;
  final String mime;
  final Size size;
}

/// One page, in memory for this screen only (forgotten when no screen shows it).
final _photoProvider = FutureProvider.autoDispose.family<_Photo, (String, int)>((ref, key) async {
  final (bytes, mime) = await ref.read(apiProvider).scanPage(key.$1, key.$2);
  if (mime == 'application/pdf') return _Photo(bytes, mime, Size.zero);
  final im = await decodeImageFromList(bytes);
  final size = Size(im.width.toDouble(), im.height.toDouble());
  im.dispose();
  return _Photo(bytes, mime, size);
});

class PhotoViewer extends ConsumerStatefulWidget {
  const PhotoViewer({super.key, required this.scanId, required this.pages, this.focus, this.height = 300});
  final String scanId;
  final int pages;
  final Region? focus;
  final double height;
  @override
  ConsumerState<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends ConsumerState<PhotoViewer> {
  final _view = TransformationController();
  int _page = 1;
  Size _box = Size.zero;

  @override
  void didUpdateWidget(PhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focus != null && widget.focus != oldWidget.focus) {
      setState(() => _page = widget.focus!.page);
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(widget.focus!));
    }
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Rect _shown(Size img) {
    if (img == Size.zero || _box == Size.zero) return Rect.zero;
    final s = [(_box.width / img.width), (_box.height / img.height)].reduce((a, b) => a < b ? a : b);
    final w = img.width * s, h = img.height * s;
    return Rect.fromLTWH((_box.width - w) / 2, (_box.height - h) / 2, w, h);
  }

  void _goTo(Region r) {
    final photo = ref.read(_photoProvider((widget.scanId, r.page))).valueOrNull;
    if (photo == null || photo.size == Size.zero) return;
    final shown = _shown(photo.size);
    final k = (0.7 / (r.w > r.h ? r.w : r.h)).clamp(1.0, 3.0);
    final cx = shown.left + (r.x + r.w / 2) * shown.width, cy = shown.top + (r.y + r.h / 2) * shown.height;
    _view.value = Matrix4.identity()
      ..translateByDouble(_box.width / 2 - k * cx, _box.height / 2 - k * cy, 0, 1)
      ..scaleByDouble(k, k, 1, 1);
  }

  void _zoom(double f) {
    final m = _view.value.clone();
    final s = m.getMaxScaleOnAxis();
    final next = (s * f).clamp(1.0, 5.0) / s;
    final c = Offset(_box.width / 2, _box.height / 2);
    _view.value = Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(next, next, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1)
      ..multiply(m);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(tProvider);
    final photo = ref.watch(_photoProvider((widget.scanId, _page)));
    final focus = widget.focus != null && widget.focus!.page == _page ? widget.focus : null;
    final scheme = Theme.of(context).colorScheme;
    // A newly loaded page: go to the field again if one is picked.
    ref.listen(_photoProvider((widget.scanId, _page)), (prev, next) {
      if (prev?.valueOrNull == null && next.valueOrNull != null && focus != null) WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(focus));
    });
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
        label: t('rx.photoLabel', {'n': _page, 'total': widget.pages}),
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: widget.height,
            color: scheme.surfaceContainerHighest,
            child: LayoutBuilder(builder: (context, c) {
              _box = Size(c.maxWidth, c.maxHeight);
              return photo.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(t('rx.photoGone'), textAlign: TextAlign.center))),
                data: (p) {
                  if (p.mime == 'application/pdf') {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.picture_as_pdf_outlined, size: 48),
                          const SizedBox(height: 8),
                          Text(t('rx.pdfNoPreview'), textAlign: TextAlign.center),
                        ]),
                      ),
                    );
                  }
                  final shown = _shown(p.size);
                  return InteractiveViewer(
                    transformationController: _view,
                    minScale: 1,
                    maxScale: 5,
                    child: SizedBox.fromSize(
                      size: _box,
                      child: Stack(children: [
                        Positioned.fromRect(rect: shown, child: Image.memory(p.bytes, fit: BoxFit.fill, gaplessPlayback: true, semanticLabel: t('rx.photoAlt'))),
                        if (focus != null)
                          Positioned(
                            left: shown.left + focus.x * shown.width,
                            top: shown.top + focus.y * shown.height,
                            width: focus.w * shown.width,
                            height: focus.h * shown.height,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE0B341), width: 2), color: const Color(0x33F5C542), borderRadius: BorderRadius.circular(4)),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  );
                },
              );
            }),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        IconButton.filledTonal(tooltip: t('rx.zoomIn'), onPressed: () => _zoom(1.25), icon: const Icon(Icons.zoom_in)),
        IconButton.filledTonal(tooltip: t('rx.zoomOut'), onPressed: () => _zoom(0.8), icon: const Icon(Icons.zoom_out)),
        TextButton(onPressed: () => _view.value = Matrix4.identity(), child: Text(t('rx.zoomReset'))),
        if (widget.pages > 1)
          for (var i = 1; i <= widget.pages; i++)
            Semantics(
              selected: _page == i,
              button: true,
              label: t('rx.page', {'n': i}),
              excludeSemantics: true,
              child: ChoiceChip(
                label: Text(t('rx.pageShort', {'n': i})),
                selected: _page == i,
                onSelected: (_) => setState(() {
                  _page = i;
                  _view.value = Matrix4.identity();
                }),
              ),
            ),
      ]),
    ]);
  }
}

/// A small picture of a prescription's first page for a list, or a document icon.
class ScanThumb extends ConsumerWidget {
  const ScanThumb({super.key, required this.scanId, required this.hasPhoto});
  final String scanId;
  final bool hasPhoto;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    Widget icon() => Icon(Icons.description_outlined, color: scheme.onSurfaceVariant);
    final photo = hasPhoto ? ref.watch(_photoProvider((scanId, 1))).valueOrNull : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 48,
        height: 48,
        color: scheme.surfaceContainerHighest,
        child: photo == null || photo.mime == 'application/pdf'
            ? icon()
            : Image.memory(photo.bytes, fit: BoxFit.cover, cacheWidth: 144, semanticLabel: ref.watch(tProvider)('rx.thumbAlt')),
      ),
    );
  }
}

