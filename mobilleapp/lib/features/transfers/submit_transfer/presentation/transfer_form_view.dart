import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../lock/local_lock/presentation/lock_views.dart';
import 'submit_transfer_view_model.dart';

class TransferFormView extends ConsumerWidget {
  const TransferFormView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(submitTransferProvider);
    final canSubmit =
        state.recipient.trim().isNotEmpty &&
        state.amountText.trim().isNotEmpty &&
        !state.busy;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text(
            'Transfert',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: WalletColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Le transfert est d\'abord enregistré localement avec une clé d\'idempotence.',
            style: TextStyle(color: WalletColors.muted),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Bénéficiaire',
                      hintText: '07 00 00 00 00',
                    ),
                    onChanged: ref
                        .read(submitTransferProvider.notifier)
                        .setRecipient,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Montant (XOF)',
                      hintText: '10000',
                    ),
                    onChanged: ref
                        .read(submitTransferProvider.notifier)
                        .setAmount,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Motif (optionnel)',
                    ),
                    onChanged: ref
                        .read(submitTransferProvider.notifier)
                        .setDescription,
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
                    final confirmed = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const ConfirmPinSheet(),
                    );
                    if (confirmed != true) return;
                    final transfer = await ref
                        .read(submitTransferProvider.notifier)
                        .submit();
                    if (transfer != null && context.mounted) {
                      context.push('/app/transfer/result');
                    }
                  },
            child: state.busy
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}
