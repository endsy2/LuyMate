import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_client.dart';
import 'package:luymate/features/assistant/presentation/assistant_screen.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/home/presentation/home_screen.dart';
import 'package:luymate/features/more/presentation/more_screen.dart';
import 'package:luymate/features/transactions/presentation/history_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_server.dart';
import '../support/harness.dart';

Future<void> pumpApp(WidgetTester tester, {double textScale = 1, Size size = const Size(400, 860)}) async {
  FlutterSecureStorage.setMockInitialValues({});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // Every API call fails: the shell must still navigate, and screens show their error states.
  final server = FakeServer((o) => (503, {}));
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        appDatabaseProvider.overrideWith((ref) => memoryDb()),
        dioProvider.overrideWithValue(Dio(BaseOptions(baseUrl: 'http://t'))..httpClientAdapter = server),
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
}

void main() {
  testWidgets('bottom bar switches between Home, History and More', (tester) async {
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-history')));
    await tester.pumpAndSettle();
    expect(find.byType(HistoryScreen), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-more')));
    await tester.pumpAndSettle();
    expect(find.byType(MoreScreen), findsOneWidget);
    for (final label in ['កាបូប', 'ថវិកា', 'គោលដៅសន្សំ', 'ការកំណត់']) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.tap(find.byKey(const ValueKey('nav-home')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('the centre mic opens the assistant, and back returns home', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('open-assistant')));
    await tester.pumpAndSettle();
    expect(find.byType(AssistantScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-home')), findsNothing, reason: 'the assistant covers the bar');

    await tester.tap(find.byTooltip('ថយក្រោយ'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('the bar fits a small phone at 2x text', (tester) async {
    await pumpApp(tester, textScale: 2, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('nav-insights')), findsOneWidget);
  });

  testWidgets('F4: Android back on a tab returns to Home instead of closing the app', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('nav-insights')));
    await tester.pumpAndSettle();
    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('F6: bottom-bar labels keep the Khmer line height of at least 1.5', (tester) async {
    await pumpApp(tester);
    final label = tester.widget<Text>(find.text('ទំព័រដើម'));
    expect(label.style!.height, greaterThanOrEqualTo(1.5));
  });
}
