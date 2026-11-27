import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../shared/domain/transfer_status.dart';
import 'submit_transfer_view_model.dart';

class TransferResultView extends ConsumerWidget {
  const TransferResultView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfer = ref.watch(submitTransferProvider).result;

    if (transfer == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Aucun résultat')),
      );
    }

    final isQueuedLike = transfer.status.isClientOnly;
    final title = switch (transfer.status) {
      TransferStatus.completed => 'Transfert réussi',
      TransferStatus.unknown => 'Statut inconnu',
      TransferStatus.queued ||
      TransferStatus.submitting => 'Demande enregistrée',
      _ => 'Transfert accepté',
    };

    final subtitle = switch (transfer.status) {
      TransferStatus.unknown => 'La réponse serveur a été perdue. Nous rejouerons la même clé d\'idempotence — aucun double envoi.',
      TransferStatus.queued || TransferStatus.submitting => 'Hors ligne ou en cours d\'envoi. Ce n\'est pas encore un paiement effectué.',
      TransferStatus.completed => 'Le bénéficiaire a été payé.',
      _ =>
        'Le serveur a accepté la demande. Suivez le statut dans l\'historique.',
    };

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(
                isQueuedLike ? Icons.cloud_queue_rounded : Icons.check_circle,
                size: 72,
                color: isQueuedLike
                    ? WalletColors.warning
                    : WalletColors.success,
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
              const SizedBox(height: 24),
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
                onPressed: () {
                  final id = transfer.remoteId ?? transfer.id;
                  context.push('/transfers/$id');
                },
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
