import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/features/auth/data/auth_service.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/home/presentation/home_screen.dart';
import 'package:luymate/features/offline/offline_cache.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/transactions/presentation/history_screen.dart';
import 'package:luymate/features/transactions/presentation/transaction_form_screen.dart' show phnomPenhToday;
import 'package:luymate/features/wallets/data/wallets_repository.dart';

import '../../support/fake_server.dart';
import '../../support/harness.dart';

/// A server that can be switched off, like airplane mode.
class Switchable {
  bool online = true;
  void check() {
    if (!online) throw const NetworkException(timeout: false);
  }
}

class FakeAnalytics extends AnalyticsRepository {
  FakeAnalytics(this.net) : super(Dio());
  final Switchable net;
  @override
  Future<DailySummary> daily({String? date}) async {
    net.check();
    return DailySummary(
      date: phnomPenhToday(),
      expense: {Currency.khr: const Money(12000, Currency.khr), Currency.usd: const Money(200, Currency.usd)},
      income: {Currency.khr: const Money(0, Currency.khr), Currency.usd: const Money(0, Currency.usd)},
      count: 2,
    );
  }
}

class FakeWallets extends WalletsRepository {
  FakeWallets(this.net) : super(Dio());
  final Switchable net;
  @override
  Future<List<Wallet>> list() async {
    net.check();
    return const [Wallet(id: 'w', name: 'Cash', balance: Money(88000, Currency.khr), archived: false)];
  }
}

class FakeTx extends TransactionsRepository {
  FakeTx(this.net) : super(Dio());
  final Switchable net;
  @override
  Future<TxnPage> list({String? cursor, String? walletId, int limit = 50}) async {
    net.check();
    return const TxnPage([
      Txn(
        id: 't1',
        walletId: 'w',
        type: 'expense',
        money: Money(12000, Currency.khr),
        categoryKey: 'food',
        localDate: '2026-12-18',
      ),
    ], null);
  }
}

const input = TxnInput(
  walletId: 'w',
  type: 'expense',
  money: Money(5000, Currency.khr),
  categoryKey: 'food',
  localDate: '2026-12-18',
);

void main() {
  group('LM-120 read cache', () {
    testWidgets('home and history show cached data in airplane mode', (tester) async {
      final net = Switchable();
      final db = memoryDb();
      final overrides = [
        appDatabaseProvider.overrideWithValue(db),
        analyticsRepositoryProvider.overrideWithValue(FakeAnalytics(net)),
        walletsRepositoryProvider.overrideWithValue(FakeWallets(net)),
        transactionsRepositoryProvider.overrideWithValue(FakeTx(net)),
        apiHealthProvider.overrideWith((ref) async => net.online),
      ];
      // Online once: everything is cached.
      final online = ProviderContainer(overrides: overrides);
      await online.read(dailySummaryProvider.future);
      await online.read(walletsProvider.future);
      online.read(historyControllerProvider);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      online.dispose();

      net.online = false;
      await pumpWith(tester, const HomeScreen(), overrides: overrides.skip(1).toList(), db: db);
      expect(find.text('១២,០០០ ៛'), findsOneWidget);
      expect(find.text(r'$២.០០'), findsOneWidget);

      await pumpWith(tester, const HistoryScreen(), overrides: overrides.skip(1).toList(), db: db);
      expect(find.text('គ្មានអ៊ីនធឺណិត៖ បង្ហាញទិន្នន័យដែលបានរក្សាទុកចុងក្រោយ។'), findsOneWidget);
      expect(find.text('-១២,០០០ ៛'), findsOneWidget);

      final c = ProviderContainer(overrides: overrides);
      addTearDown(c.dispose);
      expect((await c.read(walletsProvider.future)).single.balance, const Money(88000, Currency.khr));
    });

    test('with no cache, offline still reports the network error', () async {
      final c = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          appDatabaseProvider.overrideWithValue(memoryDb()),
          analyticsRepositoryProvider.overrideWithValue(FakeAnalytics(Switchable()..online = false)),
        ],
      );
      addTearDown(c.dispose);
      await expectLater(c.read(dailySummaryProvider.future), throwsA(isA<NetworkException>()));
    });

    test('cache and outbox are cleared (account deletion / sign-out)', () async {
      final db = memoryDb();
      await db.saveWallets(const [Wallet(id: 'w', name: 'Cash', balance: Money(1, Currency.khr), archived: false)]);
      await db.putDoc('daily', {'x': 1});
      await OutboxService(db, FakeTx(Switchable())).enqueue(input, clientId: 'c1');
      await db.clearAll();
      expect(await db.wallets(), isEmpty);
      expect(await db.doc('daily'), isNull);
      expect(await OutboxService(db, FakeTx(Switchable())).entries(), isEmpty);
    });
  });

  group('LM-121 outbox', () {
    late FakeServer server;
    late int status;
    late OutboxService outbox;

    setUp(() {
      status = 201;
      server = FakeServer(
        (o) => status == 201
            ? (
                201,
                {
                  'id': 'tx_${(o.data as Map)['clientId']}',
                  'walletId': 'w',
                  'type': 'expense',
                  'amountMinor': 5000,
                  'currency': 'KHR',
                  'categoryKey': 'food',
                  'localDate': '2026-12-18',
                },
              )
            : (
                status,
                {
                  'error': {'code': 'CURRENCY_MISMATCH', 'message': 'x'},
                },
              ),
      );
      outbox = OutboxService(
        memoryDb(),
        TransactionsRepository(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
      );
    });

    test('retried and concurrent syncs never duplicate: one POST with the same clientId', () async {
      await outbox.enqueue(input, clientId: 'client-1');
      await outbox.enqueue(input, clientId: 'client-1'); // a double tap queues it once
      final results = await Future.wait([outbox.flush(), outbox.flush()]);
      expect(results, [1, 1]); // both callers share one flush
      expect(await outbox.flush(), 0);
      expect(server.requests, hasLength(1));
      expect((server.requests.single.data as Map)['clientId'], 'client-1');
      expect((server.requests.single.data as Map)['amountMinor'], 5000);
      expect(await outbox.entries(), isEmpty);
    });

    test('a server refusal is kept as a conflict for the user, not retried forever', () async {
      status = 409;
      await outbox.enqueue(input, clientId: 'client-2');
      expect(await outbox.flush(), 0);
      expect((await outbox.entries()).single.failedCode, 'CURRENCY_MISMATCH');
      await outbox.flush();
      expect(server.requests, hasLength(1));
      await outbox.discard('client-2');
      expect(await outbox.entries(), isEmpty);
    });

    testWidgets('conflicts and pending entries are shown in history', (tester) async {
      final db = memoryDb();
      final svc = OutboxService(db, FakeTx(Switchable()..online = false));
      await tester.runAsync(() async {
        await svc.enqueue(input, clientId: 'waiting');
        await svc.enqueue(input, clientId: 'refused');
        await (db.update(db.outbox)..where((t) => t.clientId.equals('refused'))).write(
          const OutboxCompanion(failedCode: Value('CURRENCY_MISMATCH')),
        );
      });
      await pumpWith(
        tester,
        const HistoryScreen(),
        overrides: [transactionsRepositoryProvider.overrideWithValue(FakeTx(Switchable()..online = false))],
        db: db,
      );
      expect(find.text('១ កំពុងរង់ចាំធ្វើសមកាលកម្ម'), findsOneWidget);
      expect(find.textContaining('រូបិយប័ណ្ណមិនត្រូវនឹងកាបូបទេ'), findsOneWidget);
    });
  });

  test('sign-out forgets tokens and the device id', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'a',
      'refresh_token': 'r',
      'device_id': 'd',
      'locale': 'en',
    });
    const s = FlutterSecureStorage();
    await AuthService(s, Dio()).signOut();
    for (final k in ['access_token', 'refresh_token', 'device_id']) {
      expect(await s.read(key: k), isNull, reason: k);
    }
    expect(await s.read(key: 'locale'), 'en'); // language choice is kept
  });
}
