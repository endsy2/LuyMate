import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show GlobalKey, NavigatorState, Widget;
import 'package:go_router/go_router.dart';

import '../features/assistant/presentation/assistant_screen.dart';
import '../features/budgets/presentation/budgets_screen.dart';
import '../features/goals/presentation/goals_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/transactions/data/transactions_repository.dart';
import '../features/transactions/presentation/history_screen.dart';
import '../features/transactions/presentation/transaction_form_screen.dart';
import '../features/wallets/presentation/wallets_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/more/presentation/more_screen.dart';
import 'shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  // Tabs live in the shell with the bottom bar; every other screen is pushed over it.
  GoRoute cover(String path, Widget Function(GoRouterState s) build) =>
      GoRoute(path: path, parentNavigatorKey: root, builder: (context, state) => build(state));
  return GoRouter(
    navigatorKey: root,
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(path: '/transactions', builder: (context, state) => const HistoryScreen()),
          GoRoute(path: '/insights', builder: (context, state) => const InsightsScreen()),
          GoRoute(path: '/more', builder: (context, state) => const MoreScreen()),
        ],
      ),
      cover('/assistant', (_) => const AssistantScreen()),
      cover('/transactions/new', (_) => const TransactionFormScreen()),
      cover('/transactions/edit', (s) => TransactionFormScreen(existing: s.extra as Txn?)),
      cover('/wallets', (_) => const WalletsScreen()),
      cover('/budgets', (_) => const BudgetsScreen()),
      cover('/goals', (_) => const GoalsScreen()),
      cover('/settings', (_) => const SettingsScreen()),
    ],
  );
});
