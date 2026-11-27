import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import '../../../transfers/list_transfer_history/presentation/transfer_history_view_model.dart';
import '../../../transfers/shared/domain/transfer_status.dart';
import '../../../wallet/get_wallet_balance/presentation/wallet_balance_view_model.dart';

class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider).session;
    final history = ref.watch(transferHistoryProvider);
    final wallet = ref.watch(walletBalanceProvider);
    final recent = history.transfers.take(5).toList();
    final balanceLabel = wallet.balance == null
        ? '— ${wallet.currency}'
        : '${NumberFormat.decimalPattern('fr').format(wallet.balance)} ${wallet.currency}';
    final balanceHint = wallet.fromCache
        ? 'Hors ligne · dernier solde connu'
        : null;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bonjour${session?.phoneNumber != null ? '' : ''}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: WalletColors.navy,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => context.go('/app/profile'),
                icon: const Icon(Icons.notifications_none_rounded),
              ),
            ],
          ),
          Text(
            session?.phoneNumber ?? '',
            style: const TextStyle(color: WalletColors.muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [WalletColors.navy, WalletColors.navySoft],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Solde disponible',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                Text(
                  balanceLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (balanceHint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    balanceHint,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: WalletColors.navy,
                    ),
                    onPressed: () => context.go('/app/transfer'),
                    child: const Text('Envoyer de l\'argent'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Activité récente',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: WalletColors.navy,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/app/history'),
                child: const Text('Voir tout'),
              ),
            ],
          ),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Aucun transfert pour le moment',
                style: TextStyle(color: WalletColors.muted),
              ),
            )
          else
            ...recent.map((t) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => context.push('/transfers/${t.remoteId ?? t.id}'),
                  title: Text('Vers ${_maskPhone(t.recipientPhone)}'),
                  subtitle: Text(
                    DateFormat('d MMM yyyy · HH:mm', 'fr').format(t.createdAt),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        t.amountLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        t.status.labelFr,
                        style: TextStyle(
                          fontSize: 12,
                          color: _statusColor(t.status),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  String _maskPhone(String phone) {
    if (phone.length < 6) return phone;
    return '${phone.substring(0, 4)} XX XX ${phone.substring(phone.length - 2)}';
  }

  Color _statusColor(TransferStatus status) {
    return switch (status) {
      TransferStatus.completed => WalletColors.success,
      TransferStatus.failed || TransferStatus.cancelled => WalletColors.danger,
      TransferStatus.unknown => WalletColors.warning,
      _ => WalletColors.muted,
    };
  }
}
