import 'transfer.dart';

abstract class TransferRepository {
  Future<Transfer> queueAndSubmit({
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
