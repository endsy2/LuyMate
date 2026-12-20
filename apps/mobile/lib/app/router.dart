import 'package:flutter_riverpod/flutter_riverpod.dart';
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

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/assistant', builder: (context, state) => const AssistantScreen()),
      GoRoute(path: '/transactions', builder: (context, state) => const HistoryScreen()),
      GoRoute(path: '/transactions/new', builder: (context, state) => const TransactionFormScreen()),
      GoRoute(
        path: '/transactions/edit',
        builder: (context, state) => TransactionFormScreen(existing: state.extra as Txn?),
      ),
      GoRoute(path: '/wallets', builder: (context, state) => const WalletsScreen()),
      GoRoute(path: '/insights', builder: (context, state) => const InsightsScreen()),
      GoRoute(path: '/budgets', builder: (context, state) => const BudgetsScreen()),
      GoRoute(path: '/goals', builder: (context, state) => const GoalsScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
    ],
  );
});
