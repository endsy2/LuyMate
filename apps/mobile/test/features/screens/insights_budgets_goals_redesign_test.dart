import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/theme/palette.dart';
import 'package:luymate/core/ui/lotus.dart';
import 'package:luymate/core/ui/progress_ring.dart';
import 'package:luymate/features/budgets/data/budgets_repository.dart';
import 'package:luymate/features/budgets/presentation/budgets_screen.dart';
import 'package:luymate/features/goals/data/goals_repository.dart';
import 'package:luymate/features/goals/presentation/goals_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

Budget budget(String id, int spent, int limit) => Budget(
  id: id,
  categoryKey: 'food',
  nameKm: 'អាហារ',
  nameEn: 'Food',
  limit: Money(limit, Currency.khr),
  spent: Money(spent, Currency.khr),
);

void main() {
  testWidgets('budgets are rings coloured by level: exactly 100% already counts as over', (tester) async {
    await pumpWith(
      tester,
      const BudgetsScreen(),
      overrides: [
        budgetsProvider.overrideWith((ref) async => [budget('ok', 10000, 100000), budget('full', 100000, 100000)]),
      ],
    );
    final rings = tester.widgetList<ProgressRing>(find.byType(ProgressRing)).toList();
    expect(rings, hasLength(2));
    expect(rings[0].color, LuyColors.light.ok);
    expect(rings[1].color, LuyColors.light.over);
    expect(find.byKey(const ValueKey('budget-status-full')), findsOneWidget);
  });

  testWidgets('a completed goal is a lotus in full bloom', (tester) async {
    await pumpWith(
      tester,
      const GoalsScreen(),
      overrides: [
        goalsProvider.overrideWith(
          (ref) async => [
            const SavingsGoal(
              id: 'g',
              name: 'ម៉ូតូ',
              target: Money(120000, Currency.usd),
              saved: Money(120000, Currency.usd),
            ),
          ],
        ),
      ],
    );
    final lotus = tester.widget<Lotus>(find.byType(Lotus));
    expect(Lotus.petalsFor(lotus.progress), 8);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
