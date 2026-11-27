import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/indigo_rounded_scaffold.dart';
import '../../../lock/local_lock/presentation/lock_views.dart';
import '../../../wallet/get_wallet_balance/presentation/wallet_balance_view_model.dart';
import 'submit_transfer_view_model.dart';

class TransferFormView extends ConsumerStatefulWidget {
  const TransferFormView({super.key});

  @override
  ConsumerState<TransferFormView> createState() => _TransferFormViewState();
}

class _TransferFormViewState extends ConsumerState<TransferFormView> {
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _confirmController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saveBeneficiary = false;

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _confirmController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _amountInWords(String raw) {
    final amount = int.tryParse(raw.replaceAll(RegExp(r'\D'), ''));
    if (amount == null) return '';
    return '${NumberFormat.decimalPattern('fr').format(amount)} XOF';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(submitTransferProvider);
    final wallet = ref.watch(walletBalanceProvider);
    final balanceLabel = wallet.balance == null
        ? '— ${wallet.currency}'
        : '${NumberFormat.decimalPattern('fr').format(wallet.balance)} ${wallet.currency}';

    final amountOk =
        _amountController.text.trim().isNotEmpty &&
        _amountController.text.trim() == _confirmController.text.trim();
    final canSubmit =
        state.recipient.trim().isNotEmpty && amountOk && !state.busy;

    return IndigoRoundedScaffold(
      headerPadding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      bodyPadding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      overlap: 4,
      header: Row(
        children: [
          IconButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/app/home');
              }
            },
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
            ),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const Expanded(
            child: Text(
              'Transfer',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Choose beneficiary',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E1E2D),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'Find beneficiary',
                  style: TextStyle(color: WalletColors.link),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _AddBeneficiaryButton(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ajout bénéficiaire bientôt disponible'),
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              _BeneficiaryAvatar(
                selected: true,
                label: 'Contact',
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 16),
          Material(
            color: WalletColors.card,
            elevation: 0,
            shadowColor: Colors.black.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _recipientController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'Bénéficiaire (ex: 07 00 00 00 00)',
                    ),
                    onChanged: (v) {
                      ref.read(submitTransferProvider.notifier).setRecipient(v);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      hintText: 'Motif (optionnel)',
                    ),
                    onChanged: ref
                        .read(submitTransferProvider.notifier)
                        .setDescription,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Montant (XOF)',
                    ),
                    onChanged: (v) {
                      ref.read(submitTransferProvider.notifier).setAmount(v);
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Available balance : $balanceLabel',
                    style: const TextStyle(
                      color: WalletColors.link,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  if (_amountController.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _amountInWords(_amountController.text),
                      style: const TextStyle(
                        color: WalletColors.muted,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Confirmer le montant',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: WalletColors.primary,
                    value: _saveBeneficiary,
                    onChanged: (v) =>
                        setState(() => _saveBeneficiary = v ?? false),
                    title: const Text(
                      'Save to directory of beneficiary',
                      style: TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            Text(
              state.error!,
              style: const TextStyle(color: WalletColors.danger),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: !canSubmit
                ? null
                : () async {
                    FocusManager.instance.primaryFocus?.unfocus();
                    final confirmed = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const ConfirmPinSheet(),
                    );
                    if (confirmed != true) return;
                    FocusManager.instance.primaryFocus?.unfocus();
                    final transfer = await ref
                        .read(submitTransferProvider.notifier)
                        .submit();
                    if (!context.mounted) return;
                    FocusManager.instance.primaryFocus?.unfocus();
                    if (transfer != null) {
                      context.push('/app/transfer/result');
                    }
                  },
            child: state.busy
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _AddBeneficiaryButton extends StatelessWidget {
  const _AddBeneficiaryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: WalletColors.softGrey,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.add, color: WalletColors.muted),
      ),
    );
  }
}

class _BeneficiaryAvatar extends StatelessWidget {
  const _BeneficiaryAvatar({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 72,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected
              ? WalletColors.primary.withValues(alpha: 0.12)
              : WalletColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? WalletColors.primary : WalletColors.border,
          ),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: WalletColors.primary.withValues(alpha: 0.2),
              child: const Icon(Icons.person, color: WalletColors.primary),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
