import 'dart:math' as math;

import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

typedef GaugeSlice = ({int id, Color color, String tooltip});

/// Web SemiCircleStock: one sector per product, coloured by its status, the
/// chosen one in ink and slightly larger, with its figures in the middle.
/// The slices are drawn left to right in the order given.
class SemiCircleGauge extends StatelessWidget {
  const SemiCircleGauge({
    super.key, required this.slices, required this.selectedId, required this.onSelect,
    required this.name, required this.value, required this.unit, this.semanticLabel,
  });
  final List<GaugeSlice> slices;
  final int? selectedId;
  final ValueChanged<int> onSelect;
  final String name;
  final String value;
  final String unit;
  final String? semanticLabel;

  /// The web's drawing frame: 400 × 212, centre (200, 198), radii 138 / 184.
  static const _width = 400.0, _height = 212.0;

  int? _sliceAt(Offset position, double scale) {
    final p = position / scale;
    final dx = p.dx - 200, dy = 198 - p.dy;
    final radius = math.sqrt(dx * dx + dy * dy);
    if (slices.isEmpty || dy < 0 || radius < 130 || radius > 196) return null;
    final angle = math.atan2(dy, dx) * 180 / math.pi; // 180 (left) .. 0 (right)
    final index = ((180 - angle) / (180 / slices.length)).floor().clamp(0, slices.length - 1);
    return slices[index].id;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final width = math.min(constraints.maxWidth, 420.0);
    final scale = width / _width;
    return Semantics(
      label: semanticLabel,
      child: SizedBox(
        width: width,
        height: _height * scale,
        child: Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final id = _sliceAt(details.localPosition, scale);
                if (id != null) onSelect(id);
              },
              child: CustomPaint(painter: _GaugePainter(slices, selectedId, kInk, kBg, kLine)),
            ),
          ),
          // The texts stay inside the inner half circle.
          Positioned(
            left: width * 0.255,
            width: width * 0.49,
            bottom: width * 0.035,
            child: IgnorePointer(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: width * 0.26),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: MediaQuery.withNoTextScaling(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: width * 0.49),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: width * 0.036, height: 1.2, color: kInkSoft)),
                        Text(value, style: numericStyle(width * 0.1)),
                        Text(unit.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: width * 0.023, letterSpacing: width * 0.0046, height: 1.5, color: kMuted)),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  });
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.slices, this.selectedId, this.ink, this.background, this.line);
  final List<GaugeSlice> slices;
  final int? selectedId;
  final Color ink;
  final Color background;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400);
    const center = Offset(200, 198);
    canvas.drawLine(const Offset(16, 198), const Offset(384, 198), Paint()..color = line);
    if (slices.isEmpty) return;
    final slice = 180 / slices.length;
    final gap = math.min(1.4, slice * 0.12);
    for (var i = 0; i < slices.length; i++) {
      final active = slices[i].id == selectedId;
      final outer = active ? 191.0 : 184.0;
      // Canvas angles go clockwise from the right; the web's go the other way.
      final start = -(180 - slice * i - gap / 2) * math.pi / 180;
      final sweep = (slice - gap) * math.pi / 180;
      final path = Path()
        ..arcTo(Rect.fromCircle(center: center, radius: outer), start, sweep, true)
        ..arcTo(Rect.fromCircle(center: center, radius: 138), start + sweep, -sweep, false)
        ..close();
      canvas.drawPath(path, Paint()..color = active ? ink : slices[i].color.withValues(alpha: 0.86));
      canvas.drawPath(path, Paint()
        ..color = background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.selectedId != selectedId || old.ink != ink || old.background != background ||
      old.slices.length != slices.length || !Iterable<int>.generate(slices.length).every((i) => old.slices[i] == slices[i]);
}