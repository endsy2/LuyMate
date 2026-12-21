import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/ui/money_coin.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/home/presentation/home_screen.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

Txn txn(String id, int riel, String cat, {String type = 'expense'}) =>
    Txn(id: id, walletId: 'w', type: type, money: Money(riel, Currency.khr), categoryKey: cat, localDate: '2026-12-20');

class FakeHistory extends HistoryController {
  FakeHistory(this.items);
  final List<Txn> items;
  @override
  HistoryState build() => HistoryState(items: items, done: true);
}

Future<void> pumpHome(
  WidgetTester tester,
  List<Txn> items, {
  double textScale = 1,
  Size size = const Size(400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await pumpWith(
    tester,
    const HomeScreen(),
    overrides: [
      apiHealthProvider.overrideWith((ref) async => true),
      dailySummaryProvider.overrideWith(
        (ref) async => DailySummary(
          date: '2026-12-20',
          expense: {Currency.khr: const Money(999999999, Currency.khr), Currency.usd: const Money(250, Currency.usd)},
          income: const {},
          count: 4,
        ),
      ),
      historyControllerProvider.overrideWith(() => FakeHistory(items)),
    ],
  );
}

void main() {
  final items = [
    txn('a', 12000, 'food'),
    txn('b', 5000, 'drinks'),
    txn('c', 300000, 'salary', type: 'income'),
    txn('d', 7000, 'transport'),
  ];

  testWidgets('Home shows today as two coins and the 3 latest transactions', (tester) async {
    await pumpHome(tester, items);
    expect(find.byType(MoneyCoin), findsNWidgets(2));
    expect(find.byKey(const ValueKey('today-KHR')), findsOneWidget);
    expect(find.byKey(const ValueKey('today-USD')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent-c')), findsOneWidget);
    expect(find.byKey(const ValueKey('recent-d')), findsNothing, reason: 'only the 3 latest');
    expect(find.text('+៣០០,០០០ ៛'), findsOneWidget);
    expect(find.text('ដំណើរការ'), findsNothing, reason: 'hidden while the server is fine');
  });

  testWidgets('Home fits a small phone at 2x text with huge amounts', (tester) async {
    await pumpHome(tester, items, textScale: 2, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no transactions yet, Home invites the first one', (tester) async {
    await pumpHome(tester, const []);
    expect(find.byKey(const ValueKey('recent-empty')), findsOneWidget);
  });
}
