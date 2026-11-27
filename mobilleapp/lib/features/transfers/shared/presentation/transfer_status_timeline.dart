import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../domain/transfer_status.dart';

/// Visual lifecycle of a transfer for the success + detail screens.
class TransferStatusTimeline extends StatelessWidget {
  const TransferStatusTimeline({super.key, required this.status});

  final TransferStatus status;

  static const _steps = <({TransferStatus status, String label})>[
    (status: TransferStatus.pending, label: 'Accepté'),
    (status: TransferStatus.processing, label: 'Traitement'),
    (status: TransferStatus.completed, label: 'Payé'),
  ];

  int get _activeIndex {
    if (status == TransferStatus.failed || status == TransferStatus.cancelled) {
      return -1;
    }
    if (status == TransferStatus.completed) return 2;
    if (status == TransferStatus.processing) return 1;
    // queued / submitting / unknown / pending
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (status == TransferStatus.failed || status == TransferStatus.cancelled) {
      return Card(
        color: WalletColors.danger.withValues(alpha: 0.08),
        child: ListTile(
          leading: const Icon(Icons.error_outline, color: WalletColors.danger),
          title: Text(
            status == TransferStatus.failed
                ? 'Transfert échoué'
                : 'Transfert annulé',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: const Text(
            'Les fonds ont été remboursés sur le solde si le débit avait eu lieu.',
          ),
        ),
      );
    }

    final active = _activeIndex;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Suivi du transfert',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: WalletColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(_steps.length, (i) {
              final step = _steps[i];
              final done = i < active;
              final current = i == active;
              final color = done || current
                  ? (done ? WalletColors.success : WalletColors.accent)
                  : WalletColors.muted;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Icon(
                          done
                              ? Icons.check_circle
                              : current
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: color,
                          size: 22,
                        ),
                        if (i < _steps.length - 1)
                          Container(
                            width: 2,
                            height: 18,
                            color: done
                                ? WalletColors.success.withValues(alpha: 0.5)
                                : Colors.black12,
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        step.label,
                        style: TextStyle(
                          fontWeight: current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ),
                    if (current)
                      const Text(
                        'en cours',
                        style: TextStyle(
                          fontSize: 12,
                          color: WalletColors.muted,
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
