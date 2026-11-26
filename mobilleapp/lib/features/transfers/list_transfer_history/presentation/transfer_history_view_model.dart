import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/link_status.dart';
import '../../shared/domain/transfer.dart';

class TransferHistoryState {
  const TransferHistoryState({
    this.loading = true,
    this.transfers = const [],
    this.online = true,
    this.lastSyncedAt,
    this.error,
  });

  final bool loading;
  final List<Transfer> transfers;
  final bool online;
  final DateTime? lastSyncedAt;
  final String? error;

  TransferHistoryState copyWith({
    bool? loading,
    List<Transfer>? transfers,
    bool? online,
    DateTime? lastSyncedAt,
    String? error,
    bool clearError = false,
  }) {
    return TransferHistoryState(
      loading: loading ?? this.loading,
      transfers: transfers ?? this.transfers,
      online: online ?? this.online,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TransferHistoryViewModel extends Notifier<TransferHistoryState> {
  @override
  TransferHistoryState build() {
    ref.listen(transferHistoryTickProvider, (_, _) {
      load();
    });
    Future.microtask(load);
    return const TransferHistoryState();
  }

  Future<void> load() async {
    final online = ref.read(linkStatusProvider).online;
    // Always paint local first.
    final local = await ref.read(transferRepositoryProvider).listLocalFirst();
    final last = await ref.read(transferRepositoryProvider).lastSyncedAt();
    state = state.copyWith(
      loading: true,
      transfers: local,
      online: online,
      lastSyncedAt: last,
      clearError: true,
    );

    try {
      final snapshot = await ref
          .read(getTransferHistoryUseCaseProvider)
          .call(online: online);
      state = state.copyWith(
        loading: false,
        transfers: snapshot.transfers,
        online: snapshot.online,
        lastSyncedAt: snapshot.lastSyncedAt,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: '$error', online: false);
    }
  }
}

final transferHistoryProvider =
    NotifierProvider<TransferHistoryViewModel, TransferHistoryState>(
      TransferHistoryViewModel.new,
    );
