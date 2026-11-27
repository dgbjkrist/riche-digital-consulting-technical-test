import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_error.dart';
import '../domain/transfer.dart';
import '../domain/transfer_repository.dart';
import '../domain/transfer_status.dart';
import 'local_transfer_data_source.dart';
import 'remote_transfer_data_source.dart';

class TransferRepositoryImpl implements TransferRepository {
  TransferRepositoryImpl({
    required LocalTransferDataSource local,
    required RemoteTransferDataSource remote,
    Uuid uuid = const Uuid(),
  }) : _local = local,
       _remote = remote,
       _uuid = uuid;

  final LocalTransferDataSource _local;
  final RemoteTransferDataSource _remote;
  final Uuid _uuid;

  @override
  Future<TransferSubmitResult> queueAndSubmit({
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  }) async {
    final now = DateTime.now();
    final localId = _uuid.v4();
    final idempotencyKey = _uuid.v4();

    final queued = Transfer(
      id: localId,
      idempotencyKey: idempotencyKey,
      recipientPhone: recipientPhone,
      amount: amount,
      currency: currency,
      description: description,
      status: TransferStatus.queued,
      createdAt: now,
      updatedAt: now,
    );
    await _local.upsert(queued);

    return _attemptSubmit(queued);
  }

  Future<TransferSubmitResult> _attemptSubmit(Transfer intent) async {
    await _local.updateStatus(id: intent.id, status: TransferStatus.submitting);

    try {
      final result = await _remote.create(
        idempotencyKey: intent.idempotencyKey,
        recipientPhone: intent.recipientPhone,
        amount: intent.amount,
        currency: intent.currency,
        description: intent.description,
      );
      if (result.error != null) {
        await _local.updateStatus(id: intent.id, status: TransferStatus.failed);
        return TransferSubmitResult.err(result.error!.message);
      }
      final dto = result.dto!;
      final accepted = dto
          .toDomain(localId: intent.id)
          .copyWith(
            idempotencyKey: intent.idempotencyKey,
            createdAt: intent.createdAt,
          );
      await _local.upsert(accepted);
      return TransferSubmitResult.ok(accepted);
    } on DioException catch (error) {
      final isTimeout =
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.connectionError;
      if (isTimeout) {
        await _local.updateStatus(
          id: intent.id,
          status: TransferStatus.unknown,
        );
        return TransferSubmitResult.ok(
          intent.copyWith(
            status: TransferStatus.unknown,
            updatedAt: DateTime.now(),
          ),
        );
      }
      await _local.updateStatus(id: intent.id, status: TransferStatus.failed);
      return TransferSubmitResult.err(ApiException.fromDio(error).message);
    }
  }

  @override
  Future<List<Transfer>> listLocalFirst() => _local.listAll();

  @override
  Future<List<Transfer>> refreshFromRemote() async {
    final remote = await _remote.list();
    for (final dto in remote) {
      final existing = dto.idempotencyKey.isEmpty
          ? await _local.byRemoteId(dto.id)
          : await _local.byIdempotencyKey(dto.idempotencyKey);
      final mapped = dto.toDomain(localId: existing?.id ?? dto.id);
      await _local.upsert(
        mapped.copyWith(
          idempotencyKey:
              existing?.idempotencyKey ??
              (dto.idempotencyKey.isEmpty ? mapped.id : dto.idempotencyKey),
        ),
      );
    }
    await _local.markSynced(DateTime.now());
    return _local.listAll();
  }

  @override
  Future<Transfer?> getById(String id) async {
    final local = await _local.byId(id) ?? await _local.byRemoteId(id);
    if (local?.remoteId == null) return local;
    try {
      final dto = await _remote.getOne(local!.remoteId!);
      final updated = dto
          .toDomain(localId: local.id)
          .copyWith(idempotencyKey: local.idempotencyKey);
      await _local.upsert(updated);
      return updated;
    } catch (_) {
      return local;
    }
  }

  @override
  Future<void> syncPending() async {
    final pending = await _local.pendingSync();
    for (final intent in pending) {
      if (intent.remoteId != null) {
        try {
          final status = await _remote.getStatus(intent.remoteId!);
          await _local.updateStatus(
            id: intent.id,
            status: TransferStatus.fromWire(status.status),
            remoteId: intent.remoteId,
          );
        } catch (_) {
          // Keep UNKNOWN; never invent a new key.
        }
        continue;
      }

      // Reuse original idempotency key — never generate a new one.
      await _attemptSubmit(intent);
    }

    try {
      final since = await _local.lastSyncedAt();
      if (since != null) {
        final changes = await _remote.changesSince(since);
        for (final dto in changes) {
          final existing = dto.idempotencyKey.isEmpty
              ? await _local.byRemoteId(dto.id)
              : await _local.byIdempotencyKey(dto.idempotencyKey);
          await _local.upsert(
            dto
                .toDomain(localId: existing?.id ?? dto.id)
                .copyWith(
                  idempotencyKey:
                      existing?.idempotencyKey ??
                      (dto.idempotencyKey.isEmpty
                          ? dto.id
                          : dto.idempotencyKey),
                ),
          );
        }
      } else {
        await refreshFromRemote();
      }
      await _local.markSynced(DateTime.now());
    } catch (_) {
      // Offline or server error: local data remains source for UI.
    }
  }

  @override
  Future<DateTime?> lastSyncedAt() => _local.lastSyncedAt();
}
