import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class WalletBalanceState {
  const WalletBalanceState({
    this.balance,
    this.currency = 'XOF',
    this.loading = false,
    this.fromCache = false,
    this.cachedAt,
    this.error,
  });

  final int? balance;
  final String currency;
  final bool loading;
  final bool fromCache;
  final DateTime? cachedAt;
  final String? error;

  WalletBalanceState copyWith({
    int? balance,
    String? currency,
    bool? loading,
    bool? fromCache,
    DateTime? cachedAt,
    String? error,
    bool clearError = false,
  }) {
    return WalletBalanceState(
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      loading: loading ?? this.loading,
      fromCache: fromCache ?? this.fromCache,
      cachedAt: cachedAt ?? this.cachedAt,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class WalletBalanceViewModel extends Notifier<WalletBalanceState> {
  @override
  WalletBalanceState build() {
    ref.listen(currentSessionProvider, (prev, next) {
      if (next.isAuthenticated) {
        Future.microtask(refresh);
      } else {
        state = const WalletBalanceState();
      }
    });
    ref.listen(walletBalanceTickProvider, (prev, next) {
      if (ref.read(currentSessionProvider).isAuthenticated) {
        Future.microtask(refresh);
      }
    });
    if (ref.read(currentSessionProvider).isAuthenticated) {
      Future.microtask(() async {
        await _hydrateFromCache();
        await refresh();
      });
    }
    return const WalletBalanceState(loading: true);
  }

  Future<void> _hydrateFromCache() async {
    final cached = await ref.read(sessionStoreProvider).readCachedBalance();
    if (cached == null) return;
    state = state.copyWith(
      balance: cached.balance,
      currency: cached.currency,
      fromCache: true,
      cachedAt: cached.at,
      loading: false,
    );
  }

  Future<void> refresh() async {
    // Keep showing the last known balance while refreshing (no flicker to "—").
    state = state.copyWith(loading: state.balance == null, clearError: true);
    try {
      final dio = ref.read(dioClientProvider).dio;
      final response = await dio.get<Map<String, dynamic>>('auth/me');
      final data = response.data ?? const {};
      final balance = (data['balance'] as num?)?.toInt() ?? 0;
      final currency = data['currency'] as String? ?? 'XOF';
      await ref
          .read(sessionStoreProvider)
          .saveCachedBalance(balance: balance, currency: currency);
      state = state.copyWith(
        loading: false,
        balance: balance,
        currency: currency,
        fromCache: false,
        cachedAt: DateTime.now(),
      );
    } catch (e) {
      // Offline: keep cached balance if any.
      if (state.balance != null) {
        state = state.copyWith(
          loading: false,
          fromCache: true,
          error: null,
        );
      } else {
        state = state.copyWith(loading: false, error: e.toString());
      }
    }
  }

  /// Optimistic local debit right after a transfer is accepted by the server.
  Future<void> applyLocalDebit(int amount) async {
    final current = state.balance;
    if (current == null) {
      await refresh();
      return;
    }
    final next = (current - amount).clamp(0, 1 << 30);
    await ref
        .read(sessionStoreProvider)
        .saveCachedBalance(balance: next, currency: state.currency);
    state = state.copyWith(balance: next, fromCache: true);
    // Confirm with server shortly after.
    await refresh();
  }
}

final walletBalanceProvider =
    NotifierProvider<WalletBalanceViewModel, WalletBalanceState>(
      WalletBalanceViewModel.new,
    );
