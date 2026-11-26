import 'package:drift/drift.dart';

import '../../../../core/local/app_database.dart';
import '../domain/transfer.dart';
import '../domain/transfer_status.dart';

class LocalTransferDataSource {
  LocalTransferDataSource(this._db);

  final AppDatabase _db;

  Future<void> upsert(Transfer transfer) async {
    await _db
        .into(_db.transferIntents)
        .insertOnConflictUpdate(
          TransferIntentsCompanion.insert(
            id: transfer.id,
            idempotencyKey: transfer.idempotencyKey,
            remoteId: Value(transfer.remoteId),
            recipientPhone: transfer.recipientPhone,
            amount: transfer.amount,
            currency: Value(transfer.currency),
            description: Value(transfer.description),
            status: transfer.status.wireValue,
            createdAt: transfer.createdAt,
            updatedAt: transfer.updatedAt,
            completedAt: Value(transfer.completedAt),
            isLocalOnly: Value(transfer.remoteId == null),
          ),
        );
  }

  Future<Transfer?> byId(String id) async {
    final row = await (_db.select(
      _db.transferIntents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<Transfer?> byIdempotencyKey(String key) async {
    final row = await (_db.select(
      _db.transferIntents,
    )..where((t) => t.idempotencyKey.equals(key))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<Transfer?> byRemoteId(String remoteId) async {
    final row = await (_db.select(
      _db.transferIntents,
    )..where((t) => t.remoteId.equals(remoteId))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<List<Transfer>> listAll() async {
    final rows = await (_db.select(
      _db.transferIntents,
    )..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();
    return rows.map(_map).toList();
  }

  Future<List<Transfer>> pendingSync() async {
    final rows =
        await (_db.select(_db.transferIntents)..where(
              (t) => t.status.isIn([
                TransferStatus.queued.wireValue,
                TransferStatus.submitting.wireValue,
                TransferStatus.unknown.wireValue,
              ]),
            ))
            .get();
    return rows.map(_map).toList();
  }

  Future<void> updateStatus({
    required String id,
    required TransferStatus status,
    String? remoteId,
    DateTime? completedAt,
  }) async {
    await (_db.update(
      _db.transferIntents,
    )..where((t) => t.id.equals(id))).write(
      TransferIntentsCompanion(
        status: Value(status.wireValue),
        remoteId: remoteId == null ? const Value.absent() : Value(remoteId),
        updatedAt: Value(DateTime.now()),
        completedAt: completedAt == null
            ? const Value.absent()
            : Value(completedAt),
        isLocalOnly: remoteId == null
            ? const Value.absent()
            : const Value(false),
      ),
    );
  }

  Future<DateTime?> lastSyncedAt() => _db.readLastSyncedAt();

  Future<void> markSynced(DateTime at) => _db.writeLastSyncedAt(at);

  Transfer _map(TransferIntent row) {
    return Transfer(
      id: row.id,
      idempotencyKey: row.idempotencyKey,
      remoteId: row.remoteId,
      recipientPhone: row.recipientPhone,
      amount: row.amount,
      currency: row.currency,
      description: row.description,
      status: TransferStatus.fromWire(row.status),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      completedAt: row.completedAt,
    );
  }
}
