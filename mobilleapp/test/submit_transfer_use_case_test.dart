import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_repository.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_status.dart';
import 'package:mobilleapp/features/transfers/submit_transfer/domain/submit_transfer_use_case.dart';

class _FakeRepo implements TransferRepository {
  Transfer? last;

  @override
  Future<TransferSubmitResult> queueAndSubmit({
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  }) async {
    last = Transfer(
      id: 'local-1',
      idempotencyKey: 'key-1',
      recipientPhone: recipientPhone,
      amount: amount,
      currency: currency,
      description: description,
      status: TransferStatus.pending,
      createdAt: DateTime(2026, 11, 24),
      updatedAt: DateTime(2026, 11, 24),
      remoteId: 'remote-1',
    );
    return TransferSubmitResult.ok(last!);
  }

  @override
  Future<Transfer?> getById(String id) async => last;

  @override
  Future<DateTime?> lastSyncedAt() async => null;

  @override
  Future<List<Transfer>> listLocalFirst() async =>
      last == null ? const [] : [last!];

  @override
  Future<List<Transfer>> refreshFromRemote() async => listLocalFirst();

  @override
  Future<void> syncPending() async {}
}

void main() {
  test('rejects invalid phone', () async {
    final useCase = SubmitTransferUseCase(_FakeRepo());
    final result = await useCase.call(
      recipientPhone: '0700000000',
      amount: 1000,
      currency: 'XOF',
    );
    expect(result.isOk, isFalse);
    expect(result.errorMessage, contains('invalide'));
  });

  test('rejects non-positive amount', () async {
    final useCase = SubmitTransferUseCase(_FakeRepo());
    final result = await useCase.call(
      recipientPhone: '+2250700000000',
      amount: 0,
      currency: 'XOF',
    );
    expect(result.isOk, isFalse);
    expect(result.errorMessage, contains('positif'));
  });

  test('submits valid transfer via repository', () async {
    final repo = _FakeRepo();
    final useCase = SubmitTransferUseCase(repo);
    final result = await useCase.call(
      recipientPhone: '+2250700000000',
      amount: 10000,
      currency: 'XOF',
      description: 'Test',
    );
    expect(result.isOk, isTrue);
    expect(result.transfer!.amount, 10000);
    expect(result.transfer!.status, TransferStatus.pending);
    expect(repo.last?.idempotencyKey, 'key-1');
  });
}
