import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/db/app_database.dart';
import 'support/harness.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/network/api_exception.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';

DailySummary summary(int khr, int usd) => DailySummary(
  date: '2026-12-18',
  expense: {Currency.khr: Money(khr, Currency.khr), Currency.usd: Money(usd, Currency.usd)},
  income: {Currency.khr: const Money(0, Currency.khr), Currency.usd: const Money(0, Currency.usd)},
  count: 2,
);

void main() {
  testWidgets('home shows today per currency with Khmer digits, and switches to English', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWith((ref) => memoryDb()),
          apiHealthProvider.overrideWith((ref) async => true),
          dailySummaryProvider.overrideWith((ref) async => summary(12000, 200)),
        ],
        child: const LuyMateApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ចំណាយថ្ងៃនេះ'), findsOneWidget);
    expect(find.text('១២,០០០ ៛'), findsOneWidget);
    expect(find.text(r'$២.០០'), findsOneWidget);
    expect(find.text('ដំណើរការ'), findsNothing, reason: 'the server line only shows when something is wrong');

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text("Today's spending"), findsOneWidget);
    expect(find.text('12,000 ៛'), findsOneWidget);
    expect(find.text(r'$2.00'), findsOneWidget);
  });

  testWidgets('a failed load shows a localized error and retry reloads', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null, // the app auto-retries; here we test the manual retry button
        overrides: [
          appDatabaseProvider.overrideWith((ref) => memoryDb()),
          apiHealthProvider.overrideWith((ref) async => false),
          dailySummaryProvider.overrideWith((ref) async {
            calls++;
            if (calls == 1) throw const NetworkException(timeout: false);
            return summary(5000, 0);
          }),
        ],
        child: const LuyMateApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('មិនអាចភ្ជាប់'), findsOneWidget);
    await tester.tap(find.text('ព្យាយាមម្តងទៀត'));
    await tester.pumpAndSettle();
    expect(find.text('៥,០០០ ៛'), findsOneWidget);
    expect(calls, 2);
  });
}
