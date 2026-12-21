import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'kbach_painter.dart';

/// App bar for screens opened over the main tabs: the same faint kbach weave as [OrnamentHeader].
class OrnamentAppBar extends AppBar {
  OrnamentAppBar({super.key, required Widget super.title, super.actions}) : super(flexibleSpace: const _Weave());
}

class _Weave extends StatelessWidget {
  const _Weave();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: KbachPainter(color: context.luy.ornament.withValues(alpha: 0.06)),
    child: const SizedBox.expand(),
  );
}
