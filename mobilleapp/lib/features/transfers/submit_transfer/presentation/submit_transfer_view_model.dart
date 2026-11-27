import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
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
  @override
  SubmitTransferState build() => const SubmitTransferState();

  void setRecipient(String v) => state = state.copyWith(recipient: v);
  void setAmount(String v) => state = state.copyWith(amountText: v);
  void setDescription(String v) => state = state.copyWith(description: v);

  Future<Transfer?> submit() async {
    final amount = int.tryParse(state.amountText.replaceAll(' ', ''));
    if (amount == null) {
      state = state.copyWith(error: 'Montant invalide');
      return null;
    }

    final lock = ref.read(localLockServiceProvider);
    // Financial ops require a recent unlock touch — caller confirms PIN first.
    await lock.touch();

    state = state.copyWith(busy: true, clearError: true, clearResult: true);
    try {
      var phone = state.recipient.trim().replaceAll(' ', '');
      if (phone.startsWith('0')) phone = '+225${phone.substring(1)}';
      final transfer = await ref
          .read(submitTransferUseCaseProvider)
          .call(
            recipientPhone: phone,
            amount: amount,
            currency: 'XOF',
            description: state.description.trim().isEmpty
                ? null
                : state.description.trim(),
          );
      state = state.copyWith(busy: false, result: transfer);
      ref.read(transferHistoryTickProvider.notifier).bump();
      // Debit is applied server-side on create → refresh wallet immediately.
      await ref
          .read(walletBalanceProvider.notifier)
          .applyLocalDebit(transfer.amount);
      ref.read(walletBalanceTickProvider.notifier).bump();
      return transfer;
    } catch (error) {
      state = state.copyWith(busy: false, error: '$error');
      return null;
    }
  }
}

final submitTransferProvider =
    NotifierProvider<SubmitTransferViewModel, SubmitTransferState>(
      SubmitTransferViewModel.new,
    );
