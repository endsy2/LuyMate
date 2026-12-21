// Regression tests for the mobile code review findings (high + medium).
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_client.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:luymate/features/assistant/application/assistant_controller.dart';
import 'package:luymate/features/assistant/application/voice_recorder.dart';
import 'package:luymate/features/assistant/presentation/voice_input_button.dart';
import 'package:luymate/features/assistant/data/assistant_repository.dart';
import 'package:luymate/features/assistant/data/models/assistant_models.dart';
import 'package:luymate/features/offline/offline_cache.dart';
import 'package:luymate/features/settings/presentation/settings_screen.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:luymate/features/wallets/presentation/wallets_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_server.dart';
import '../support/harness.dart';

const item = DraftTransaction(
  type: TransactionType.expense,
  amountMinor: 12000,
  currency: 'KHR',
  categoryKey: 'food',
  walletId: 'w',
  localDate: '2026-12-18',
);

class GatedRepo extends AssistantRepository {
  GatedRepo() : super(Dio());
  final editGate = Completer<void>();
  int confirms = 0;
  @override
  Future<AssistantResponse> chat(String message, {required String locale, bool voiceReply = false}) async =>
      const AssistantResponse(
        requestId: 'r',
        intent: 'CREATE_EXPENSE',
        status: AssistantStatus.preview,
        message: AssistantMessage(text: 'p', locale: 'km'),
        draft: Draft(id: 'drf', expiresAt: 0, transactions: [item]),
      );
  @override
  Future<Draft> updateDraft(String draftId, List<DraftTransaction> items, {required String locale}) async {
    await editGate.future;
    return Draft(id: draftId, expiresAt: 0, transactions: items);
  }

  @override
  Future<ConfirmResult> confirm(String draftId, {required String locale, bool voiceReply = false}) async {
    confirms++;
    return const ConfirmResult(
      draftId: 'drf',
      replayed: false,
      transactionIds: ['drf_0'],
      message: AssistantMessage(text: 'ok', locale: 'km'),
    );
  }
}

class CountingWallets extends WalletsRepository {
  CountingWallets() : super(Dio());
  final gate = Completer<void>();
  int creates = 0;
  @override
  Future<List<Wallet>> list() async => const [];
  @override
  Future<Wallet> create({required String name, required Currency currency, required int openingBalanceMinor}) async {
    creates++;
    await gate.future;
    return Wallet(id: 'n', name: name, balance: Money(openingBalanceMinor, currency), archived: false);
  }
}

void main() {
  test('HIGH: deleting the account also drops the old chat and history held in memory', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'a', 'refresh_token': 'r', 'device_id': 'd'});
    final server = FakeServer((o) => (202, <String, Object>{}));
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(memoryDb()),
        dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
        assistantRepositoryProvider.overrideWithValue(GatedRepo()),
      ],
    );
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    await c.read(assistantControllerProvider.notifier).send('ចាយ ១២០០០ រៀល');
    expect(c.read(assistantControllerProvider).entries, isNotEmpty);

    final db = c.read(appDatabaseProvider);
    await db.saveTransactions([_row('old')]);
    await OutboxService(db, TransactionsRepository(Dio())).enqueue(_input, clientId: 'waiting');

    await deleteAccountEverywhere(c.read, c.invalidate);

    expect(server.closedByForce, isTrue, reason: 'late answers must not refill the wiped cache');
    expect(await db.transactions(), isEmpty);
    expect(await db.select(db.outbox).get(), isEmpty);
    expect(server.requests.single.method, 'DELETE');
    expect(server.requests.single.uri.toString(), endsWith('/api/v1/users/me?confirm=DELETE'));
    expect(c.read(assistantControllerProvider).entries, isEmpty);
    expect(await const FlutterSecureStorage().read(key: 'device_id'), isNull);
  });

  test(
    'MEDIUM: confirm is ignored while an edit is in flight, and the edit never re-opens a confirmed draft',
    () async {
      final repo = GatedRepo();
      final c = ProviderContainer(overrides: [assistantRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      c.listen(assistantControllerProvider, (_, _) {});
      final ctrl = c.read(assistantControllerProvider.notifier);
      await ctrl.send('x');
      final edit = ctrl.editDraft(1, [item.copyWith(amountMinor: 15000)]);
      await ctrl.confirm(1);
      expect(repo.confirms, 0, reason: 'confirm while editing must wait for the edit');
      expect(c.read(assistantControllerProvider).entries[1].draftStatus, DraftStatus.editing);
      repo.editGate.complete();
      await edit;
      final entry = c.read(assistantControllerProvider).entries[1];
      expect(entry.draftStatus, DraftStatus.pending);
      expect(entry.response!.draft!.transactions.single.amountMinor, 15000);
    },
  );

  test('MEDIUM: a 5xx during outbox sync keeps the entry waiting; a 4xx is a conflict', () async {
    var status = 503;
    final server = FakeServer(
      (o) => (
        status,
        {
          'error': {'code': status == 503 ? 'HTTP_503' : 'CURRENCY_MISMATCH', 'message': 'x'},
        },
      ),
    );
    final outbox = OutboxService(
      memoryDb(),
      TransactionsRepository(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
    );
    const input = TxnInput(
      walletId: 'w',
      type: 'expense',
      money: Money(5000, Currency.khr),
      categoryKey: 'food',
      localDate: '2026-12-18',
    );
    await outbox.enqueue(input, clientId: 'c');
    await outbox.flush();
    expect((await outbox.entries()).single.failedCode, isNull, reason: '503 is temporary');
    status = 409;
    await outbox.flush();
    expect((await outbox.entries()).single.failedCode, 'CURRENCY_MISMATCH');
  });

  test('LM-130 L3: a suspended outbox sends nothing (no sync, no re-registration during deletion)', () async {
    final server = FakeServer((o) => (201, <String, Object>{}));
    final outbox = OutboxService(
      memoryDb(),
      TransactionsRepository(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
    );
    await outbox.enqueue(
      const TxnInput(
        walletId: 'w',
        type: 'expense',
        money: Money(1, Currency.khr),
        categoryKey: 'food',
        localDate: '2026-12-18',
      ),
      clientId: 'c',
    );
    await outbox.suspend();
    expect(await outbox.flush(), 0);
    expect(server.requests, isEmpty);
  });

  test('a failed account deletion keeps the local data and lets the outbox sync again', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'a', 'device_id': 'd'});
    final db = memoryDb();
    final server = FakeServer(
      (o) => (
        503,
        {
          'error': {'code': 'X', 'message': 'x'},
        },
      ),
    );
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
      ],
    );
    addTearDown(c.dispose);
    final outbox = c.read(outboxServiceProvider);
    await outbox.enqueue(
      const TxnInput(
        walletId: 'w',
        type: 'expense',
        money: Money(1, Currency.khr),
        categoryKey: 'food',
        localDate: '2026-12-18',
      ),
      clientId: 'c',
    );
    await expectLater(deleteAccountEverywhere(c.read, c.invalidate), throwsA(isA<ApiException>()));
    expect(await outbox.entries(), hasLength(1));
    expect(await const FlutterSecureStorage().read(key: 'device_id'), 'd');
    await outbox.flush();
    expect(server.requests.map((r) => r.method), ['DELETE', 'POST']);
  });

  test('MEDIUM: a response the app cannot parse becomes a typed error', () async {
    final server = FakeServer((o) => (200, {'unexpected': true}));
    final repo = AssistantRepository(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server);
    await expectLater(
      repo.chat('x', locale: 'km'),
      throwsA(isA<ServerException>().having((e) => e.code, 'code', 'BAD_RESPONSE')),
    );
  });

  test('history invalidated mid-load shows and caches only the new result', () async {
    final tx = _GatedTx();
    final db = memoryDb();
    final c = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db), transactionsRepositoryProvider.overrideWithValue(tx)],
    );
    addTearDown(c.dispose);
    c.listen(historyControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    c.invalidate(historyControllerProvider); // e.g. a transaction was just saved
    c.read(historyControllerProvider);
    await Future<void>.delayed(Duration.zero);
    expect(tx.gates, hasLength(2), reason: 'the refresh must start its own request');
    tx.gates[1].complete(TxnPage([_row('new')], null));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    tx.gates[0].complete(TxnPage([_row('old')], null)); // the answer from before arrives last
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final s = c.read(historyControllerProvider);
    expect(s.items.map((t) => t.id), ['new']);
    expect((s.loading, s.done), (false, true));
    expect((await db.transactions()).map((t) => t.id), ['new']);
  });

  test('N8: a row deleted while the next page loads stays deleted', () async {
    final tx = _GatedTx();
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(memoryDb()),
        transactionsRepositoryProvider.overrideWithValue(tx),
      ],
    );
    addTearDown(c.dispose);
    c.listen(historyControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    tx.gates[0].complete(TxnPage([_row('a'), _row('b')], 'next'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final ctrl = c.read(historyControllerProvider.notifier);
    final more = ctrl.loadMore();
    await ctrl.delete('a');
    tx.gates[1].complete(TxnPage([_row('c')], null));
    await more;
    expect(c.read(historyControllerProvider).items.map((t) => t.id), ['b', 'c']);
  });

  test('a reply that arrives after the chat was reset is dropped', () async {
    final repo = _LateChat();
    final c = ProviderContainer(overrides: [assistantRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    final sending = c.read(assistantControllerProvider.notifier).send('x');
    c.invalidate(assistantControllerProvider);
    expect(c.read(assistantControllerProvider).entries, isEmpty);
    repo.gate.complete();
    await sending;
    expect(c.read(assistantControllerProvider).entries, isEmpty);
    expect(c.read(assistantControllerProvider).sending, isFalse);
  });

  test('if wiping the phone fails, the rest is still wiped and the error is reported', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'a', 'device_id': 'd'});
    final server = FakeServer((o) => (202, <String, Object>{}));
    final c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(_BrokenDb()),
        dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
      ],
    );
    addTearDown(c.dispose);
    await expectLater(deleteAccountEverywhere(c.read, c.invalidate), throwsA(isA<StateError>()));
    expect(await const FlutterSecureStorage().read(key: 'device_id'), isNull);
  });

  for (final (name, finder) in [
    ('stopping', find.byKey(const ValueKey('voice-stop'))),
    ('cancelling', find.byTooltip('បោះបង់')),
  ]) {
    testWidgets('closing the screen while $name neither throws nor sends', (tester) async {
      final recorder = _GatedRecorder()..startGate.complete();
      await pumpWith(
        tester,
        const Scaffold(body: VoiceInputButton()),
        overrides: [voiceRecorderProvider.overrideWithValue(recorder)],
      );
      await tester.tap(find.byKey(const ValueKey('voice-start')));
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      await tester.tap(finder);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      recorder.endGate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('MEDIUM: closing the screen while the mic is starting cancels the recording', (tester) async {
    final recorder = _GatedRecorder();
    await pumpWith(
      tester,
      const Scaffold(body: VoiceInputButton()),
      overrides: [voiceRecorderProvider.overrideWithValue(recorder)],
    );
    await tester.tap(find.byKey(const ValueKey('voice-start')));
    await tester.pump();
    await tester.pumpWidget(const SizedBox()); // the screen goes away mid-start
    recorder.startGate.complete();
    recorder.endGate.complete();
    await tester.pumpAndSettle();
    expect(recorder.started, 1);
    expect(recorder.cancelled, 1, reason: 'the mic must not stay on with no screen');
  });

  testWidgets('MEDIUM: a double tap on wallet Save creates one wallet', (tester) async {
    final repo = CountingWallets();
    await pumpWith(
      tester,
      const Scaffold(body: WalletDialog()),
      overrides: [walletsRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.enterText(find.byKey(const ValueKey('wallet-name')), 'ABA');
    await tester.tap(find.byKey(const ValueKey('wallet-save')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('wallet-save')), warnIfMissed: false);
    await tester.pump();
    repo.gate.complete();
    await tester.pumpAndSettle();
    expect(repo.creates, 1);
  });
}

class _GatedTx extends TransactionsRepository {
  _GatedTx() : super(Dio());

  /// One gate per request, in the order they were sent.
  final gates = <Completer<TxnPage>>[];
  @override
  Future<TxnPage> list({String? cursor, String? walletId, int limit = 50}) {
    gates.add(Completer<TxnPage>());
    return gates.last.future;
  }

  @override
  Future<void> delete(String id) async {}
}

class _GatedRecorder extends VoiceRecorder {
  final startGate = Completer<void>();
  final endGate = Completer<void>();
  int started = 0;
  int cancelled = 0;
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {
    started++;
    await startGate.future;
  }

  @override
  Future<VoiceClip> stop() async {
    await endGate.future;
    return VoiceClip(Uint8List(0), 0);
  }

  @override
  Future<void> cancel() async {
    cancelled++;
    if (startGate.isCompleted && started > 0) await endGate.future;
  }
}

Txn _row(String id) => Txn(
  id: id,
  walletId: 'w',
  type: 'expense',
  money: const Money(1000, Currency.khr),
  categoryKey: 'food',
  localDate: '2026-12-18',
);

const _input = TxnInput(
  walletId: 'w',
  type: 'expense',
  money: Money(1, Currency.khr),
  categoryKey: 'food',
  localDate: '2026-12-18',
);

class _LateChat extends GatedRepo {
  final gate = Completer<void>();
  @override
  Future<AssistantResponse> chat(String message, {required String locale, bool voiceReply = false}) async {
    await gate.future;
    return super.chat(message, locale: locale, voiceReply: voiceReply);
  }
}

class _BrokenDb extends AppDatabase {
  _BrokenDb() : super(NativeDatabase.memory());
  @override
  Future<void> clearAll() async => throw StateError('disk error');
}
