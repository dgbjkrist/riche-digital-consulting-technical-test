import '../../shared/domain/transfer.dart';
import '../../shared/domain/transfer_repository.dart';

class GetTransferDetailsUseCase {
  GetTransferDetailsUseCase(this._repository);

  final TransferRepository _repository;

  Future<Transfer?> call(String transferId) => _repository.getById(transferId);
}
