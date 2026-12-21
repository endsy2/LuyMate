import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A light tiling of a Khmer "kbach" flame-leaf ornament, drawn as thin strokes.
/// Used behind headers and wallet cards at low opacity; purely decorative.
class KbachPainter extends CustomPainter {
  const KbachPainter({required this.color, this.cell = 44});

  final Color color;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = color;
    final rows = (size.height / cell).ceil() + 1;
    final cols = (size.width / cell).ceil() + 1;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        // Every other row is shifted half a cell, like woven silk.
        final dx = c * cell + (r.isOdd ? cell / 2 : 0);
        final dy = r * cell;
        _flame(canvas, Offset(dx, dy), cell * 0.42, stroke);
        canvas.drawCircle(Offset(dx, dy + cell * 0.5), 1.6, fill);
      }
    }
  }

  /// A symmetric flame: two S-curves meeting in a point, with curled tips at the base.
  void _flame(Canvas canvas, Offset base, double h, Paint paint) {
    final w = h * 0.45;
    final tip = base.translate(0, -h);
    final path = Path()..moveTo(base.dx, base.dy);
    path.cubicTo(base.dx - w, base.dy - h * 0.2, base.dx + w * 0.3, base.dy - h * 0.6, tip.dx, tip.dy);
    path.moveTo(base.dx, base.dy);
    path.cubicTo(base.dx + w, base.dy - h * 0.2, base.dx - w * 0.3, base.dy - h * 0.6, tip.dx, tip.dy);
    canvas.drawPath(path, paint);
    for (final side in [-1.0, 1.0]) {
      final curl = Rect.fromCircle(center: base.translate(side * w * 0.55, -h * 0.05), radius: w * 0.3);
      canvas.drawArc(curl, side < 0 ? 0 : math.pi, math.pi * 1.4, false, paint);
    }
  }

  @override
  bool shouldRepaint(KbachPainter old) => old.color != color || old.cell != cell;
}
