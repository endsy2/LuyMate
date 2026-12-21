import 'package:material_ui/material_ui.dart';

/// A list row's amount: it takes at most 40 % of the screen and shrinks to fit,
/// so a long amount at large text never squeezes the row's Khmer title away.
class TrailingAmount extends StatelessWidget {
  const TrailingAmount({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
    child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerEnd, child: child),
  );
}
