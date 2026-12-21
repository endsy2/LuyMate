import 'package:material_ui/material_ui.dart';

/// An amount that counts up to [minor] (integer minor units, no doubles shown).
/// Shows the final value at once when the system asks to reduce motion.
class CountUpText extends StatelessWidget {
  const CountUpText({super.key, required this.minor, required this.format, this.style, this.textKey});

  final int minor;
  final String Function(int minor) format;
  final TextStyle? style;

  /// Key for the inner [Text], so tests and screen readers find the amount itself.
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return Text(format(minor), key: textKey, style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: minor.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      // The last frame uses `minor` itself, so the settled text is exact.
      builder: (context, v, _) => Text(format(v == minor ? minor : v.round()), key: textKey, style: style),
    );
  }
}
