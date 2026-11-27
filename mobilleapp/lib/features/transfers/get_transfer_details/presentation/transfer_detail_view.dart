import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/ports.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../shared/domain/transfer.dart';
import '../../shared/presentation/transfer_status_poller.dart';
import '../../shared/presentation/transfer_status_timeline.dart';

class TransferDetailView extends ConsumerStatefulWidget {
  const TransferDetailView({super.key, required this.transferId});

  final String transferId;

  @override
  ConsumerState<TransferDetailView> createState() => _TransferDetailViewState();
}

class _TransferDetailViewState extends ConsumerState<TransferDetailView> {
  Transfer? _transfer;
  String? _error;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transfer = await ref
          .read(transferRepositoryProvider)
          .getById(widget.transferId);
      setState(() {
        _transfer = transfer;
        _loading = false;
      });
    } catch (error) {
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  void _onPolled(Transfer transfer) {
    final previous = _transfer?.status;
    setState(() => _transfer = transfer);
    if (previous != transfer.status) {
      ref.read(transferHistoryTickProvider.notifier).bump();
      if (transfer.status.isTerminal) {
        ref.read(walletBalanceTickProvider.notifier).bump();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _transfer;
    final serverId = t?.remoteId ?? widget.transferId;
    final showSwaggerTip = AppConfig.current.enableSimulationLab;
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? Center(child: Text(_error!))
        : t == null
        ? const Center(child: Text('Transfert introuvable'))
        : RefreshIndicator(
            onRefresh: _load,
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
                if (showSwaggerTip) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: WalletColors.navy.withValues(alpha: 0.06),
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Tip test : copie l’ID serveur, Swagger → '
                        'PATCH /dev/transfers/{id}/status → COMPLETED. '
                        'Le timeline se mettra à jour tout seul.',
                        style: TextStyle(height: 1.35),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                CopyableIdTile(
                  label: 'ID serveur (Swagger)',
                  value: serverId,
                  tip: 'ID transfert copié — à coller dans Swagger {id}',
                ),
                CopyableIdTile(label: 'ID local', value: t.id),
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

    final shouldPoll = t != null && !t.status.isTerminal;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail transfert'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: shouldPoll
          ? TransferStatusPoller(
              transferId: widget.transferId,
              onUpdate: _onPolled,
              child: body,
            )
          : body,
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
