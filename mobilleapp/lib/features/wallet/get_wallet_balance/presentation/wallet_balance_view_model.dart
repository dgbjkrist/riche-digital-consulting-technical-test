import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class WalletBalanceState {
  const WalletBalanceState({
    this.balance,
    this.currency = 'XOF',
    this.loading = false,
    this.error,
  });

  final int? balance;
  final String currency;
  final bool loading;
  final String? error;

  WalletBalanceState copyWith({
    int? balance,
    String? currency,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return WalletBalanceState(
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      loading: loading ?? this.loading,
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
      Future.microtask(refresh);
    }
    return const WalletBalanceState(loading: true);
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final dio = ref.read(dioClientProvider).dio;
      final response = await dio.get<Map<String, dynamic>>('auth/me');
      final data = response.data ?? const {};
      state = state.copyWith(
        loading: false,
        balance: (data['balance'] as num?)?.toInt() ?? 0,
        currency: data['currency'] as String? ?? 'XOF',
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }
}

final walletBalanceProvider =
    NotifierProvider<WalletBalanceViewModel, WalletBalanceState>(
      WalletBalanceViewModel.new,
    );
