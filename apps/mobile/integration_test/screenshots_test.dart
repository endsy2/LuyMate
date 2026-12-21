// Design screenshots of every screen with sample Khmer data, light and dark. No server needed.
//   SHOT_DIR=/tmp/shots flutter drive --driver test_driver/integration_test.dart \
//     --target integration_test/screenshots_test.dart -d <android device>
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/app/router.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/features/assistant/data/assistant_repository.dart';
import 'package:luymate/features/assistant/data/models/assistant_models.dart';
import 'package:luymate/features/budgets/data/budgets_repository.dart';
import 'package:luymate/features/categories/data/categories_repository.dart';
import 'package:luymate/features/goals/data/goals_repository.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/insights/data/insights_repository.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:material_ui/material_ui.dart';

Money r(int v) => Money(v, Currency.khr);
Money d(int v) => Money(v, Currency.usd);

Txn tx(String id, String date, Money m, String cat, {String type = 'expense', String? note}) =>
    Txn(id: id, walletId: 'w', type: type, money: m, categoryKey: cat, localDate: date, note: note);

class SampleHistory extends HistoryController {
  @override
  HistoryState build() => HistoryState(
    done: true,
    items: [
      tx('1', '2026-12-20', r(12000), 'food', note: 'បាយសាច់ជ្រូក'),
      tx('2', '2026-12-20', d(250), 'drinks', note: 'កាហ្វេទឹកដោះគោ'),
      tx('3', '2026-12-20', r(8000), 'transport', note: 'PassApp'),
      tx('4', '2026-12-19', r(1200000), 'salary', type: 'income'),
      tx('5', '2026-12-19', d(1500), 'shopping'),
      tx('6', '2026-12-19', r(25000), 'phone_internet'),
    ],
  );
}

const km001 = DraftTransaction(
  type: TransactionType.expense,
  amountMinor: 12000,
  currency: 'KHR',
  categoryKey: 'food',
  walletId: 'k',
  localDate: '2026-12-20',
  amountSource: 'text',
);
const coffee = DraftTransaction(
  type: TransactionType.expense,
  amountMinor: 250,
  currency: 'USD',
  categoryKey: 'drinks',
  walletId: 'u',
  localDate: '2026-12-20',
  amountSource: 'text',
);

class SampleAssistant extends AssistantRepository {
  SampleAssistant() : super(Dio());

  @override
  Future<AssistantResponse> chat(String message, {required String locale, bool voiceReply = false}) async =>
      const AssistantResponse(
        requestId: 'r',
        intent: 'CREATE_EXPENSE',
        status: AssistantStatus.preview,
        message: AssistantMessage(text: 'សូមពិនិត្យ', locale: 'km'),
        draft: Draft(id: 'drf', expiresAt: 0, transactions: [km001, coffee]),
      );

  @override
  Future<ConfirmResult> confirm(String draftId, {required String locale, bool voiceReply = false}) async =>
      const ConfirmResult(
        draftId: 'drf',
        replayed: false,
        transactionIds: ['drf_0', 'drf_1'],
        message: AssistantMessage(text: 'បានរក្សាទុក ២ ប្រតិបត្តិការ។ ចំណាយថ្ងៃនេះ ៣៧,៥០០ ៛ និង \$៤.៥០។', locale: 'km'),
      );

  @override
  Future<AssistantResponse> voice(
    Uint8List audio, {
    required String filename,
    required int durationMs,
    required String locale,
    bool voiceReply = false,
  }) => chat('', locale: locale);
}

final overrides = [
  apiHealthProvider.overrideWith((ref) async => true),
  dailySummaryProvider.overrideWith(
    (ref) async => DailySummary(
      date: '2026-12-20',
      expense: {Currency.khr: r(37500), Currency.usd: d(450)},
      income: {Currency.khr: r(0), Currency.usd: d(0)},
      count: 5,
    ),
  ),
  historyControllerProvider.overrideWith(SampleHistory.new),
  categoriesProvider.overrideWith(
    (ref) async => const [
      Category(key: 'food', kind: 'expense', nameKm: 'អាហារ', nameEn: 'Food'),
      Category(key: 'drinks', kind: 'expense', nameKm: 'ភេសជ្ជៈ', nameEn: 'Drinks'),
      Category(key: 'transport', kind: 'expense', nameKm: 'ការធ្វើដំណើរ', nameEn: 'Transport'),
      Category(key: 'shopping', kind: 'expense', nameKm: 'ទិញឥវ៉ាន់', nameEn: 'Shopping'),
      Category(key: 'phone_internet', kind: 'expense', nameKm: 'ទូរស័ព្ទ និងអ៊ីនធឺណិត', nameEn: 'Phone'),
      Category(key: 'salary', kind: 'income', nameKm: 'ប្រាក់ខែ', nameEn: 'Salary'),
    ],
  ),
  walletsProvider.overrideWith(
    (ref) async => [
      Wallet(id: 'k', name: 'សាច់ប្រាក់', balance: r(385000), archived: false),
      Wallet(id: 'u', name: 'ABA', balance: d(124550), archived: false),
      Wallet(id: 'o', name: 'Wing ចាស់', balance: r(0), archived: true),
    ],
  ),
  monthlySummaryProvider.overrideWith(
    (ref, _) async => MonthlySummary(
      month: '2026-12',
      expense: const {},
      income: const {},
      byCategory: [
        CategoryTotal(categoryKey: 'food', nameKm: 'អាហារ', nameEn: 'Food', total: r(420000)),
        CategoryTotal(categoryKey: 'transport', nameKm: 'ការធ្វើដំណើរ', nameEn: 'Transport', total: r(160000)),
        CategoryTotal(categoryKey: 'phone_internet', nameKm: 'ទូរស័ព្ទ និងអ៊ីនធឺណិត', nameEn: 'Phone', total: r(50000)),
        CategoryTotal(categoryKey: 'drinks', nameKm: 'ភេសជ្ជៈ', nameEn: 'Drinks', total: d(3200)),
        CategoryTotal(categoryKey: 'shopping', nameKm: 'ទិញឥវ៉ាន់', nameEn: 'Shopping', total: d(4500)),
      ],
    ),
  ),
  comparisonProvider.overrideWith(
    (ref) async => Comparison(
      current: {Currency.khr: r(630000), Currency.usd: d(7700)},
      previous: {Currency.khr: r(700000), Currency.usd: d(5200)},
      difference: {Currency.khr: r(-70000), Currency.usd: d(2500)},
    ),
  ),
  budgetsProvider.overrideWith(
    (ref) async => [
      Budget(id: 'b1', categoryKey: 'food', nameKm: 'អាហារ', nameEn: 'Food', limit: r(600000), spent: r(420000)),
      Budget(
        id: 'b2',
        categoryKey: 'transport',
        nameKm: 'ការធ្វើដំណើរ',
        nameEn: 'Transport',
        limit: r(180000),
        spent: r(160000),
      ),
      Budget(
        id: 'b3',
        categoryKey: 'shopping',
        nameKm: 'ទិញឥវ៉ាន់',
        nameEn: 'Shopping',
        limit: d(4000),
        spent: d(4500),
      ),
    ],
  ),
  goalsProvider.overrideWith(
    (ref) async => [
      SavingsGoal(id: 'g1', name: 'ម៉ូតូថ្មី', target: d(120000), saved: d(24000)),
      SavingsGoal(id: 'g2', name: 'ទៅលេងសៀមរាប', target: r(1200000), saved: r(660000)),
      SavingsGoal(id: 'g3', name: 'ទូរស័ព្ទ', target: d(30000), saved: d(30000)),
    ],
  ),
  assistantRepositoryProvider.overrideWithValue(SampleAssistant()),
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final dark in [false, true]) {
    testWidgets('screens (${dark ? 'dark' : 'light'})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final container = ProviderContainer(overrides: overrides);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LuyMateApp()));
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 20),
      );
      final mode = dark ? 'dark' : 'light';
      final router = container.read(routerProvider);

      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        await binding.takeScreenshot('${mode}_$name');
      }

      await shot('01_home');
      for (final (path, name) in [
        ('/transactions', '02_history'),
        ('/insights', '03_insights'),
        ('/more', '04_more'),
      ]) {
        router.go(path);
        await shot(name);
      }
      for (final (path, name) in [
        ('/wallets', '05_wallets'),
        ('/budgets', '06_budgets'),
        ('/goals', '07_goals'),
        ('/settings', '08_settings'),
        ('/transactions/new', '09_add'),
      ]) {
        router.go('/more');
        await tester.pumpAndSettle();
        router.push(path);
        await shot(name);
      }
      router.go('/');
      await tester.pumpAndSettle();
      router.push('/assistant');
      await shot('10_assistant_empty');
      await tester.enterText(
        find.byKey(const ValueKey('assistant-input')),
        'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ និងកាហ្វេ ២.៥ ដុល្លារ',
      );
      await tester.tap(find.byKey(const ValueKey('assistant-send')));
      await shot('11_assistant_preview');
      await tester.tap(find.byKey(const ValueKey('confirm-1')));
      await shot('12_assistant_saved');
    });
  }
}
