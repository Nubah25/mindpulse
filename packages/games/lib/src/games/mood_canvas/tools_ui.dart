// Shared controls for both modes: colour swatches, the colour picker
// (hue/saturation/value, hex, recent colours), the brush picker with live
// previews, and the size/opacity sliders.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core.dart';
import 'brushes.dart';
import 'document.dart';
import 'palettes.dart';

/// A round colour button. Selected swatches get a ring.
class Swatch extends StatelessWidget {
  const Swatch({super.key, required this.color, required this.selected, required this.onTap, required this.label, this.size = 40, this.color2});
  final int color;
  final int? color2;
  final bool selected;
  final VoidCallback onTap;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: size + 8,
          height: size + 8,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: selected ? size + 6 : size,
              height: selected ? size + 6 : size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color2 == null ? Color(color) : null,
                gradient: color2 == null ? null : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(color), Color(color2!)]),
                border: Border.all(color: selected ? Calm.sageDeep : const Color(0x33000000), width: selected ? 3 : 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of a palette's colours (scrolls sideways).
class PaletteRow extends StatelessWidget {
  const PaletteRow({super.key, required this.colors, required this.selected, required this.onPick, required this.ctx, this.leading = const []});
  final List<int> colors;
  final int? selected;
  final ValueChanged<int> onPick;
  final GameContext ctx;
  final List<Widget> leading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          ...leading,
          for (final c in colors) Swatch(color: c, selected: c == selected, onTap: () => onPick(c), label: colorName(c)),
        ],
      ),
    );
  }
}

/// An icon button for the tool bars, with a selected state and a clear label.
class ToolButton extends StatelessWidget {
  const ToolButton({super.key, required this.icon, required this.label, required this.onTap, this.selected = false, this.child});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final fg = onTap == null ? Calm.sageDeep.withValues(alpha: 0.35) : (selected ? Colors.white : Calm.sageDeep);
    return Tooltip(
      message: label,
      excludeFromSemantics: true, // the button already says its name
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(color: selected ? Calm.sage : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: Center(child: child ?? Icon(icon, color: fg, size: 26)),
          ),
        ),
      ),
    );
  }
}

/// Paints a sample stroke of a brush (the picker's previews).
class BrushPreview extends StatelessWidget {
  const BrushPreview({super.key, required this.brush, required this.color, this.size = 10, this.opacity = 1, this.width = 120, this.height = 44});
  final BrushKind brush;
  final int color;
  final double size, opacity, width, height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: Size(width, height), painter: _BrushPreviewPainter(brush, color, size, opacity)));
}

class _BrushPreviewPainter extends CustomPainter {
  _BrushPreviewPainter(this.brush, this.color, this.size, this.opacity);
  final BrushKind brush;
  final int color;
  final double size, opacity;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.saveLayer(Offset.zero & s, Paint());
    paintStroke(canvas, Stroke(brush: brush, color: color, size: size, opacity: opacity, points: previewPoints(s.width, s.height), seed: 5));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BrushPreviewPainter o) => o.brush != brush || o.color != color || o.size != size || o.opacity != opacity;
}

/// The brush picker: each brush with a preview in the current colour.
Future<BrushKind?> pickBrush(BuildContext context, GameContext c, {required BrushKind current, required int color}) {
  return showModalBottomSheet<BrushKind>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(c.t('Brushes', 'ব্রাশ'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Calm.ink)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final b in paintBrushes)
              Semantics(
                button: true,
                selected: b == current,
                label: c.bn ? brushNames[b]!.$2 : brushNames[b]!.$1,
                onTap: () => Navigator.pop(ctx, b),
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(ctx, b),
                  child: Container(
                    width: 150,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: b == current ? Calm.sage : Calm.sageLight, width: b == current ? 3 : 1.5),
                    ),
                    child: Column(children: [
                      BrushPreview(brush: b, color: color == 0xFFFFFFFF ? 0xFF3E6FD8 : color, size: 9, width: 130),
                      Text(c.bn ? brushNames[b]!.$2 : brushNames[b]!.$1, style: const TextStyle(fontWeight: FontWeight.w600, color: Calm.ink)),
                    ]),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    ),
  );
}

/// A labelled slider with its value read out ("Size 24").
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({super.key, required this.label, required this.value, required this.min, required this.max, required this.onChanged, this.format, this.preview, this.bn = false});
  final String label;

  /// Bangla digits for the value.
  final bool bn;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final String Function(double v)? format;
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final raw = format?.call(value) ?? value.round().toString();
    final text = bn ? GameContext.bnDigits(raw) : raw;
    return Row(children: [
      SizedBox(width: 76, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Calm.ink))),
      Expanded(
        child: Slider(value: value.clamp(min, max), min: min, max: max, label: text, semanticFormatterCallback: (_) => '$label $text', onChanged: onChanged),
      ),
      SizedBox(width: 44, child: Text(text, textAlign: TextAlign.end, style: const TextStyle(color: Calm.ink))),
      if (preview != null) Padding(padding: const EdgeInsets.only(left: 8), child: preview),
    ]);
  }
}

/// A dot showing a brush's size and opacity, for the size slider.
class SizeDot extends StatelessWidget {
  const SizeDot({super.key, required this.size, required this.color, required this.opacity, this.box = 48});
  final double size, opacity, box;
  final int color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: box,
          height: box,
          child: Center(
            child: Container(
              width: size.clamp(1, box),
              height: size.clamp(1, box),
              decoration: BoxDecoration(shape: BoxShape.circle, color: Color(color).withValues(alpha: opacity), border: Border.all(color: const Color(0x22000000))),
            ),
          ),
        ),
      );
}

/// The colour picker: a saturation/brightness square, a hue bar, hex, recent
/// colours, and (when given) the eyedropper. Returns the chosen colour, or
/// [eyedropperPicked] when the person chose the eyedropper.
const eyedropperPicked = -1;

Future<int?> pickColor(BuildContext context, GameContext c, {required int initial, required List<int> recent, bool eyedropper = false}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (ctx) => SafeArea(child: _ColorPicker(c: c, initial: initial, recent: recent, eyedropper: eyedropper)),
  );
}

class _ColorPicker extends StatefulWidget {
  const _ColorPicker({required this.c, required this.initial, required this.recent, required this.eyedropper});
  final GameContext c;
  final int initial;
  final List<int> recent;
  final bool eyedropper;

  @override
  State<_ColorPicker> createState() => _ColorPickerState();
}

class _ColorPickerState extends State<_ColorPicker> {
  late HSVColor hsv = HSVColor.fromColor(Color(widget.initial));
  late final hex = TextEditingController(text: toHex(widget.initial));
  String? hexError;

  int get argb => hsv.toColor().toARGB32();

  void _set(HSVColor v) => setState(() {
        hsv = v;
        hex.text = toHex(argb);
        hexError = null;
      });

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(c.t('Pick a colour', 'রং বেছে নিন'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Calm.ink))),
            if (widget.eyedropper)
              ToolButton(icon: Icons.colorize_rounded, label: c.t('Eyedropper: tap the picture to take a colour', 'আইড্রপার: ছবিতে ছুঁয়ে রং নিন'), onTap: () => Navigator.pop(context, eyedropperPicked)),
          ]),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 1.8,
            child: LayoutBuilder(builder: (ctx, box) {
              void at(Offset p) => _set(hsv.withSaturation((p.dx / box.maxWidth).clamp(0, 1)).withValue(1 - (p.dy / box.maxHeight).clamp(0, 1)));
              return Semantics(
                label: c.t('Saturation and brightness', 'গাঢ়তা ও উজ্জ্বলতা'),
                value: widget.c.digits('${(hsv.saturation * 100).round()}%, ${(hsv.value * 100).round()}%'),
                child: GestureDetector(
                  onPanDown: (d) => at(d.localPosition),
                  onPanUpdate: (d) => at(d.localPosition),
                  child: CustomPaint(painter: _SvPainter(hsv)),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 32,
            child: LayoutBuilder(builder: (ctx, box) {
              void at(Offset p) => _set(hsv.withHue((p.dx / box.maxWidth).clamp(0, 1) * 359.9));
              return Semantics(
                slider: true,
                label: c.t('Hue', 'রঙের ধরন'),
                value: colorName(argb),
                increasedValue: colorName(hsv.withHue((hsv.hue + 15) % 360).toColor().toARGB32()),
                decreasedValue: colorName(hsv.withHue((hsv.hue + 345) % 360).toColor().toARGB32()),
                onIncrease: () => _set(hsv.withHue((hsv.hue + 15) % 360)),
                onDecrease: () => _set(hsv.withHue((hsv.hue + 345) % 360)),
                child: GestureDetector(
                  onPanDown: (d) => at(d.localPosition),
                  onPanUpdate: (d) => at(d.localPosition),
                  child: CustomPaint(painter: _HuePainter(hsv.hue)),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: Color(argb), shape: BoxShape.circle, border: Border.all(color: const Color(0x33000000)))),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: hex,
                decoration: InputDecoration(labelText: c.t('Hex code', 'হেক্স কোড'), errorText: hexError, border: const OutlineInputBorder()),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')), LengthLimitingTextInputFormatter(7)],
                onSubmitted: _hex,
                onChanged: (v) {
                  final p = parseHex(v);
                  if (p != null && v.replaceFirst('#', '').length == 6) setState(() => hsv = HSVColor.fromColor(Color(p)));
                },
              ),
            ),
          ]),
          if (widget.recent.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(c.t('Recent', 'সাম্প্রতিক'), style: const TextStyle(fontWeight: FontWeight.w600, color: Calm.ink)),
            Wrap(children: [for (final r in widget.recent) Swatch(color: r, selected: r == argb, size: 34, label: colorName(r), onTap: () => _set(HSVColor.fromColor(Color(r))))]),
          ],
          const SizedBox(height: 16),
          CalmButton(label: c.t('Use this colour', 'এই রং নিন'), onPressed: () => Navigator.pop(context, argb)),
        ]),
      ),
    );
  }

  void _hex(String v) {
    final p = parseHex(v);
    if (p == null) {
      setState(() => hexError = widget.c.t('Use 6 digits, like #3E6FD8', '৬টি অক্ষর লিখুন, যেমন #3E6FD8'));
      return;
    }
    _set(HSVColor.fromColor(Color(p)));
  }
}

class _SvPainter extends CustomPainter {
  _SvPainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(12));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Offset.zero & s, Paint()..shader = LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()]).createShader(Offset.zero & s));
    canvas.drawRect(Offset.zero & s, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black]).createShader(Offset.zero & s));
    canvas.restore();
    final p = Offset(hsv.saturation * s.width, (1 - hsv.value) * s.height);
    canvas.drawCircle(p, 10, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.white);
    canvas.drawCircle(p, 11.5, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = Colors.black45);
  }

  @override
  bool shouldRepaint(covariant _SvPainter o) => o.hsv != hsv;
}

class _HuePainter extends CustomPainter {
  _HuePainter(this.hue);
  final double hue;

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(16));
    canvas.drawRRect(r, Paint()..shader = LinearGradient(colors: [for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360.0, 1, 1).toColor()]).createShader(Offset.zero & s));
    final x = hue / 360 * s.width;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, s.height / 2), width: 10, height: s.height + 4), const Radius.circular(5)), Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _HuePainter o) => o.hue != hue;
}

/// A short message at the bottom of the screen, with an optional action (Undo).
class Toast {
  const Toast(this.text, {this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
}

class ToastBar extends StatelessWidget {
  const ToastBar(this.toast, {super.key});
  final Toast toast;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: Calm.sageDeep,
        borderRadius: BorderRadius.circular(16),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(toast.text, style: const TextStyle(color: Colors.white, fontSize: 15)))),
            if (toast.action != null) TextButton(onPressed: toast.onAction, child: Text(toast.action!, style: const TextStyle(color: Calm.gold, fontWeight: FontWeight.w700))),
          ]),
        ),
      ),
    );
  }
}
