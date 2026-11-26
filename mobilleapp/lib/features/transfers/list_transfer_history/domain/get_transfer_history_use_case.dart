import '../../shared/domain/transfer.dart';
import '../../shared/domain/transfer_repository.dart';

class TransferHistorySnapshot {
  const TransferHistorySnapshot({
    required this.transfers,
    required this.online,
    this.lastSyncedAt,
  });

  final List<Transfer> transfers;
  final bool online;
  final DateTime? lastSyncedAt;
}

class GetTransferHistoryUseCase {
  GetTransferHistoryUseCase(this._repository);

  final TransferRepository _repository;

  /// Local-first: always return SQLite immediately, then optionally refresh.
  Future<TransferHistorySnapshot> call({required bool online}) async {
    final local = await _repository.listLocalFirst();
    final lastSynced = await _repository.lastSyncedAt();
    if (!online) {
      return TransferHistorySnapshot(
        transfers: local,
        online: false,
        lastSyncedAt: lastSynced,
      );
    }
    try {
      final refreshed = await _repository.refreshFromRemote();
      return TransferHistorySnapshot(
        transfers: refreshed,
        online: true,
        lastSyncedAt: await _repository.lastSyncedAt(),
      );
    } catch (_) {
      return TransferHistorySnapshot(
        transfers: local,
        online: false,
        lastSyncedAt: lastSynced,
      );
    }
  }
}
