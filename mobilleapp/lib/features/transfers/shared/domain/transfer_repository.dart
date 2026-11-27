import 'transfer.dart';

class TransferSubmitResult {
  const TransferSubmitResult.ok(this.transfer) : errorMessage = null;
  const TransferSubmitResult.err(this.errorMessage) : transfer = null;

  final Transfer? transfer;
  final String? errorMessage;

  bool get isOk => transfer != null;
}

abstract class TransferRepository {
  Future<TransferSubmitResult> queueAndSubmit({
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  });

  Future<List<Transfer>> listLocalFirst();

  Future<List<Transfer>> refreshFromRemote();

  Future<Transfer?> getById(String id);

  Future<void> syncPending();

  Future<DateTime?> lastSyncedAt();
}
