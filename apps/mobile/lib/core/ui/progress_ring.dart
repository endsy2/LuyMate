import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// A round progress gauge: green while on track, amber from 80 %, chili red above 100 %.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.center, this.size = 72, this.color});

  /// Spent / limit. Values above 1 draw a full ring in the "over" colour.
  final double value;
  final Widget center;
  final double size;

  /// Overrides [colorFor] when the caller owns the rule (budgets: the server's level).
  final Color? color;

  static Color colorFor(double v, LuyColors c) => v > 1 ? c.over : (v >= 0.8 ? c.warn : c.ok);

  @override
  Widget build(BuildContext context) {
    final luy = context.luy;
    final color = this.color ?? colorFor(value, luy);
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    final target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    Widget ring(double v) => CustomPaint(
      painter: _RingPainter(value: v, color: color, track: track),
      child: Padding(
        padding: EdgeInsets.all(size * 0.16),
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: center),
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: MediaQuery.disableAnimationsOf(context)
          ? ring(target)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: target),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ring(v),
            ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.11;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color || old.track != track;
}
