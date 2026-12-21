import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/palette.dart';
import '../l10n/app_localizations.dart';

/// The bottom bar: four tabs with a raised, glowing mic in the centre.
/// Talking to LuyMate is always one tap away.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final tabs = [
      ('/', 'nav-home', Icons.home_outlined, Icons.home_rounded, l10n.navHome),
      ('/transactions', 'nav-history', Icons.receipt_long_outlined, Icons.receipt_long_rounded, l10n.history),
      ('/insights', 'nav-insights', Icons.donut_large_outlined, Icons.donut_large_rounded, l10n.insights),
      ('/more', 'nav-more', Icons.grid_view_outlined, Icons.grid_view_rounded, l10n.more),
    ];
    Widget tab((String, String, IconData, IconData, String) t) {
      final (path, key, icon, selectedIcon, label) = t;
      return Expanded(
        child: _NavItem(
          key: ValueKey(key),
          icon: icon,
          selectedIcon: selectedIcon,
          label: label,
          selected: path == '/' ? location == '/' : location.startsWith(path),
          onTap: () => context.go(path),
        ),
      );
    }

    // Back on another tab goes Home first, like the old pushed screens did; back on Home leaves the app.
    return PopScope(
      canPop: location == '/',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/');
      },
      child: Scaffold(
        body: child,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, -4)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  tab(tabs[0]),
                  tab(tabs[1]),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _MicButton(tooltip: l10n.openAssistant, onTap: () => context.push('/assistant')),
                  ),
                  tab(tabs[2]),
                  tab(tabs[3]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? scheme.secondary.withValues(alpha: 0.35) : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(selected ? selectedIcon : icon, color: color),
              ),
              const SizedBox(height: 2),
              // Long Khmer labels at large text sizes shrink rather than overflow.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    height: 1.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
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

/// The saffron mic, lifted above the bar with a soft halo.
class _MicButton extends StatelessWidget {
  const _MicButton({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final glow = context.luy.glow;
    return Transform.translate(
      offset: const Offset(0, -18),
      child: Tooltip(
        message: tooltip,
        child: Material(
          key: const ValueKey('open-assistant'),
          shape: const CircleBorder(),
          color: scheme.secondary,
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(scheme.secondary, Colors.white, 0.25)!, scheme.secondary],
                ),
                boxShadow: [BoxShadow(color: glow.withValues(alpha: 0.55), blurRadius: 22, spreadRadius: 2)],
                border: Border.all(color: scheme.surface, width: 4),
              ),
              child: Icon(Icons.mic_rounded, size: 30, color: scheme.onSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
