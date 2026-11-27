import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/api_error.dart';
import '../../shared/domain/transfer.dart';

class TransferDetailState {
  const TransferDetailState({this.transfer, this.loading = true, this.error});

  final Transfer? transfer;
  final bool loading;
  final String? error;

  TransferDetailState copyWith({
    Transfer? transfer,
    bool? loading,
    String? error,
    bool clearTransfer = false,
    bool clearError = false,
  }) {
    return TransferDetailState(
      transfer: clearTransfer ? null : (transfer ?? this.transfer),
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TransferDetailViewModel extends Notifier<TransferDetailState> {
  TransferDetailViewModel(this.transferId);

  final String transferId;

  Timer? _pollTimer;
  var _pollTicks = 0;
  static const _maxPollTicks = 40;

  @override
  TransferDetailState build() {
    ref.onDispose(_stopPolling);
    Future.microtask(load);
    return const TransferDetailState();
  }

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final transfer = await ref
          .read(getTransferDetailsUseCaseProvider)
          .call(transferId);
      state = state.copyWith(
        loading: false,
        transfer: transfer,
        clearTransfer: transfer == null,
      );
      _syncPolling();
    } catch (error) {
      state = state.copyWith(loading: false, error: friendlyApiError(error));
      _stopPolling();
    }
  }

  void _syncPolling() {
    final transfer = state.transfer;
    if (transfer == null || transfer.status.isTerminal) {
      _stopPolling();
      return;
    }
    _pollTimer ??= Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  Future<void> _poll() async {
    _pollTicks++;
    if (_pollTicks > _maxPollTicks) {
      _stopPolling();
      return;
    }
    try {
      final previous = state.transfer?.status;
      final transfer = await ref
          .read(getTransferDetailsUseCaseProvider)
          .call(transferId);
      if (transfer == null) return;
      state = state.copyWith(transfer: transfer);
      if (previous != transfer.status) {
        ref.read(transferHistoryTickProvider.notifier).bump();
        if (transfer.status.isTerminal) {
          ref.read(walletBalanceTickProvider.notifier).bump();
        }
      }
      if (transfer.status.isTerminal) {
        _stopPolling();
      }
    } catch (_) {
      // Keep polling on transient errors.
    }
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }
}

final transferDetailProvider =
    NotifierProvider.family<
      TransferDetailViewModel,
      TransferDetailState,
      String
    >(TransferDetailViewModel.new);
