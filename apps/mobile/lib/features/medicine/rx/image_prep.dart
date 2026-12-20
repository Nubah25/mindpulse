// Preparing prescription pages on the phone, as on the web (apps/web/src/pages/patient/rx/imagePrep.ts): check the
// file, warn when a photo looks too dark, blurry or small, turn and crop, and shrink photos so all pages fit in one
// request (4 MB). The heavy work runs off the main thread. Nothing here leaves the phone except through the upload.

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const maxPages = 3;
const maxFileBytes = 10 * 1024 * 1024;
const maxTotalBytes = 4 * 1024 * 1024; // the host's request limit is 4.5 MB

/// What went wrong, as an `rx.err.<code>` key.
class PrepError implements Exception {
  const PrepError(this.code);
  final String code; // heic | unsupported | too_big | pdf_too_big | too_many | damaged
  @override
  String toString() => 'PrepError($code)';
}

/// The kind of file, from its first bytes (never from its name).
String? sniff(Uint8List b) {
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
  if (b.length >= 4 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
  if (b.length >= 4 && b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) return 'application/pdf';
  if (b.length >= 12 && String.fromCharCodes(b.sublist(4, 8)) == 'ftyp') {
    final brand = String.fromCharCodes(b.sublist(8, 12));
    if (const {'heic', 'heix', 'hevc', 'heim', 'heis', 'mif1', 'msf1'}.contains(brand)) return 'image/heic';
  }
  return null;
}

/// The part of the (turned) picture to keep, as fractions of its width and height.
class CropBox {
  const CropBox(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
  static const full = CropBox(0, 0, 1, 1);
  bool get isFull => x <= 0.001 && y <= 0.001 && w >= 0.999 && h >= 0.999;
}

/// One page as the patient prepares it.
class PrepPage {
  PrepPage({required this.id, required this.bytes, required this.mime, this.quarterTurns = 0, this.crop = CropBox.full, this.issues = const [], this.preview});
  final String id;
  final Uint8List bytes;
  final String mime; // image/jpeg | image/png | application/pdf
  int quarterTurns; // clockwise
  CropBox crop;
  List<String> issues; // dark | blurry | small
  Uint8List? preview; // a small turned + cropped JPEG for the screen
  bool get isPdf => mime == 'application/pdf';
}

/// Checks a newly chosen file; throws [PrepError] if it can't be used.
String checkFile(Uint8List bytes) {
  final kind = sniff(bytes);
  if (kind == 'image/heic') throw const PrepError('heic');
  if (kind == null) throw const PrepError('unsupported');
  if (kind == 'application/pdf' && bytes.length > maxTotalBytes) throw const PrepError('pdf_too_big');
  if (bytes.length > maxFileBytes) throw const PrepError('too_big');
  return kind;
}

img.Image _decode(Uint8List bytes) {
  final d = img.decodeImage(bytes);
  if (d == null) throw const PrepError('damaged');
  final up = img.bakeOrientation(d); // the camera's "which way up"
  up.exif = img.ExifData(); // a re-encoded page carries no camera details (place, time, device)
  return up;
}

img.Image _turnAndCrop(img.Image src, int quarterTurns, CropBox c) {
  var out = quarterTurns % 4 == 0 ? src : img.copyRotate(src, angle: (quarterTurns % 4) * 90);
  if (!c.isFull) {
    final x = (c.x * out.width).round().clamp(0, out.width - 1), y = (c.y * out.height).round().clamp(0, out.height - 1);
    final w = math.max(1, (c.w * out.width).round()).clamp(1, out.width - x), h = math.max(1, (c.h * out.height).round()).clamp(1, out.height - y);
    out = img.copyCrop(out, x: x, y: y, width: w, height: h);
  }
  return out;
}

/// Too dark, too blurry or too small to read well — checked on a small copy (same thresholds as the web).
List<String> qualityIssues(img.Image im) {
  final issues = <String>[];
  if (math.min(im.width, im.height) < 700) issues.add('small');
  final s = math.min(1.0, 400 / math.max(im.width, im.height));
  final small = img.copyResize(im, width: math.max(8, (im.width * s).round()), height: math.max(8, (im.height * s).round()), interpolation: img.Interpolation.average);
  final w = small.width, h = small.height;
  final grey = Float64List(w * h);
  var sum = 0.0;
  for (final p in small) {
    final g = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
    grey[p.y * w + p.x] = g.toDouble();
    sum += g;
  }
  if (sum / (w * h) < 60) issues.add('dark');
  var n = 0;
  var mean = 0.0, m2 = 0.0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final lap = grey[i - w] + grey[i + w] + grey[i - 1] + grey[i + 1] - 4 * grey[i];
      n++;
      final d = lap - mean;
      mean += d / n;
      m2 += d * (lap - mean);
    }
  }
  if (n > 0 && m2 / n < 40) issues.add('blurry');
  return issues;
}

/// The issues and a screen preview of a photo as turned and cropped (off the main thread).
Future<(List<String>, Uint8List)> inspectPhoto(Uint8List bytes, int quarterTurns, CropBox crop) => Isolate.run(() {
      final im = _turnAndCrop(_decode(bytes), quarterTurns, crop);
      final issues = qualityIssues(im);
      final s = math.min(1.0, 900 / math.max(im.width, im.height));
      final preview = s < 1 ? img.copyResize(im, width: (im.width * s).round(), height: (im.height * s).round()) : im;
      return (issues, Uint8List.fromList(img.encodeJpg(preview, quality: 80)));
    });

/// The bytes to send for each page, in order, with their MIME types. A photo the patient didn't turn or crop that
/// already fits goes as it is; otherwise it is drawn again as JPEG, smaller step by step, until all pages fit.
Future<List<(Uint8List, String)>> prepareUpload(List<PrepPage> pages) async {
  final pdfBytes = pages.where((p) => p.isPdf).fold<int>(0, (n, p) => n + p.bytes.length);
  final images = pages.where((p) => !p.isPdf).length;
  final budget = ((maxTotalBytes * 0.97 - pdfBytes) / math.max(1, images)).floor();
  if (budget <= 0) throw const PrepError('pdf_too_big');
  final out = <(Uint8List, String)>[];
  for (final p in pages) {
    if (p.isPdf || (p.quarterTurns % 4 == 0 && p.crop.isFull && p.bytes.length <= budget)) {
      out.add((p.bytes, p.mime));
      continue;
    }
    final turns = p.quarterTurns, crop = p.crop, bytes = p.bytes;
    final jpeg = await Isolate.run(() => shrinkToFit(bytes, turns, crop, budget));
    out.add((jpeg, 'image/jpeg'));
  }
  return out;
}

/// Turn, crop and re-encode as JPEG until it is at most `budget` bytes (3000 px, then 20% smaller each step).
Uint8List shrinkToFit(Uint8List bytes, int quarterTurns, CropBox crop, int budget) {
  final base = _turnAndCrop(_decode(bytes), quarterTurns, crop);
  var side = 3000;
  for (var i = 0; i < 8; i++) {
    final s = math.min(1.0, side / math.max(base.width, base.height));
    final im = s < 1 ? img.copyResize(base, width: (base.width * s).round(), height: (base.height * s).round(), interpolation: img.Interpolation.average) : base;
    for (final q in const [90, 80, 70]) {
      final out = img.encodeJpg(im, quality: q);
      if (out.length <= budget) return Uint8List.fromList(out);
    }
    side = (side * 0.8).round();
  }
  throw const PrepError('too_big');
}
