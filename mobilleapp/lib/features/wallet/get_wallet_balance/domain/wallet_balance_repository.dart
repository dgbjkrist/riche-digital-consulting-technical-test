class WalletBalanceSnapshot {
  const WalletBalanceSnapshot({
    required this.balance,
    required this.currency,
    this.at,
    this.fromCache = false,
  });

  final int balance;
  final String currency;
  final DateTime? at;
  final bool fromCache;
}

abstract class WalletBalanceRepository {
  Future<WalletBalanceSnapshot?> readCache();

  Future<void> saveCache({required int balance, required String currency});

  Future<WalletBalanceSnapshot> fetchRemote();
}
