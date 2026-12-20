import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

/// Last known server data, for reading offline (LM-120). Amounts are integer minor units.
class CachedWallets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get currency => text()();
  IntColumn get balanceMinor => integer()();
  BoolColumn get archived => boolean()();
  IntColumn get position => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

class CachedTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get walletId => text()();
  TextColumn get type => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text()();
  TextColumn get categoryKey => text().nullable()();
  TextColumn get localDate => text()();
  TextColumn get note => text().nullable()();
  TextColumn get source => text()();
  IntColumn get position => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Small JSON documents such as the daily summary, keyed by name.
class CachedDocs extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()();
  @override
  Set<Column> get primaryKey => {key};
}

/// Manual entries made offline, sent later with their clientId so a retry never duplicates (LM-121).
class Outbox extends Table {
  TextColumn get clientId => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer()();

  /// Server error code when the server refused it (shown to the user); null while waiting.
  TextColumn get failedCode => text().nullable()();
  @override
  Set<Column> get primaryKey => {clientId};
}

@DriftDatabase(tables: [CachedWallets, CachedTransactions, CachedDocs, Outbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'luymate'));

  @override
  int get schemaVersion => 1;

  Future<void> putDoc(String key, Map<String, dynamic> value) =>
      into(cachedDocs).insertOnConflictUpdate(CachedDocsCompanion.insert(key: key, json: jsonEncode(value)));

  Future<Map<String, dynamic>?> doc(String key) async {
    final row = await (select(cachedDocs)..where((d) => d.key.equals(key))).getSingleOrNull();
    return row == null ? null : jsonDecode(row.json) as Map<String, dynamic>;
  }

  /// Wipes every cached row and pending entry (account deletion / sign-out).
  Future<void> clearAll() => transaction(() async {
    for (final t in allTables) {
      await delete(t).go();
    }
  });
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
