import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../features/budgets/data/budgets_repository.dart';
import '../features/home/data/analytics_repository.dart';
import '../features/insights/data/insights_repository.dart';
import '../features/transactions/application/history_controller.dart';
import '../features/wallets/data/wallets_repository.dart';

/// Everything that shows money derived from transactions. Call after any write so no screen shows stale totals.
/// Pass `ref.invalidate` from a widget or a provider.
void invalidateMoneyViews(void Function(ProviderOrFamily provider) invalidate) {
  for (final p in <ProviderOrFamily>[
    dailySummaryProvider,
    walletsProvider,
    historyControllerProvider,
    budgetsProvider,
    monthlySummaryProvider,
    comparisonProvider,
  ]) {
    invalidate(p);
  }
}
