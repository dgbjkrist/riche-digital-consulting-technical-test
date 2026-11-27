import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/api_error.dart';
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
    final cached = await ref.read(getWalletBalanceUseCaseProvider).readCache();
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
    state = state.copyWith(loading: state.balance == null, clearError: true);
    try {
      final remote = await ref.read(getWalletBalanceUseCaseProvider).refresh();
      state = state.copyWith(
        loading: false,
        balance: remote.balance,
        currency: remote.currency,
        fromCache: false,
        cachedAt: remote.at,
      );
    } catch (e) {
      if (state.balance != null) {
        state = state.copyWith(loading: false, fromCache: true, error: null);
      } else {
        state = state.copyWith(loading: false, error: friendlyApiError(e));
      }
    }
  }

  Future<void> applyLocalDebit(int amount) async {
    final current = state.balance;
    if (current == null) {
      await refresh();
      return;
    }
    final next = await ref
        .read(getWalletBalanceUseCaseProvider)
        .applyLocalDebit(
          currentBalance: current,
          currency: state.currency,
          amount: amount,
        );
    state = state.copyWith(
      balance: next.balance,
      fromCache: true,
      cachedAt: next.at,
    );
    await refresh();
  }
}

final walletBalanceProvider =
    NotifierProvider<WalletBalanceViewModel, WalletBalanceState>(
      WalletBalanceViewModel.new,
    );
