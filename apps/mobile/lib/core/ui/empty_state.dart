import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

enum EmptyArt { wallet, receipt, chart, lotus, offline }

/// A small drawn picture with a friendly message, for empty lists and errors.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.art, required this.message, this.action});

  final EmptyArt art;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: const Size(150, 110),
              painter: _ArtPainter(art: art, scheme: theme.colorScheme, luy: context.luy),
            ),
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter({required this.art, required this.scheme, required this.luy});

  final EmptyArt art;
  final ColorScheme scheme;
  final LuyColors luy;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    // Soft saffron sun behind every picture.
    canvas.drawCircle(c, size.height * 0.48, Paint()..color = scheme.secondary.withValues(alpha: 0.18));
    final ink = Paint()
      ..color = scheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = scheme.surface;
    switch (art) {
      case EmptyArt.wallet:
        final body = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 90, height: 60),
          const Radius.circular(12),
        );
        canvas.drawRRect(body, fill);
        canvas.drawRRect(body, ink);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(c.dx + 18, c.dy - 10, 27, 20), const Radius.circular(6)),
          ink,
        );
        canvas.drawCircle(Offset(c.dx - 30, c.dy - 38), 12, Paint()..color = luy.coinKhr);
      case EmptyArt.receipt:
        final paper = Path()..moveTo(c.dx - 30, c.dy - 42);
        paper.lineTo(c.dx + 30, c.dy - 42);
        paper.lineTo(c.dx + 30, c.dy + 40);
        for (var i = 0; i < 6; i++) {
          paper.lineTo(c.dx + 30 - 5 - i * 10, c.dy + (i.isEven ? 46 : 40));
        }
        paper.lineTo(c.dx - 30, c.dy + 40);
        paper.close();
        canvas.drawPath(paper, fill);
        canvas.drawPath(paper, ink);
        for (var i = 0; i < 4; i++) {
          final y = c.dy - 26 + i * 14.0;
          canvas.drawLine(Offset(c.dx - 18, y), Offset(c.dx + (i == 3 ? 4 : 18), y), ink..strokeWidth = 2.5);
        }
      case EmptyArt.chart:
        final rect = Rect.fromCircle(center: c, radius: 36);
        final colors = [scheme.primary, scheme.secondary, scheme.tertiary, luy.ok];
        var start = -math.pi / 2;
        for (final (i, sweep) in [1.6, 1.4, 1.9, 1.38].indexed) {
          canvas.drawArc(
            rect,
            start,
            sweep - 0.08,
            false,
            Paint()
              ..color = colors[i]
              ..style = PaintingStyle.stroke
              ..strokeWidth = 14,
          );
          start += sweep;
        }
      case EmptyArt.lotus:
        final petal = Paint()..color = scheme.tertiary.withValues(alpha: 0.85);
        for (var i = 0; i < 5; i++) {
          canvas.save();
          canvas.translate(c.dx, c.dy + 30);
          canvas.rotate(-0.9 + i * 0.45);
          canvas.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(-16, -30, 0, -58)
              ..quadraticBezierTo(16, -30, 0, 0),
            petal,
          );
          canvas.restore();
        }
        canvas.drawOval(Rect.fromCenter(center: c.translate(0, 34), width: 100, height: 14), Paint()..color = luy.ok);
      case EmptyArt.offline:
        final cloud = Path()
          ..addOval(Rect.fromCircle(center: c.translate(-20, 6), radius: 20))
          ..addOval(Rect.fromCircle(center: c.translate(4, -6), radius: 26))
          ..addOval(Rect.fromCircle(center: c.translate(28, 8), radius: 18))
          ..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(c.dx - 40, c.dy + 6, 86, 20), const Radius.circular(10)));
        canvas.drawPath(cloud, Paint()..color = scheme.surfaceContainerHighest);
        canvas.drawLine(c.translate(-34, 34), c.translate(36, -36), ink..color = luy.over);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art || old.scheme != scheme || old.luy != luy;
}
