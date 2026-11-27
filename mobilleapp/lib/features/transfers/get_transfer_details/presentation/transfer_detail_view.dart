import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../shared/presentation/transfer_status_timeline.dart';
import 'transfer_detail_view_model.dart';

/// Thin view — load/poll/state live in [TransferDetailViewModel].
class TransferDetailView extends ConsumerWidget {
  const TransferDetailView({super.key, required this.transferId});

  final String transferId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transferDetailProvider(transferId));
    final t = state.transfer;
    final serverId = t?.remoteId ?? transferId;

    final body = state.loading
        ? const Center(child: CircularProgressIndicator())
        : state.error != null
        ? Center(child: Text(state.error!))
        : t == null
        ? const Center(child: Text('Transfert introuvable'))
        : RefreshIndicator(
            onRefresh: () =>
                ref.read(transferDetailProvider(transferId).notifier).load(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  t.amountLabel,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: WalletColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.status.labelFr,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: WalletColors.accent,
                  ),
                ),
                const SizedBox(height: 16),
                TransferStatusTimeline(status: t.status),
                if (!t.status.isTerminal)
                  const Padding(
                    padding: EdgeInsets.only(top: 8, bottom: 4),
                    child: Text(
                      'Suivi automatique toutes les 3 s (tirez pour rafraîchir).',
                      style: TextStyle(fontSize: 12, color: WalletColors.muted),
                    ),
                  ),
                const SizedBox(height: 12),
                CopyableIdTile(label: 'ID', value: serverId),
                _tile('Bénéficiaire', t.recipientPhone),
                _tile('Statut', t.status.labelFr),
                _tile(
                  'Créé le',
                  DateFormat('d MMM yyyy HH:mm', 'fr').format(t.createdAt),
                ),
                CopyableIdTile(
                  label: 'Clé d\'idempotence',
                  value: t.idempotencyKey,
                ),
                if (t.description != null) _tile('Motif', t.description!),
              ],
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail transfert'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: state.loading
                ? null
                : () => ref
                      .read(transferDetailProvider(transferId).notifier)
                      .load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _tile(String label, String value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        title: Text(label, style: const TextStyle(color: WalletColors.muted)),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: WalletColors.navy,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}
