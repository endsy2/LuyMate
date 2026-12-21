import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/palette.dart';
import '../../../core/ui/ornament_header.dart';
import '../../../l10n/app_localizations.dart';

/// Hub for the screens that are not tabs: wallets, budgets, goals and settings.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final luy = context.luy;
    final tiles = [
      ('/wallets', Icons.account_balance_wallet_rounded, l10n.wallets, scheme.primary),
      ('/budgets', Icons.track_changes_rounded, l10n.budgets, luy.warn),
      ('/goals', Icons.local_florist_rounded, l10n.goals, scheme.tertiary),
      ('/settings', Icons.tune_rounded, l10n.settings, luy.ok),
    ];
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SafeArea(bottom: false, child: OrnamentHeader(title: l10n.more)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, c) {
                final width = (c.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final (path, icon, label, color) in tiles)
                      SizedBox(
                        width: width,
                        child: _Tile(icon: icon, label: label, color: color, onTap: () => context.push(path)),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
