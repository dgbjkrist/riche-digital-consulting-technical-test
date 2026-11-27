import '../../shared/domain/transfer_repository.dart';

class SubmitTransferUseCase {
  SubmitTransferUseCase(this._repository);

  final TransferRepository _repository;

  Future<TransferSubmitResult> call({
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  }) {
    if (!recipientPhone.startsWith('+') || recipientPhone.length < 10) {
      return Future.value(
        const TransferSubmitResult.err(
          'Numéro bénéficiaire invalide (E.164 requis)',
        ),
      );
    }
    if (amount <= 0) {
      return Future.value(
        const TransferSubmitResult.err('Le montant doit être positif'),
      );
    }
    return _repository.queueAndSubmit(
      recipientPhone: recipientPhone,
      amount: amount,
      currency: currency,
      description: description,
    );
  }
}
