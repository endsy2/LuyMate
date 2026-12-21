import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:luymate/features/assistant/application/audio_playback.dart';
import 'package:luymate/core/ui/receipt_card.dart';
import 'package:luymate/features/assistant/application/receipt_picker.dart';
import 'package:luymate/features/assistant/application/voice_recorder.dart';
import 'package:luymate/features/assistant/data/assistant_repository.dart';
import 'package:luymate/features/assistant/data/models/assistant_models.dart';
import 'package:luymate/features/assistant/presentation/assistant_screen.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:luymate/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_server.dart';
import '../../support/harness.dart';

const km001 = DraftTransaction(
  type: TransactionType.expense,
  amountMinor: 12000,
  currency: 'KHR',
  categoryKey: 'food',
  walletId: 'wal_khr',
  localDate: '2026-12-18',
  amountSource: 'text',
);
const coffeeUsd = DraftTransaction(
  type: TransactionType.expense,
  amountMinor: 200,
  currency: 'USD',
  categoryKey: 'drinks',
  walletId: 'wal_usd',
  localDate: '2026-12-18',
  amountSource: 'text',
);
const wav = AudioPayload(mimeType: 'audio/wav', base64: 'UklGRg==', durationMs: 100);

AssistantResponse preview(List<DraftTransaction> items, {AudioPayload? audio, String? transcript}) => AssistantResponse(
  requestId: 'r',
  intent: 'CREATE_EXPENSE',
  status: AssistantStatus.preview,
  message: const AssistantMessage(text: 'សូមពិនិត្យ', locale: 'km'),
  transcript: transcript,
  draft: Draft(id: 'drf_1', expiresAt: 0, transactions: items),
  audio: audio,
);

class FakeRepo extends AssistantRepository {
  FakeRepo() : super(Dio());
  AssistantResponse Function(String text) onChat = (_) => preview([km001]);
  Future<ConfirmResult> Function()? onConfirm;
  final chats = <({String text, bool voiceReply})>[];
  final confirms = <({String id, bool voiceReply})>[];
  final voices = <({int bytes, int durationMs})>[];
  List<DraftTransaction>? edited;

  @override
  Future<AssistantResponse> chat(String message, {required String locale, bool voiceReply = false}) async {
    chats.add((text: message, voiceReply: voiceReply));
    return onChat(message);
  }

  @override
  Future<AssistantResponse> voice(
    Uint8List audio, {
    required String filename,
    required int durationMs,
    required String locale,
    bool voiceReply = false,
  }) async {
    voices.add((bytes: audio.length, durationMs: durationMs));
    return preview([km001], transcript: 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ');
  }

  int receipts = 0;
  bool? lastStore;

  @override
  Future<AssistantResponse> receipt(
    Uint8List image, {
    required String filename,
    required String locale,
    bool store = false,
  }) async {
    receipts++;
    lastStore = store;
    return preview([km001]);
  }

  @override
  Future<ConfirmResult> confirm(String draftId, {required String locale, bool voiceReply = false}) async {
    confirms.add((id: draftId, voiceReply: voiceReply));
    if (onConfirm != null) return onConfirm!();
    return const ConfirmResult(
      draftId: 'drf_1',
      replayed: false,
      transactionIds: ['drf_1_0'],
      message: AssistantMessage(text: 'បានរក្សាទុក ១ ប្រតិបត្តិការ។', locale: 'km'),
    );
  }

  @override
  Future<Draft> updateDraft(String draftId, List<DraftTransaction> items, {required String locale}) async {
    edited = items;
    return Draft(id: draftId, expiresAt: 0, transactions: items);
  }
}

class FakeImagePicker extends Fake implements ImagePicker {
  FakeImagePicker(this.result);
  final Object result; // Uint8List, PlatformException or null
  final calls = <({double? maxWidth, int? quality, ImageSource source})>[];

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    calls.add((maxWidth: maxWidth, quality: imageQuality, source: source));
    final r = result;
    if (r is PlatformException) throw r;
    return r is Uint8List ? XFile.fromData(r, mimeType: 'image/jpeg') : null;
  }
}

class FakePlayback extends AudioPlayback {
  final played = <AudioPayload>[];
  @override
  Future<void> play(AudioPayload audio) async => played.add(audio);
}

class FakeRecorder extends VoiceRecorder {
  bool permission = true;
  int started = 0;
  int stopped = 0;
  int cancelled = 0;
  @override
  Future<bool> hasPermission() async => permission;
  @override
  Future<void> start() async => started++;
  @override
  Future<VoiceClip> stop() async {
    stopped++;
    return VoiceClip(Uint8List(44 + 32000), 1000);
  }

  @override
  Future<void> cancel() async => cancelled++;
}

late FakeRepo repo;
late FakePlayback playback;
late FakeRecorder recorder;
late FakeImagePicker imagePicker;
var dailyLoads = 0;

Future<void> pumpScreen(
  WidgetTester tester, {
  Locale locale = const Locale('km'),
  List<Wallet> wallets = const [],
}) async {
  dailyLoads = 0;
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWith((ref) => memoryDb()),
      assistantRepositoryProvider.overrideWithValue(repo),
      audioPlaybackProvider.overrideWithValue(playback),
      voiceRecorderProvider.overrideWithValue(recorder),
      receiptPickerProvider.overrideWithValue(ReceiptPicker(imagePicker)),
      walletsProvider.overrideWith((ref) async => wallets),
      dailySummaryProvider.overrideWith((ref) async {
        dailyLoads++;
        return DailySummary(date: 'd', expense: const {}, income: const {}, count: 0);
      }),
    ],
  );
  addTearDown(container.dispose);
  container.listen(dailySummaryProvider, (_, _) {}); // home is "open" behind the assistant
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AssistantScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Starting a recording awaits permission, haptics and the recorder: give it a few frames.
Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

Future<void> say(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const ValueKey('assistant-input')), text);
  await tester.tap(find.byKey(const ValueKey('assistant-send')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    repo = FakeRepo();
    playback = FakePlayback();
    recorder = FakeRecorder();
    imagePicker = FakeImagePicker(Uint8List(1000));
  });

  group('LM-050 assistant screen', () {
    testWidgets('km-001 preview shows ចំណាយ ១២,០០០ ៛ (អាហារ); each currency on its own line', (tester) async {
      repo.onChat = (_) => preview([km001, coffeeUsd]);
      await pumpScreen(tester);
      await say(tester, 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ');
      expect(find.text('ចំណាយ ១២,០០០ ៛ (អាហារ)'), findsOneWidget);
      expect(find.text(r'ចំណាយ $២.០០ (ភេសជ្ជៈ)'), findsOneWidget);
      expect(find.text('ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ'), findsOneWidget);
    });

    testWidgets('confirm is sent once on double tap; replayed=true is success; home refreshes', (tester) async {
      final gate = Completer<ConfirmResult>();
      repo.onConfirm = () => gate.future;
      await pumpScreen(tester);
      await say(tester, 'x');
      final loadsBefore = dailyLoads;
      await tester.tap(find.byKey(const ValueKey('confirm-1')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('confirm-1')), warnIfMissed: false);
      await tester.pump();
      gate.complete(
        const ConfirmResult(
          draftId: 'drf_1',
          replayed: true,
          transactionIds: ['drf_1_0'],
          message: AssistantMessage(text: 'បានរក្សាទុក ១ ប្រតិបត្តិការ។', locale: 'km'),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.confirms, hasLength(1));
      expect(find.byKey(const ValueKey('saved-1')), findsOneWidget);
      expect(find.text('បានរក្សាទុក ១ ប្រតិបត្តិការ។'), findsOneWidget);
      expect(dailyLoads, greaterThan(loadsBefore));
    });

    testWidgets('expired draft (410) shows a retry message', (tester) async {
      repo.onConfirm = () async => throw const ServerException('DRAFT_EXPIRED', 410);
      await pumpScreen(tester);
      await say(tester, 'x');
      await tester.tap(find.byKey(const ValueKey('confirm-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('expired-1')), findsOneWidget);
      expect(find.text('ការមើលជាមុននេះផុតកំណត់ហើយ។ សូមសួរម្តងទៀត។'), findsOneWidget);
    });

    testWidgets('AI unavailable or out of quota offers manual entry', (tester) async {
      repo.onChat = (_) => throw const AiQuotaException('AI_QUOTA_EXHAUSTED');
      await pumpScreen(tester);
      await say(tester, 'x');
      expect(find.text('បញ្ចូលដោយដៃ'), findsOneWidget);
      expect(find.textContaining('ថ្ងៃស្អែក'), findsOneWidget);
    });

    testWidgets('clarification and answers render their text', (tester) async {
      repo.onChat = (_) => const AssistantResponse(
        requestId: 'r',
        intent: 'CREATE_EXPENSE',
        status: AssistantStatus.clarification,
        message: AssistantMessage(text: 'តើជាប្រាក់រៀល ឬដុល្លារ?', locale: 'km'),
        clarification: Clarification(reasons: ['MISSING_CURRENCY']),
      );
      await pumpScreen(tester);
      await say(tester, 'ថ្ងៃនេះចាយ ៥០០០ ទិញនំ');
      expect(find.text('តើជាប្រាក់រៀល ឬដុល្លារ?'), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm-1')), findsNothing);
    });
  });

  group('redesign polish: draft receipt', () {
    testWidgets('each item shows when and which wallet; discard saves nothing', (tester) async {
      await pumpScreen(
        tester,
        wallets: const [
          Wallet(id: 'wal_khr', name: 'សាច់ប្រាក់ រៀល', balance: Money(0, Currency.khr), archived: false),
        ],
      );
      await say(tester, 'x');
      final detail = tester.widget<Text>(find.byKey(const ValueKey('preview-1-0-detail'))).data!;
      expect(detail, endsWith(' · សាច់ប្រាក់ រៀល'));
      await tester.tap(find.byKey(const ValueKey('discard-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('discarded-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('confirm-1')), findsNothing);
      expect(repo.confirms, isEmpty);
    });
  });

  group('LM-051 edit before confirming', () {
    testWidgets('editing the amount sends integer minor units and updates the preview', (tester) async {
      await pumpScreen(tester);
      await say(tester, 'x');
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('edit-amount')), '១៥,០០០');
      await tester.tap(find.byKey(const ValueKey('edit-save')));
      await tester.pumpAndSettle();
      expect(repo.edited!.single.amountMinor, 15000);
      expect(repo.edited!.single.currency, 'KHR');
      expect(find.text('ចំណាយ ១៥,០០០ ៛ (អាហារ)'), findsOneWidget);
    });

    testWidgets('an invalid amount is rejected in the sheet', (tester) async {
      await pumpScreen(tester);
      await say(tester, 'x');
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('edit-amount')), '0');
      await tester.tap(find.byKey(const ValueKey('edit-save')));
      await tester.pumpAndSettle();
      expect(find.text('សូមបញ្ចូលចំនួនធំជាងសូន្យ'), findsOneWidget);
      expect(repo.edited, isNull);
    });
  });

  group('LM-060/061 voice input', () {
    testWidgets('record → stop sends the clip and shows transcript + preview', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('voice-start')));
      await frames(tester);
      expect(find.text('កំពុងថត… ០ វិនាទី'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('voice-stop')));
      await tester.pumpAndSettle();
      expect(repo.voices.single, (bytes: 44 + 32000, durationMs: 1000));
      expect(find.text('ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ'), findsOneWidget);
      expect(find.text('ចំណាយ ១២,០០០ ៛ (អាហារ)'), findsOneWidget);
    });

    testWidgets('recording stops and sends by itself at 60 s', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('voice-start')));
      await frames(tester);
      await tester.pump(const Duration(seconds: 59));
      expect(recorder.stopped, 0);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(recorder.stopped, 1);
      expect(repo.voices, hasLength(1));
    });

    testWidgets('cancel discards the recording', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('voice-start')));
      await frames(tester);
      expect(recorder.started, 1, reason: 'started');
      expect(find.byKey(const ValueKey('voice-recording')), findsOneWidget);
      await tester.tap(find.byTooltip('បោះបង់'));
      await tester.pumpAndSettle();
      expect(recorder.cancelled, 1);
      expect(repo.voices, isEmpty);
      expect(find.byKey(const ValueKey('voice-start')), findsOneWidget);
    });

    testWidgets('permission denied explains in Khmer and offers manual entry', (tester) async {
      recorder.permission = false;
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('voice-start')));
      await tester.pumpAndSettle();
      expect(find.text('ត្រូវការមីក្រូហ្វូន'), findsOneWidget);
      expect(find.text('បញ្ចូលដោយដៃ'), findsOneWidget);
      expect(recorder.started, 0);
    });

    test('413/415/503 map to specific Khmer messages', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('km'));
      expect(apiErrorText(l10n, const ServerException('AUDIO_TOO_LARGE', 413)), l10n.errorAudioTooLarge);
      expect(apiErrorText(l10n, const ServerException('UNSUPPORTED_AUDIO', 415)), l10n.errorAudioUnsupported);
      expect(apiErrorText(l10n, const AiUnavailableException('AI_UNAVAILABLE')), l10n.errorAiUnavailable);
      expect({l10n.errorAudioTooLarge, l10n.errorAudioUnsupported, l10n.errorAiUnavailable}, hasLength(3));
    });

    test('upload sends audio, durationMs, locale and voiceReply fields', () async {
      final server = FakeServer(
        (o) => (
          200,
          {
            ...preview([km001]).toJson(),
          },
        ),
      );
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
      await AssistantRepository(
        dio,
      ).voice(Uint8List(100), filename: 'voice.wav', durationMs: 1234, locale: 'km', voiceReply: true);
      final form = server.requests.single.data as FormData;
      expect(server.requests.single.path, '/api/v1/assistant/voice');
      expect(Map.fromEntries(form.fields), {'durationMs': '1234', 'locale': 'km', 'voiceReply': 'true'});
      expect(form.files.single.key, 'audio');
      expect(form.files.single.value.length, 100);
    });
  });

  group('LM-071 spoken replies', () {
    testWidgets('a reply with audio plays once through the player', (tester) async {
      repo.onChat = (_) => preview([km001]).copyWith(draft: null, status: AssistantStatus.answer, audio: wav);
      await pumpScreen(tester);
      await say(tester, 'x');
      expect(playback.played, [wav]);
      await tester.pumpAndSettle();
      expect(playback.played, hasLength(1));
      expect(repo.chats.single.voiceReply, isTrue);
    });

    testWidgets('mute stops playback and sends voiceReply=false', (tester) async {
      repo.onChat = (_) => preview([km001]).copyWith(draft: null, status: AssistantStatus.answer, audio: wav);
      await pumpScreen(tester);
      await tester.tap(find.byIcon(Icons.volume_up_outlined));
      await tester.pumpAndSettle();
      await say(tester, 'x');
      expect(repo.chats.single.voiceReply, isFalse);
      expect(playback.played, isEmpty);
    });

    testWidgets('audioError shows the text and a note, no dialog', (tester) async {
      repo.onChat = (_) => const AssistantResponse(
        requestId: 'r',
        intent: 'GET_EXPENSE_SUMMARY',
        status: AssistantStatus.answer,
        message: AssistantMessage(text: 'ខែនេះ អ្នកចាយ ៨,០០០ ៛។', locale: 'km'),
        audioError: 'TTS_UNAVAILABLE',
      );
      await pumpScreen(tester);
      await say(tester, 'x');
      expect(find.text('ខែនេះ អ្នកចាយ ៨,០០០ ៛។'), findsOneWidget);
      expect(find.text('មិនអាចចាក់សំឡេងបាន បង្ហាញជាអក្សរ។'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('LM-033/054 transfer, update and delete drafts', () {
    AssistantResponse withDraft(Draft d) => AssistantResponse(
      requestId: 'r',
      intent: 'X',
      status: AssistantStatus.preview,
      message: const AssistantMessage(text: '', locale: 'km'),
      draft: d,
    );
    const target = DraftTarget(
      id: 'tx_1',
      type: TransactionType.expense,
      amountMinor: 12000,
      currency: 'KHR',
      categoryKey: 'food',
      walletId: 'wal_khr',
      localDate: '2026-12-18',
    );

    testWidgets('transfer preview names both wallets and one currency; no edit button', (tester) async {
      repo.onChat = (_) => withDraft(
        const Draft(
          id: 'drf_t',
          expiresAt: 0,
          kind: DraftKind.transfer,
          transfer: DraftTransfer(
            fromWalletId: 'a',
            toWalletId: 'b',
            fromWalletName: 'ABA',
            toWalletName: 'សាច់ប្រាក់ ដុល្លារ',
            amountMinor: 5000,
            currency: 'USD',
            localDate: '2026-12-18',
          ),
        ),
      );
      await pumpScreen(tester);
      await say(tester, 'ផ្ទេរ \$50 ពី ABA ទៅកាបូបសាច់ប្រាក់');
      expect(find.text(r'ផ្ទេរ $៥០.០០ ពី ABA ទៅ សាច់ប្រាក់ ដុល្លារ'), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.byKey(const ValueKey('confirm-1')), findsOneWidget);
    });

    testWidgets('delete and update previews describe the target', (tester) async {
      repo.onChat = (text) => withDraft(
        text == 'delete'
            ? const Draft(id: 'drf_d', expiresAt: 0, kind: DraftKind.delete, target: target)
            : Draft(
                id: 'drf_u',
                expiresAt: 0,
                kind: DraftKind.update,
                target: target,
                transactions: [km001.copyWith(amountMinor: 15000)],
              ),
      );
      await pumpScreen(tester);
      await say(tester, 'delete');
      expect(find.text('លុប៖ ចំណាយ ១២,០០០ ៛ (អាហារ)'), findsOneWidget);
      await say(tester, 'update');
      expect(find.text('កែ៖ ចំណាយ ១២,០០០ ៛ (អាហារ) → ចំណាយ ១៥,០០០ ៛ (អាហារ)'), findsOneWidget);
    });

    testWidgets('an edit conflict (409) keeps the draft pending and explains', (tester) async {
      repo.onChat = (_) => withDraft(const Draft(id: 'drf_d', expiresAt: 0, kind: DraftKind.delete, target: target));
      repo.onConfirm = () async => throw const ServerException('EDIT_CONFLICT', 409);
      await pumpScreen(tester);
      await say(tester, 'x');
      await tester.tap(find.byKey(const ValueKey('confirm-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('confirm-1')), findsOneWidget);
      expect(find.text('មានបញ្ហាអ្វីមួយ។ សូមព្យាយាមម្តងទៀត។'), findsOneWidget);
    });

    test('server JSON for each kind parses', () {
      final d = Draft.fromJson({
        'id': 'x',
        'expiresAt': 1,
        'kind': 'delete',
        'transactions': <Object>[],
        'transfer': null,
        'target': {
          'id': 'tx',
          'type': 'income',
          'amountMinor': 1,
          'currency': 'USD',
          'categoryKey': 'salary',
          'walletId': 'w',
          'localDate': '2026-12-18',
          'note': null,
        },
      });
      expect((d.kind, d.target!.id, d.target!.asItem.money), (DraftKind.delete, 'tx', const Money(1, Currency.usd)));
      expect(Draft.fromJson({'id': 'y', 'expiresAt': 1, 'transactions': <Object>[]}).kind, DraftKind.transactions);
    });
  });

  group('LM-110 receipt capture', () {
    testWidgets('a photographed receipt is uploaded and shows the preview', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('receipt-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ថតរូប'));
      await tester.pumpAndSettle();
      expect(find.text('រក្សារូបនេះទុកទេ?'), findsOneWidget);
      await tester.tap(find.text('កុំរក្សាទុក'));
      await tester.pumpAndSettle();
      expect(repo.receipts, 1);
      expect(repo.lastStore, isFalse);
      expect(imagePicker.calls.single, (maxWidth: 2048.0, quality: 80, source: ImageSource.camera));
      expect(find.text('ចំណាយ ១២,០០០ ៛ (អាហារ)'), findsOneWidget);
    });

    testWidgets('keeping the photo needs an explicit tap; dismissing uploads nothing', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('receipt-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ថតរូប'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('រក្សាទុក ៣០ ថ្ងៃ'));
      await tester.pumpAndSettle();
      expect(repo.lastStore, isTrue);

      await tester.tap(find.byKey(const ValueKey('receipt-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ថតរូប'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5)); // dismiss the consent dialog
      await tester.pumpAndSettle();
      expect(repo.receipts, 1);
    });

    testWidgets('camera permission denial is explained in Khmer with manual entry', (tester) async {
      imagePicker = FakeImagePicker(PlatformException(code: 'camera_access_denied'));
      await pumpScreen(tester);
      await tester.tap(find.byKey(const ValueKey('receipt-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ថតរូប'));
      await tester.pumpAndSettle();
      expect(find.text('ត្រូវការកាមេរ៉ា'), findsOneWidget);
      expect(find.text('បញ្ចូលដោយដៃ'), findsOneWidget);
      expect(repo.receipts, 0);
    });

    test('images are re-encoded as JPEG (≤ 2048 px, q80) and anything still over 5 MB is not uploaded', () async {
      final big = await ReceiptPicker(FakeImagePicker(Uint8List(maxReceiptBytes + 1))).pick(camera: false);
      expect(big, isA<ReceiptTooLarge>());
      final ok = await ReceiptPicker(FakeImagePicker(Uint8List(maxReceiptBytes))).pick(camera: false);
      expect(ok, isA<ReceiptImage>());
      expect(await ReceiptPicker(FakeImagePicker(Object())).pick(camera: true), isA<ReceiptCancelled>());
    });
  });

  test('Money.parseMinor reads Khmer digits and refuses bad input', () {
    expect(Money.parseMinor('១២,០០០', Currency.khr), 12000);
    expect(Money.parseMinor('2.5', Currency.usd), 250);
    expect(Money.parseMinor('2.505', Currency.usd), isNull);
    expect(Money.parseMinor('12.5', Currency.khr), isNull);
    expect(Money.parseMinor('0', Currency.khr), isNull);
    expect(Money.parseMinor('-5', Currency.khr), isNull);
  });

  group('redesign: receipt preview and stamp', () {
    testWidgets('the preview is a paper receipt and confirming stamps it', (tester) async {
      await pumpScreen(tester);
      await say(tester, 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ');
      expect(find.byType(ReceiptCard), findsOneWidget);
      expect(find.byType(StampMark), findsNothing);
      await tester.tap(find.byKey(const ValueKey('confirm-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('saved-1')), findsOneWidget);
      expect(find.byType(StampMark), findsOneWidget);
    });

    testWidgets('chat and receipt fit a small phone at 2x text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      repo.onChat = (_) => preview([km001, coffeeUsd]);
      await pumpScreen(tester);
      await say(tester, 'ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('F3: the chat follows the newest message', (tester) async {
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repo.onChat = (_) => preview([km001, coffeeUsd]);
    await pumpScreen(tester);
    await say(tester, 'ទីមួយ');
    await say(tester, 'ទីពីរ');
    await tester.tap(find.byKey(const ValueKey('confirm-3')));
    await tester.pumpAndSettle();
    expect(find.text('បានរក្សាទុក ១ ប្រតិបត្តិការ។').hitTestable(), findsOneWidget);
  });
}
