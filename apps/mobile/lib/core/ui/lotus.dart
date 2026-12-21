import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

/// A lotus that opens as a savings goal fills: bud, half open, full bloom.
class Lotus extends StatelessWidget {
  const Lotus({super.key, required this.progress, this.size = 72});

  final double progress;
  final double size;

  /// Petals shown for a progress value: 2 (bud), 5 (half open) or 8 (full bloom).
  static int petalsFor(double p) => p >= 1 || p > 0.66 ? 8 : (p > 0.33 ? 5 : 2);

  @override
  Widget build(BuildContext context) {
    final p = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;
    final luy = context.luy;
    Widget draw(double v) => CustomPaint(
      size: Size.square(size),
      painter: _LotusPainter(
        petals: petalsFor(p),
        open: v,
        petal: scheme.tertiary,
        heart: scheme.secondary,
        leaf: luy.ok,
      ),
    );
    return Semantics(
      label: '${(p * 100).round()}%',
      child: MediaQuery.disableAnimationsOf(context)
          ? draw(p)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: p),
              duration: const Duration(milliseconds: 1100),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => draw(v),
            ),
    );
  }
}

class _LotusPainter extends CustomPainter {
  const _LotusPainter({
    required this.petals,
    required this.open,
    required this.petal,
    required this.heart,
    required this.leaf,
  });

  final int petals;
  final double open;
  final Color petal;
  final Color heart;
  final Color leaf;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final base = Offset(w / 2, size.height * 0.78);

    // Two lily-pad leaves.
    final leafPaint = Paint()..color = leaf.withValues(alpha: 0.85);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(base.dx + side * w * 0.2, base.dy + w * 0.04);
      canvas.rotate(side * 0.25);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: w * 0.42, height: w * 0.12), leafPaint);
      canvas.restore();
    }

    // Petals fan out from the base; the fan widens as the goal fills.
    final spread = (0.35 + open * 1.2).clamp(0.35, 1.55);
    final length = w * (0.38 + open * 0.12);
    for (var i = 0; i < petals; i++) {
      final t = petals == 1 ? 0.5 : i / (petals - 1);
      final angle = -spread / 2 + spread * t;
      final shade = 0.75 + 0.25 * (1 - (t - 0.5).abs() * 2);
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle);
      canvas.drawPath(_petal(length, length * 0.42), Paint()..color = Color.lerp(Colors.white, petal, shade)!);
      canvas.restore();
    }
    // Saffron heart appears once open.
    if (open > 0.3) {
      canvas.drawCircle(base.translate(0, -length * 0.35), w * 0.05 * open, Paint()..color = heart);
    }
  }

  Path _petal(double length, double width) {
    final h = -length;
    return Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-width, h * 0.45, 0, h)
      ..quadraticBezierTo(width, h * 0.45, 0, 0)
      ..close();
  }

  @override
  bool shouldRepaint(_LotusPainter old) =>
      old.petals != petals || old.open != open || old.petal != petal || old.heart != heart || old.leaf != leaf;
}
