import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../shared/presentation/transfer_list_tile.dart';
import 'transfer_history_view_model.dart';

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(transferHistoryProvider);
    final dateFormat = DateFormat("d MMMM yyyy 'à' HH:mm", 'fr');

    final list = RefreshIndicator(
      onRefresh: () => ref.read(transferHistoryProvider.notifier).load(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, embeddedInShell ? 16 : 8, 20, 24),
        children: [
          if (embeddedInShell) ...[
            const Text(
              'Historique',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: WalletColors.navy,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (!state.online)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: WalletColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hors connexion',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: WalletColors.navy,
                    ),
                  ),
                  if (state.lastSyncedAt != null)
                    Text(
                      'Dernière synchronisation : ${dateFormat.format(state.lastSyncedAt!.toLocal())}',
                      style: const TextStyle(color: WalletColors.muted),
                    ),
                ],
              ),
            )
          else if (state.lastSyncedAt != null)
            Text(
              'Dernière synchronisation : ${dateFormat.format(state.lastSyncedAt!.toLocal())}',
              style: const TextStyle(color: WalletColors.muted, fontSize: 13),
            ),
          const SizedBox(height: 16),
          if (state.loading && state.transfers.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.transfers.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Text(
                'Aucun transfert local',
                style: TextStyle(color: WalletColors.muted),
              ),
            )
          else
            ...state.transfers.map((t) => TransferListTile(transfer: t)),
        ],
      ),
    );

    if (embeddedInShell) {
      return SafeArea(child: list);
    }

    return Scaffold(
      backgroundColor: WalletColors.background,
      appBar: AppBar(
        title: const Text('Historique'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/app/home');
            }
          },
        ),
      ),
      body: list,
    );
  }
}
