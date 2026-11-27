import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../core/network/api_error.dart';
import '../../../wallet/get_wallet_balance/presentation/wallet_balance_view_model.dart';
import '../../shared/domain/transfer.dart';

class SubmitTransferState {
  const SubmitTransferState({
    this.busy = false,
    this.error,
    this.recipient = '',
    this.amountText = '',
    this.description = '',
    this.result,
  });

  final bool busy;
  final String? error;
  final String recipient;
  final String amountText;
  final String description;
  final Transfer? result;

  SubmitTransferState copyWith({
    bool? busy,
    String? error,
    String? recipient,
    String? amountText,
    String? description,
    Transfer? result,
    bool clearError = false,
    bool clearResult = false,
  }) {
    return SubmitTransferState(
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      recipient: recipient ?? this.recipient,
      amountText: amountText ?? this.amountText,
      description: description ?? this.description,
      result: clearResult ? null : (result ?? this.result),
    );
  }
}

class SubmitTransferViewModel extends Notifier<SubmitTransferState> {
  static final _e164 = RegExp(r'^\+[1-9]\d{7,14}$');

  @override
  SubmitTransferState build() => const SubmitTransferState();

  void setRecipient(String v) => state = state.copyWith(recipient: v);
  void setAmount(String v) => state = state.copyWith(amountText: v);
  void setDescription(String v) => state = state.copyWith(description: v);

  Future<Transfer?> submit() async {
    final amount = int.tryParse(state.amountText.replaceAll(RegExp(r'\D'), ''));
    if (amount == null || amount <= 0) {
      state = state.copyWith(error: 'Montant invalide');
      return null;
    }

    final phone = _normalizePhone(state.recipient);
    if (phone == null) {
      state = state.copyWith(
        error: 'Numéro invalide. Utilisez le format 07… ou +225…',
      );
      return null;
    }

    final lock = ref.read(localLockServiceProvider);
    await lock.touch();

    state = state.copyWith(busy: true, clearError: true, clearResult: true);
    try {
      final outcome = await ref
          .read(submitTransferUseCaseProvider)
          .call(
            recipientPhone: phone,
            amount: amount,
            currency: 'XOF',
            description: state.description.trim().isEmpty
                ? null
                : state.description.trim(),
          );
      if (!outcome.isOk) {
        state = state.copyWith(
          busy: false,
          error: outcome.errorMessage ?? 'Transfert refusé',
        );
        return null;
      }
      final transfer = outcome.transfer!;
      state = state.copyWith(busy: false, result: transfer);
      ref.read(transferHistoryTickProvider.notifier).bump();
      await ref
          .read(walletBalanceProvider.notifier)
          .applyLocalDebit(transfer.amount);
      ref.read(walletBalanceTickProvider.notifier).bump();
      return transfer;
    } catch (error) {
      state = state.copyWith(busy: false, error: friendlyApiError(error));
      return null;
    }
  }

  String? _normalizePhone(String raw) {
    var trimmed = raw.trim().replaceAll(RegExp(r'[\s\-.]'), '');
    if (trimmed.startsWith('00')) {
      trimmed = '+${trimmed.substring(2)}';
    }
    if (trimmed.startsWith('+')) {
      return _e164.hasMatch(trimmed) ? trimmed : null;
    }
    if (trimmed.startsWith('0') && trimmed.length >= 10) {
      final normalized = '+225${trimmed.substring(1)}';
      return _e164.hasMatch(normalized) ? normalized : null;
    }
    if (RegExp(r'^\d{8,12}$').hasMatch(trimmed)) {
      final normalized = '+225$trimmed';
      return _e164.hasMatch(normalized) ? normalized : null;
    }
    return null;
  }
}

final submitTransferProvider =
    NotifierProvider<SubmitTransferViewModel, SubmitTransferState>(
      SubmitTransferViewModel.new,
    );
