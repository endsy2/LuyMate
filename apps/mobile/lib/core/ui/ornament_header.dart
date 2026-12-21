import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'kbach_painter.dart';

/// Screen header with a faint kbach ornament behind a bold title.
class OrnamentHeader extends StatelessWidget {
  const OrnamentHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.child});

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Extra content inside the ornamented band (e.g. the money coins on Home).
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final luy = context.luy;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.10),
              theme.colorScheme.tertiary.withValues(alpha: 0.06),
            ],
          ),
        ),
        child: CustomPaint(
          painter: KbachPainter(color: luy.ornament.withValues(alpha: 0.08)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.headlineSmall),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                            ),
                          const SizedBox(height: 6),
                          const _DiamondRule(),
                        ],
                      ),
                    ),
                    ...actions,
                  ],
                ),
                if (child != null) ...[const SizedBox(height: 16), child!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three saffron diamonds: a small Khmer-silk border accent under titles.
class _DiamondRule extends StatelessWidget {
  const _DiamondRule();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in [6.0, 9.0, 6.0])
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Transform.rotate(
              angle: 0.785,
              child: SizedBox.square(
                dimension: s,
                child: ColoredBox(color: color),
              ),
            ),
          ),
      ],
    );
  }
}
