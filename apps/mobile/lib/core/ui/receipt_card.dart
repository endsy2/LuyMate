import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/palette.dart';

/// A paper receipt with torn zig-zag edges, used for the assistant's preview.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.child});

  final Widget child;

  /// Paper is light in both modes, so everything printed on it uses the light theme.
  static final ThemeData _paperTheme = AppTheme.light();

  @override
  Widget build(BuildContext context) {
    final paper = _paperTheme.extension<LuyColors>()!;
    final receipt = context.luy.receipt;
    return DecoratedBox(
      // Soft shadow follows the torn shape.
      decoration: ShapeDecoration(
        shape: const _TornBorder(),
        shadows: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
        color: receipt,
      ),
      child: Theme(
        data: _paperTheme,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: paper.onReceipt),
            child: IconTheme.merge(
              data: IconThemeData(color: paper.onReceipt),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Zig-zag top and bottom edges.
class _TornBorder extends ShapeBorder {
  const _TornBorder();

  static const tooth = 7.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final teeth = (rect.width / (tooth * 2)).floor().clamp(1, 400);
    final step = rect.width / teeth;
    final path = Path()..moveTo(rect.left, rect.top + tooth);
    for (var i = 0; i < teeth; i++) {
      final x = rect.left + i * step;
      path
        ..lineTo(x + step / 2, rect.top)
        ..lineTo(x + step, rect.top + tooth);
    }
    path.lineTo(rect.right, rect.bottom - tooth);
    for (var i = teeth; i > 0; i--) {
      final x = rect.left + i * step;
      path
        ..lineTo(x - step / 2, rect.bottom)
        ..lineTo(x - step, rect.bottom - tooth);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// A dashed rule, like the perforation between receipt lines.
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.luy.onReceipt.withValues(alpha: 0.35);
    return SizedBox(
      height: 12,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(c)),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// A rubber stamp that lands on a confirmed receipt. Static when motion is reduced.
class StampMark extends StatelessWidget {
  const StampMark({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = context.luy.ok;
    final stamp = Transform.rotate(
      angle: -0.14,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_rounded, color: color, size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color, letterSpacing: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return stamp;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 1.6 - 0.6 * t, child: child),
      ),
      child: stamp,
    );
  }
}
