// Final-review findings for the creative redesign; each test failed before its fix.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:luymate/core/theme/app_theme.dart';
import 'package:luymate/core/theme/palette.dart';
import 'package:luymate/core/ui/empty_state.dart';
import 'package:luymate/core/ui/receipt_card.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/home/presentation/home_screen.dart';
import 'package:luymate/features/insights/data/insights_repository.dart';
import 'package:luymate/features/insights/presentation/insights_screen.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/transactions/presentation/history_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/harness.dart';

Color textColor(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color!;

void small(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

class FakeHistory extends HistoryController {
  FakeHistory(this.s);
  final HistoryState s;
  @override
  HistoryState build() => s;
}

void main() {
  testWidgets('F1: text, icons, stamp and buttons on the paper receipt stay readable in dark mode', (tester) async {
    final dark = AppTheme.dark();
    await tester.pumpWidget(
      MaterialApp(
        theme: dark,
        home: Scaffold(
          body: ReceiptCard(
            child: Builder(
              builder: (context) => Column(
                children: [
                  Text('សូមពិនិត្យ', style: Theme.of(context).textTheme.titleMedium),
                  const Icon(Icons.receipt_long_rounded),
                  const StampMark(label: 'បានរក្សាទុក'),
                  FilledButton(onPressed: () {}, child: const Text('បញ្ជាក់')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final paper = LuyColors.dark.receipt;
    expect(contrastRatio(textColor(tester, 'សូមពិនិត្យ'), paper), greaterThanOrEqualTo(4.5), reason: 'title');
    final icon = tester.widget<Icon>(find.byIcon(Icons.receipt_long_rounded));
    final iconColor = icon.color ?? IconTheme.of(tester.element(find.byIcon(Icons.receipt_long_rounded))).color!;
    expect(contrastRatio(iconColor, paper), greaterThanOrEqualTo(3), reason: 'icon');
    expect(contrastRatio(textColor(tester, 'បានរក្សាទុក'), paper), greaterThanOrEqualTo(3), reason: 'stamp');
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final bg =
        button.style?.backgroundColor?.resolve({}) ??
        Theme.of(tester.element(find.byType(FilledButton))).colorScheme.primary;
    expect(contrastRatio(bg, paper), greaterThanOrEqualTo(3), reason: 'button');
  });

  testWidgets('F2: a floating Khmer label sits inside the filled field, not on its edge', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(40),
            child: TextFormField(
              initialValue: 'x',
              decoration: const InputDecoration(labelText: 'កាបូប'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final label = tester.getRect(find.text('កាបូប'));
    final field = tester.getRect(find.byType(InputDecorator));
    expect(label.top, greaterThanOrEqualTo(field.top), reason: 'label top $label vs field $field');
  });

  testWidgets('F5: the month comparison fits at 2x text with a huge difference', (tester) async {
    small(tester);
    await pumpWith(
      tester,
      const InsightsScreen(),
      overrides: [
        monthlySummaryProvider.overrideWith(
          (ref, _) async => const MonthlySummary(month: 'm', expense: {}, income: {}, byCategory: []),
        ),
        comparisonProvider.overrideWith(
          (ref) async => const Comparison(
            current: {Currency.khr: Money(999999999, Currency.khr), Currency.usd: Money(0, Currency.usd)},
            previous: {Currency.khr: Money(0, Currency.khr), Currency.usd: Money(0, Currency.usd)},
            difference: {Currency.khr: Money(999999999, Currency.khr), Currency.usd: Money(0, Currency.usd)},
          ),
        ),
      ],
    );
    await tester.scrollUntilVisible(find.byKey(const ValueKey('compare-KHR')), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('F7: Home shows the history error, not "no transactions yet"', (tester) async {
    await pumpWith(
      tester,
      const HomeScreen(),
      overrides: [
        apiHealthProvider.overrideWith((ref) async => false),
        dailySummaryProvider.overrideWith((ref) async => DailySummary.empty()),
        historyControllerProvider.overrideWith(
          () => FakeHistory(const HistoryState(error: NetworkException(timeout: false))),
        ),
      ],
    );
    expect(find.byKey(const ValueKey('recent-empty')), findsNothing);
    expect(find.byWidgetPredicate((w) => w is EmptyState && w.art == EmptyArt.offline), findsOneWidget);
  });

  testWidgets('F8: a long amount never squeezes the category name away at 2x text', (tester) async {
    small(tester);
    await pumpWith(
      tester,
      const HistoryScreen(),
      overrides: [
        historyControllerProvider.overrideWith(
          () => FakeHistory(
            const HistoryState(
              done: true,
              items: [
                Txn(
                  id: 'a',
                  walletId: 'w',
                  type: 'expense',
                  money: Money(999999999, Currency.khr),
                  categoryKey: 'food',
                  localDate: '2026-12-20',
                ),
              ],
            ),
          ),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('អាហារ')).width, greaterThan(40));
  });
}
