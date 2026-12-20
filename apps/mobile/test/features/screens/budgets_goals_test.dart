import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/features/budgets/data/budgets_repository.dart';
import 'package:luymate/features/budgets/presentation/budgets_screen.dart';
import 'package:luymate/features/goals/data/goals_repository.dart';
import 'package:luymate/features/goals/presentation/goals_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

Budget budget(String id, String currency, int limit, int spent) => Budget.fromJson({
  'id': id,
  'categoryKey': 'food',
  'nameKm': 'អាហារ',
  'nameEn': 'Food',
  'currency': currency,
  'month': '2026-12',
  'limitMinor': limit,
  'spentMinor': spent,
  'remainingMinor': limit - spent,
});

void main() {
  test('levels: < 80 % ok, 80–99 % near, ≥ 100 % over (integer maths)', () {
    expect(budget('a', 'KHR', 100000, 79999).level, BudgetLevel.ok);
    expect(budget('a', 'KHR', 100000, 80000).level, BudgetLevel.near);
    expect(budget('a', 'KHR', 100000, 100000).level, BudgetLevel.over);
    expect(budget('a', 'USD', 1000, 1500).percentUsed, 150);
  });

  testWidgets('LM-092 progress per currency; over budget is distinct (colour, icon, words)', (tester) async {
    await pumpWith(
      tester,
      const BudgetsScreen(),
      overrides: [
        budgetsProvider.overrideWith(
          (ref) async => [budget('khr', 'KHR', 100000, 120000), budget('usd', 'USD', 2000, 500)],
        ),
      ],
    );
    expect(find.text('១២០,០០០ ៛ ក្នុងចំណោម ១០០,០០០ ៛'), findsOneWidget);
    expect(find.text(r'$៥.០០ ក្នុងចំណោម $២០.០០'), findsOneWidget);
    expect(find.text('លើស ២០,០០០ ៛'), findsOneWidget);
    expect(find.text(r'នៅសល់ $១៥.០០'), findsOneWidget);
    final over = tester.widget<Text>(find.byKey(const ValueKey('budget-status-khr')));
    final ok = tester.widget<Text>(find.byKey(const ValueKey('budget-status-usd')));
    expect(over.data, 'លើសថវិកា');
    expect(ok.data, 'នៅក្នុងថវិកា');
    expect(over.style!.color, isNot(ok.style!.color));
    expect(find.byIcon(Icons.error), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('អាហារ: លើសថវិកា')), findsOneWidget);
  });

  testWidgets('LM-101 progress bar and amounts per goal currency', (tester) async {
    await pumpWith(
      tester,
      const GoalsScreen(),
      overrides: [
        goalsProvider.overrideWith(
          (ref) async => [
            SavingsGoal.fromJson({
              'id': 'g1',
              'name': 'ម៉ូតូ',
              'currency': 'USD',
              'targetMinor': 120000,
              'savedMinor': 30000,
              'remainingMinor': 90000,
              'targetDate': null,
            }),
          ],
        ),
      ],
    );
    expect(find.text(r'សន្សំបាន $៣០០.០០ ក្នុងចំណោម $១,២០០.០០'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, 0.25);
    expect(const Money(30000, Currency.usd).currency, Currency.usd);
  });
}
