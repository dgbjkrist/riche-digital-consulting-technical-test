import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/ports.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../shared/domain/transfer.dart';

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

  @override
  Widget build(BuildContext context) {
    final t = _transfer;
    final serverId = t?.remoteId ?? widget.transferId;
    final showSwaggerTip = AppConfig.current.enableSimulationLab;

    return Scaffold(
      appBar: AppBar(title: const Text('Détail transfert')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : t == null
          ? const Center(child: Text('Transfert introuvable'))
          : ListView(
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
                if (showSwaggerTip) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: WalletColors.navy.withValues(alpha: 0.06),
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Tip test : copie l’ID serveur ci-dessous, ouvre Swagger '
                        '→ PATCH /dev/transfers/{id}/status → colle l’id → '
                        'status COMPLETED (ou FAILED). Une notif push partira.',
                        style: TextStyle(height: 1.35),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                CopyableIdTile(
                  label: 'ID serveur (Swagger)',
                  value: serverId,
                  tip: 'ID transfert copié — à coller dans Swagger {id}',
                ),
                CopyableIdTile(
                  label: 'ID local',
                  value: t.id,
                ),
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
