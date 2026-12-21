import 'package:flutter/semantics.dart' show CustomSemanticsAction, SemanticsAction;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/dates/friendly_date.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_client.dart';
import 'package:luymate/features/categories/data/categories_repository.dart';
import 'package:luymate/features/categories/presentation/category_picker.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/insights/data/insights_repository.dart';
import 'package:luymate/features/insights/presentation/insights_screen.dart';
import 'package:luymate/features/settings/application/locale_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/transactions/presentation/history_screen.dart';
import 'package:luymate/features/transactions/presentation/transaction_form_screen.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:luymate/features/wallets/presentation/wallets_screen.dart';
import 'package:luymate/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_server.dart';
import '../../support/harness.dart';

const cash = Wallet(id: 'w_khr', name: 'សាច់ប្រាក់ រៀល', balance: Money(12000, Currency.khr), archived: false);
const aba = Wallet(id: 'w_usd', name: 'ABA', balance: Money(100, Currency.usd), archived: false);
const cats = [
  Category(key: 'food', kind: 'expense', nameKm: 'អាហារ', nameEn: 'Food'),
  Category(key: 'salary', kind: 'income', nameKm: 'ប្រាក់ខែ', nameEn: 'Salary'),
  Category(key: 'c_street_food', kind: 'expense', nameKm: 'អាហារតាមផ្លូវ', nameEn: 'Street food', system: false),
];

class FakeTxRepo extends TransactionsRepository {
  FakeTxRepo([this.pages = const []]) : super(Dio());
  final List<TxnPage> pages;
  final created = <(TxnInput, String)>[];
  final cursors = <String?>[];
  final deleted = <String>[];

  @override
  Future<void> delete(String id) async => deleted.add(id);

  @override
  Future<Txn> create(TxnInput input, {required String clientId}) async {
    created.add((input, clientId));
    return Txn(
      id: 'tx',
      walletId: input.walletId,
      type: input.type,
      money: input.money,
      categoryKey: input.categoryKey,
      localDate: input.localDate,
    );
  }

  @override
  Future<TxnPage> list({String? cursor, String? walletId, int limit = 50}) async {
    cursors.add(cursor);
    return pages[cursors.length - 1];
  }
}

Txn tx(String id, String date, Money m, {String type = 'expense'}) =>
    Txn(id: id, walletId: 'w', type: type, money: m, categoryKey: 'food', localDate: date);

final baseOverrides = <Override>[
  walletsProvider.overrideWith((ref) async => [cash, aba]),
  categoriesProvider.overrideWith((ref) async => cats),
  dailySummaryProvider.overrideWith((ref) async => DailySummary(date: 'd', expense: {}, income: {}, count: 0)),
];

void main() {
  group('LM-022 wallets', () {
    testWidgets('balances show symbol and minor-unit formatting with Khmer digits', (tester) async {
      await pumpWith(tester, const WalletsScreen(), overrides: baseOverrides);
      expect(find.text('១២,០០០ ៛'), findsOneWidget);
      expect(find.text(r'$១.០០'), findsOneWidget);
    });

    testWidgets('validation messages are in Khmer', (tester) async {
      final l10n = await AppLocalizations.delegate.load(const Locale('km'));
      expect(
        validateWallet(l10n, name: '  ', opening: '', currency: Currency.khr),
        'សូមបញ្ចូលឈ្មោះ (មិនលើស ៤០ តួអក្សរ)',
      );
      expect(validateWallet(l10n, name: 'A', opening: '10.5', currency: Currency.khr), l10n.invalidOpeningBalance);
      expect(validateWallet(l10n, name: 'A', opening: '10.50', currency: Currency.usd), isNull);
      expect(validateWallet(l10n, name: 'A', opening: '', currency: Currency.khr), isNull);

      await pumpWith(tester, const WalletsScreen(), overrides: baseOverrides);
      await tester.tap(find.text('កាបូបថ្មី'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wallet-save')));
      await tester.pumpAndSettle();
      expect(find.text('សូមបញ្ចូលឈ្មោះ (មិនលើស ៤០ តួអក្សរ)'), findsOneWidget);
    });
  });

  group('LM-041 category picker', () {
    for (final (locale, food, custom) in [
      (const Locale('km'), 'អាហារ', 'អាហារតាមផ្លូវ'),
      (const Locale('en'), 'Food', 'Street food'),
    ]) {
      testWidgets('shows ${locale.languageCode} names, only for the requested kind, including custom ones', (
        tester,
      ) async {
        await pumpWith(
          tester,
          const Scaffold(body: CategoryPicker(kind: 'expense')),
          overrides: baseOverrides,
          locale: locale,
        );
        expect(find.text(food), findsOneWidget);
        expect(find.text(custom), findsOneWidget);
        expect(find.text(locale.languageCode == 'km' ? 'ប្រាក់ខែ' : 'Salary'), findsNothing);
      });
    }
  });

  group('LM-031 manual entry', () {
    Future<FakeTxRepo> fill(WidgetTester tester, {required String wallet, required String amount}) async {
      final repo = FakeTxRepo();
      await pumpWith(
        tester,
        const TransactionFormScreen(),
        overrides: [...baseOverrides, transactionsRepositoryProvider.overrideWithValue(repo)],
      );
      await tester.tap(find.byKey(const ValueKey('form-wallet')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(wallet).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('form-amount')), amount);
      await tester.tap(find.byKey(const ValueKey('form-category')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('category-food')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('form-save')));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('4.50 in a USD wallet sends amountMinor 450', (tester) async {
      final repo = await fill(tester, wallet: r'ABA ($)', amount: '4.50');
      final (input, clientId) = repo.created.single;
      expect(input.money, const Money(450, Currency.usd));
      expect(input.toJson()['amountMinor'], 450);
      expect(input.toJson()['currency'], 'USD');
      expect(input.categoryKey, 'food');
      expect(clientId, matches(RegExp(r'^[0-9a-f-]{36}$')));
    });

    testWidgets('KHR input rejects decimals', (tester) async {
      final repo = await fill(tester, wallet: 'សាច់ប្រាក់ រៀល (៛)', amount: '12.5');
      expect(repo.created, isEmpty);
      expect(find.text('ប្រាក់រៀលត្រូវតែជាចំនួនគត់ធំជាងសូន្យ'), findsOneWidget);
    });

    test('today is the Phnom Penh date', () {
      expect(phnomPenhToday(DateTime.utc(2026, 12, 18, 16, 59)), '2026-12-18');
      expect(phnomPenhToday(DateTime.utc(2026, 12, 18, 17, 0)), '2026-12-19');
    });
  });

  group('LM-032 history', () {
    testWidgets('groups by localDate with per-currency day totals, never mixed; loads the next page', (tester) async {
      final repo = FakeTxRepo([
        TxnPage([
          tx('a', '2026-12-18', const Money(12000, Currency.khr)),
          tx('b', '2026-12-18', const Money(200, Currency.usd)),
          tx('c', '2026-12-18', const Money(50000, Currency.usd), type: 'income'),
        ], 'cursor1'),
        TxnPage([tx('d', '2026-12-17', const Money(3000, Currency.khr))], null),
      ]);
      await pumpWith(
        tester,
        const HistoryScreen(),
        overrides: [...baseOverrides, transactionsRepositoryProvider.overrideWithValue(repo)],
      );
      expect(find.text(friendlyDate('2026-12-18', today: phnomPenhToday(), khmer: true)), findsOneWidget);
      // Income is not part of the spending total; KHR and USD are listed separately.
      expect(find.text(r'១២,០០០ ៛ · $២.០០'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(repo.cursors, [null, 'cursor1']);
      expect(find.text(friendlyDate('2026-12-17', today: phnomPenhToday(), khmer: true)), findsOneWidget);
      expect(find.text('៣,០០០ ៛'), findsWidgets);
    });

    testWidgets('delete works without swiping: screen-reader action and long press, both ask first', (tester) async {
      final repo = FakeTxRepo([
        TxnPage([
          tx('a', '2026-12-18', const Money(12000, Currency.khr)),
          tx('b', '2026-12-18', const Money(200, Currency.usd)),
        ], null),
      ]);
      await pumpWith(
        tester,
        const HistoryScreen(),
        overrides: [...baseOverrides, transactionsRepositoryProvider.overrideWithValue(repo)],
      );
      final row = find.text('-១២,០០០ ៛');
      final action = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'លុប'));
      final node = tester.getSemantics(row);
      expect(node.getSemanticsData().customSemanticsActionIds, contains(action));

      node.owner!.performAction(node.id, SemanticsAction.customAction, action);
      await tester.pumpAndSettle();
      await tester.tap(find.text('បោះបង់'));
      await tester.pumpAndSettle();
      expect(repo.deleted, isEmpty, reason: 'cancelling deletes nothing');

      node.owner!.performAction(node.id, SemanticsAction.customAction, action);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'លុប'));
      await tester.pumpAndSettle();
      expect(repo.deleted, ['a']);
      expect(row, findsNothing);

      await tester.longPress(find.text(r'-$២.០០'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'លុប'));
      await tester.pumpAndSettle();
      expect(repo.deleted, ['a', 'b']);
    });

    test('dayExpenseTotals keeps currencies apart', () {
      final t = dayExpenseTotals([
        tx('a', 'd', const Money(1000, Currency.khr)),
        tx('b', 'd', const Money(2000, Currency.khr)),
        tx('c', 'd', const Money(150, Currency.usd)),
      ]);
      expect(t, {Currency.khr: const Money(3000, Currency.khr), Currency.usd: const Money(150, Currency.usd)});
    });
  });

  group('LM-082/083 insights', () {
    testWidgets('one chart per currency with Khmer category labels; comparison per currency', (tester) async {
      final m = MonthlySummary.fromJson({
        'month': '2026-12',
        'expense': {'USD': 250, 'KHR': 18000},
        'income': {'USD': 0, 'KHR': 0},
        'byCategory': [
          {'categoryKey': 'food', 'nameKm': 'អាហារ', 'nameEn': 'Food', 'currency': 'KHR', 'totalMinor': 15000},
          {
            'categoryKey': 'transport',
            'nameKm': 'ការធ្វើដំណើរ',
            'nameEn': 'Transport',
            'currency': 'KHR',
            'totalMinor': 3000,
          },
          {'categoryKey': 'food', 'nameKm': 'អាហារ', 'nameEn': 'Food', 'currency': 'USD', 'totalMinor': 250},
        ],
      });
      final cmp = Comparison.fromJson({
        'current': {
          'expense': {'USD': 100, 'KHR': 20000},
        },
        'comparison': {
          'expense': {'USD': 0, 'KHR': 30000},
        },
        'difference': {
          'expense': {'USD': 100, 'KHR': -10000},
        },
      });
      await pumpWith(
        tester,
        const InsightsScreen(),
        overrides: [
          monthlySummaryProvider.overrideWith((ref, month) async => m),
          comparisonProvider.overrideWith((ref) async => cmp),
        ],
      );
      final khrChart = find.byKey(const ValueKey('chart-KHR'));
      final usdChart = find.byKey(const ValueKey('chart-USD'));
      expect(find.descendant(of: khrChart, matching: find.text('១៥,០០០ ៛')), findsOneWidget);
      expect(find.descendant(of: khrChart, matching: find.text('ការធ្វើដំណើរ')), findsOneWidget);
      expect(find.descendant(of: usdChart, matching: find.text(r'$២.៥០')), findsOneWidget);
      expect(find.descendant(of: usdChart, matching: find.text('ការធ្វើដំណើរ')), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('compare-KHR')), 200);
      expect(
        find.descendant(of: find.byKey(const ValueKey('compare-KHR')), matching: find.text('-១០,០០០ ៛')),
        findsOneWidget,
      );
    });
  });

  group('LM-013 language', () {
    testWidgets('restarting keeps the chosen language', (tester) async {
      FlutterSecureStorage.setMockInitialValues({'locale': 'en'});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWith((ref) => memoryDb()),
            apiHealthProvider.overrideWith((ref) async => true),
            dailySummaryProvider.overrideWith(
              (ref) async => DailySummary(
                date: 'd',
                expense: {for (final c in Currency.values) c: Money(0, c)},
                income: const {},
                count: 0,
              ),
            ),
          ],
          child: const LuyMateApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Today's spending"), findsOneWidget);
    });

    test('changing language saves it and calls PATCH /users/me', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final server = FakeServer((o) => (200, {'id': 'u', 'displayName': null, 'locale': 'en'}));
      final container = ProviderContainer(
        overrides: [dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server)],
      );
      addTearDown(container.dispose);
      await container.read(localeControllerProvider.notifier).select(const Locale('en'));
      expect(container.read(localeControllerProvider), const Locale('en'));
      expect(await const FlutterSecureStorage().read(key: 'locale'), 'en');
      final patch = server.requests.single;
      expect((patch.method, patch.path), ('PATCH', '/api/v1/users/me'));
      expect(patch.data, {'locale': 'en'});
    });

    test('offline: the choice still applies locally', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final server = FakeServer((o) => (503, {}));
      final container = ProviderContainer(
        overrides: [dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server)],
      );
      addTearDown(container.dispose);
      await container.read(localeControllerProvider.notifier).select(const Locale('en'));
      expect(container.read(localeControllerProvider), const Locale('en'));
    });
  });
}
