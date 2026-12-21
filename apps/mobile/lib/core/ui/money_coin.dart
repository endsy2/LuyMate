import 'package:material_ui/material_ui.dart';

import '../money/money.dart';
import '../theme/palette.dart';
import 'count_up_text.dart';

/// One currency's amount as a "coin" tile: riel in saffron gold, dollars in jade.
/// Currencies always get their own coin; they are never added together.
class MoneyCoin extends StatelessWidget {
  const MoneyCoin({super.key, required this.money, required this.khmerDigits, required this.label, this.textKey});

  final Money money;
  final bool khmerDigits;
  final String label;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final luy = context.luy;
    final color = money.currency == Currency.khr ? luy.coinKhr : luy.coinUsd;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, Color.lerp(color, Colors.white, 0.35)!],
          ),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Glyph(symbol: money.currency.symbol, color: luy.onCoin),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: luy.onCoin),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Long amounts shrink to fit instead of overflowing.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: CountUpText(
                  minor: money.minor,
                  format: (m) => Money(m, money.currency).format(khmerDigits: khmerDigits),
                  textKey: textKey,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: luy.onCoin,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The embossed coin face with the currency symbol.
class _Glyph extends StatelessWidget {
  const _Glyph({required this.symbol, required this.color});

  final String symbol;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.6), width: 2),
        color: Colors.white.withValues(alpha: 0.35),
      ),
      child: ExcludeSemantics(
        child: Text(
          symbol,
          textScaler: TextScaler.noScaling,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15, height: 1.2),
        ),
      ),
    );
  }
}
