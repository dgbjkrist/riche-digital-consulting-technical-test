import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../get_transfer_details/presentation/transfer_detail_view_model.dart';
import '../../shared/domain/transfer.dart';
import '../../shared/domain/transfer_status.dart';
import '../../shared/presentation/transfer_status_timeline.dart';
import 'submit_transfer_view_model.dart';

/// Thin result screen — live status comes from [transferDetailProvider] (MVVM).
class TransferResultView extends ConsumerWidget {
  const TransferResultView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initial = ref.watch(submitTransferProvider).result;

    if (initial == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Aucun résultat')),
      );
    }

    final pollId = initial.remoteId ?? initial.id;
    final detail = ref.watch(transferDetailProvider(pollId));
    final transfer = detail.transfer ?? initial;

    final isSuccessLook =
        transfer.status == TransferStatus.completed ||
        !transfer.status.isTerminal;

    final content = isSuccessLook
        ? _SuccessLayout(transfer: transfer)
        : _FailureLayout(transfer: transfer);

    return Scaffold(
      backgroundColor: WalletColors.card,
      appBar: AppBar(
        title: const Text('Confirm'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => context.go('/app/home'),
        ),
      ),
      body: content,
    );
  }
}

class _SuccessLayout extends StatelessWidget {
  const _SuccessLayout({required this.transfer});

  final Transfer transfer;

  @override
  Widget build(BuildContext context) {
    final amount = NumberFormat.decimalPattern('fr').format(transfer.amount);
    final recipient = transfer.recipientPhone;
    final pollId = transfer.remoteId ?? transfer.id;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Image.asset(
                    'assets/images/transfer_success.png',
                    height: 220,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 28),
                  Text(
                    transfer.status == TransferStatus.completed
                        ? 'Transfer successful!'
                        : 'Transfer accepted!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: WalletColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: Color(0xFF1E1E2D),
                      ),
                      children: [
                        const TextSpan(
                          text: 'You have successfully transferred ',
                        ),
                        TextSpan(
                          text: '$amount ${transfer.currency}',
                          style: const TextStyle(
                            color: WalletColors.accentPink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const TextSpan(text: ' to '),
                        TextSpan(
                          text: '$recipient!',
                          style: const TextStyle(
                            color: WalletColors.navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!transfer.status.isTerminal) ...[
                    const SizedBox(height: 20),
                    TransferStatusTimeline(status: transfer.status),
                    const SizedBox(height: 8),
                    const Text(
                      'Actualisation auto toutes les 3 s…',
                      style: TextStyle(fontSize: 12, color: WalletColors.muted),
                    ),
                  ],
                  const SizedBox(height: 16),
                  CopyableIdTile(
                    label: 'ID serveur (pour Swagger)',
                    value: pollId,
                    tip: 'ID copié — PATCH /dev/transfers/{id}/status',
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () => context.go('/app/home'),
              child: const Text('Confirm'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => context.push('/transfers/$pollId'),
              child: const Text('Voir le détail'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureLayout extends StatelessWidget {
  const _FailureLayout({required this.transfer});

  final Transfer transfer;

  @override
  Widget build(BuildContext context) {
    final title = switch (transfer.status) {
      TransferStatus.failed => 'Transfert échoué',
      TransferStatus.cancelled => 'Transfert annulé',
      TransferStatus.unknown => 'Statut inconnu',
      _ => 'Transfert non abouti',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const Icon(
              Icons.error_outline,
              size: 72,
              color: WalletColors.danger,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: WalletColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              transfer.status == TransferStatus.unknown
                  ? 'La réponse serveur a été perdue. Nous rejouerons la même clé d\'idempotence.'
                  : 'Le solde a été remboursé si le débit avait eu lieu.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: WalletColors.muted),
            ),
            const SizedBox(height: 20),
            TransferStatusTimeline(status: transfer.status),
            const Spacer(),
            ElevatedButton(
              onPressed: () => context.go('/app/home'),
              child: const Text('Accueil'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => context.go('/app/history'),
              child: const Text('Voir l\'historique'),
            ),
          ],
        ),
      ),
    );
  }
}
