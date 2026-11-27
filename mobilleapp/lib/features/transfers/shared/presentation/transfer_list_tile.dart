import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../domain/transfer.dart';
import '../domain/transfer_status.dart';

/// Shared transfer row used on Home (recent activity) and History.
class TransferListTile extends StatelessWidget {
  const TransferListTile({super.key, required this.transfer});

  final Transfer transfer;

  @override
  Widget build(BuildContext context) {
    final t = transfer;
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
              style: TextStyle(fontSize: 12, color: _statusColor(t.status)),
            ),
          ],
        ),
      ),
    );
  }

  static String _maskPhone(String phone) {
    if (phone.length < 6) return phone;
    return '${phone.substring(0, 4)} XX XX ${phone.substring(phone.length - 2)}';
  }

  static Color _statusColor(TransferStatus status) {
    return switch (status) {
      TransferStatus.completed => WalletColors.success,
      TransferStatus.failed || TransferStatus.cancelled => WalletColors.danger,
      TransferStatus.unknown => WalletColors.warning,
      _ => WalletColors.muted,
    };
  }
}
