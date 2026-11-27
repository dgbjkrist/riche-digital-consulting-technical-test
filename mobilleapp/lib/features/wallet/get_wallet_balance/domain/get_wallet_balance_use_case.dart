import 'wallet_balance_repository.dart';

class GetWalletBalanceUseCase {
  GetWalletBalanceUseCase(this._repository);

  final WalletBalanceRepository _repository;

  Future<WalletBalanceSnapshot?> readCache() => _repository.readCache();

  Future<WalletBalanceSnapshot> refresh() => _repository.fetchRemote();

  Future<WalletBalanceSnapshot> applyLocalDebit({
    required int currentBalance,
    required String currency,
    required int amount,
  }) async {
    final next = (currentBalance - amount).clamp(0, 1 << 30);
    await _repository.saveCache(balance: next, currency: currency);
    return WalletBalanceSnapshot(
      balance: next,
      currency: currency,
      at: DateTime.now(),
      fromCache: true,
    );
  }
}
