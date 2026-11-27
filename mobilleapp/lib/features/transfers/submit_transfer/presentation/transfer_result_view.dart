import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../shared/domain/transfer.dart';
import '../../shared/domain/transfer_status.dart';
import '../../shared/presentation/transfer_status_poller.dart';
import '../../shared/presentation/transfer_status_timeline.dart';
import 'submit_transfer_view_model.dart';

class TransferResultView extends ConsumerStatefulWidget {
  const TransferResultView({super.key});

  @override
  ConsumerState<TransferResultView> createState() => _TransferResultViewState();
}

class _TransferResultViewState extends ConsumerState<TransferResultView> {
  Transfer? _live;

  @override
  Widget build(BuildContext context) {
    final initial = ref.watch(submitTransferProvider).result;
    final transfer = _live ?? initial;

    if (transfer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Aucun résultat')),
      );
    }

    final isQueuedLike = transfer.status.isClientOnly;
    final title = switch (transfer.status) {
      TransferStatus.completed => 'Transfert réussi',
      TransferStatus.failed => 'Transfert échoué',
      TransferStatus.cancelled => 'Transfert annulé',
      TransferStatus.unknown => 'Statut inconnu',
      TransferStatus.queued ||
      TransferStatus.submitting => 'Demande enregistrée',
      _ => 'Transfert accepté',
    };

    final subtitle = switch (transfer.status) {
      TransferStatus.unknown =>
        'La réponse serveur a été perdue. Nous rejouerons la même clé d\'idempotence — aucun double envoi.',
      TransferStatus.queued || TransferStatus.submitting =>
        'Hors ligne ou en cours d\'envoi. Ce n\'est pas encore un paiement effectué.',
      TransferStatus.completed => 'Le bénéficiaire a été payé.',
      TransferStatus.failed || TransferStatus.cancelled =>
        'Le solde a été remboursé si le débit avait eu lieu.',
      _ =>
        'Le serveur a accepté la demande. Le suivi se met à jour automatiquement.',
    };

    final pollId = transfer.remoteId ?? transfer.id;
    final content = SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Icon(
              transfer.status.isTerminal
                  ? (transfer.status == TransferStatus.completed
                        ? Icons.check_circle
                        : Icons.error_outline)
                  : (isQueuedLike
                        ? Icons.cloud_queue_rounded
                        : Icons.hourglass_top_rounded),
              size: 72,
              color: transfer.status == TransferStatus.completed
                  ? WalletColors.success
                  : transfer.status.isTerminal
                  ? WalletColors.danger
                  : (isQueuedLike ? WalletColors.warning : WalletColors.accent),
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
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: WalletColors.muted),
            ),
            const SizedBox(height: 20),
            TransferStatusTimeline(status: transfer.status),
            if (!transfer.status.isTerminal)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Actualisation auto toutes les 3 s…',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: WalletColors.muted),
                ),
              ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row('Montant', transfer.amountLabel),
                    _row('Bénéficiaire', transfer.recipientPhone),
                    _row('Statut', transfer.status.labelFr),
                    _row(
                      'Clé',
                      '${transfer.idempotencyKey.substring(0, 8)}…',
                    ),
                  ],
                ),
              ),
            ),
            if (AppConfig.current.enableSimulationLab) ...[
              const SizedBox(height: 12),
              CopyableIdTile(
                label: 'ID serveur (pour Swagger)',
                value: transfer.remoteId ?? transfer.id,
                tip: 'ID copié — PATCH /dev/transfers/{id}/status',
              ),
            ],
            const Spacer(),
            ElevatedButton(
              onPressed: () => context.push('/transfers/$pollId'),
              child: const Text('Voir le détail / copier l\'ID'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/app/history'),
              child: const Text('Voir l\'historique'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/app/home'),
              child: const Text('Accueil'),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: transfer.status.isTerminal
          ? content
          : TransferStatusPoller(
              transferId: pollId,
              onUpdate: (updated) {
                setState(() => _live = updated);
                if (updated.status.isTerminal) {
                  ref.read(transferHistoryTickProvider.notifier).bump();
                  ref.read(walletBalanceTickProvider.notifier).bump();
                }
              },
              child: content,
            ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: WalletColors.muted),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
