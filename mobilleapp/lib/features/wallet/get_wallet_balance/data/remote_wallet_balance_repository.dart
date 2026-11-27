import 'package:dio/dio.dart';

import '../../../session/shared/data/session_store.dart';
import '../domain/wallet_balance_repository.dart';

class RemoteWalletBalanceRepository implements WalletBalanceRepository {
  RemoteWalletBalanceRepository({
    required Dio dio,
    required SessionStore sessionStore,
  }) : _dio = dio,
       _store = sessionStore;

  final Dio _dio;
  final SessionStore _store;

  @override
  Future<WalletBalanceSnapshot?> readCache() async {
    final cached = await _store.readCachedBalance();
    if (cached == null) return null;
    return WalletBalanceSnapshot(
      balance: cached.balance,
      currency: cached.currency,
      at: cached.at,
      fromCache: true,
    );
  }

  @override
  Future<void> saveCache({required int balance, required String currency}) {
    return _store.saveCachedBalance(balance: balance, currency: currency);
  }

  @override
  Future<WalletBalanceSnapshot> fetchRemote() async {
    final response = await _dio.get<Map<String, dynamic>>('auth/me');
    final data = response.data ?? const {};
    final balance = (data['balance'] as num?)?.toInt() ?? 0;
    final currency = data['currency'] as String? ?? 'XOF';
    await saveCache(balance: balance, currency: currency);
    return WalletBalanceSnapshot(
      balance: balance,
      currency: currency,
      at: DateTime.now(),
      fromCache: false,
    );
  }
}
