import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:luymate/app/app.dart';
import 'package:luymate/core/db/app_database.dart';
import 'package:luymate/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A fresh in-memory database per test (no files).
AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Pumps [child] inside MaterialApp with the app's localizations and the given provider overrides.
Future<void> pumpWith(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Locale locale = const Locale('km'),
  AppDatabase? db,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [appDatabaseProvider.overrideWithValue(db ?? memoryDb()), ...overrides],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
