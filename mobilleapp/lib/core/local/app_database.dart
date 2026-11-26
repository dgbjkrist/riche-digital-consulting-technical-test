import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Local transfer intents + cached history. Client-only statuses live here.
class TransferIntents extends Table {
  TextColumn get id => text()();
  TextColumn get idempotencyKey => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get recipientPhone => text()();
  IntColumn get amount => integer()();
  TextColumn get currency => text().withDefault(const Constant('XOF'))();
  TextColumn get description => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get isLocalOnly => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {idempotencyKey},
  ];
}

class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [TransferIntents, SyncMeta])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static const lastSyncedAtKey = 'last_synced_at';

  Future<DateTime?> readLastSyncedAt() async {
    final row = await (select(
      syncMeta,
    )..where((t) => t.key.equals(lastSyncedAtKey))).getSingleOrNull();
    if (row == null) return null;
    return DateTime.tryParse(row.value);
  }

  Future<void> writeLastSyncedAt(DateTime at) async {
    await into(syncMeta).insertOnConflictUpdate(
      SyncMetaCompanion.insert(
        key: lastSyncedAtKey,
        value: at.toIso8601String(),
      ),
    );
  }

  Future<void> clearAccountData({required bool keepUnresolvedIntents}) async {
    if (keepUnresolvedIntents) {
      await (delete(transferIntents)..where(
            (t) => t.status.isNotIn(['queued', 'submitting', 'unknown']),
          ))
          .go();
    } else {
      await delete(transferIntents).go();
    }
    await delete(syncMeta).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'wallet_app.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
