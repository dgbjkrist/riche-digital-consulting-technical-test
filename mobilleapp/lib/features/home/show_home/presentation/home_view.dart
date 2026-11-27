import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../notifications/list_inbox/presentation/notification_inbox_view_model.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import '../../../transfers/list_transfer_history/presentation/transfer_history_view_model.dart';
import '../../../transfers/shared/domain/transfer_status.dart';
import '../../../wallet/get_wallet_balance/presentation/wallet_balance_view_model.dart';

class HomeView extends ConsumerWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider).session;
    final wallet = ref.watch(walletBalanceProvider);
    final history = ref.watch(transferHistoryProvider);
    final unread = ref.watch(
      notificationInboxProvider.select((s) => s.unreadCount),
    );
    final phone = session?.phoneNumber ?? '';
    final greetingName = _greetingName(phone);
    final balanceLabel = wallet.balance == null
        ? '—'
        : NumberFormat.decimalPattern('fr').format(wallet.balance);
    final recent = history.transfers.take(5).toList();
    final top = MediaQuery.paddingOf(context).top;
    const overlap = 8.0;
    const sheetRadius = 32.0;

    return ColoredBox(
      color: WalletColors.navy,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, top + 12, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [WalletColors.navy, WalletColors.navySoft],
              ),
            ),
            child: _HomeHeaderRow(
              greetingName: greetingName,
              unreadCount: unread,
              onNotifications: () => context.go('/app/notifications'),
            ),
          ),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: WalletColors.navy),
                ),
                Positioned(
                  top: -overlap,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: WalletColors.background,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(sheetRadius),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                      children: [
                        _WalletCard(
                          holderName: greetingName,
                          maskedNumber: _maskCard(phone),
                          balanceLabel: balanceLabel,
                          currency: wallet.currency,
                          fromCache: wallet.fromCache,
                          loading: wallet.loading && wallet.balance == null,
                        ),
                        const SizedBox(height: 10),
                        _ActionsGrid(
                          onTransfer: () => context.push('/app/transfer'),
                          onProfile: () => context.go('/app/profile'),
                        ),
                        const SizedBox(height: 24),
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
                              child: const Text('Voir plus'),
                            ),
                          ],
                        ),
                        if (recent.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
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
                                onTap: () => context.push(
                                  '/transfers/${t.remoteId ?? t.id}',
                                ),
                                title: Text(
                                  'Vers ${_maskPhone(t.recipientPhone)}',
                                ),
                                subtitle: Text(
                                  DateFormat(
                                    'd MMM yyyy · HH:mm',
                                    'fr',
                                  ).format(t.createdAt),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      t.amountLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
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
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _greetingName(String phone) {
    if (phone.isEmpty) return 'there';
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 4) return digits.substring(digits.length - 4);
    return phone;
  }

  String _maskCard(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return '••••  ••••  ••••  ••••';
    final last4 = digits.substring(digits.length - 4);
    return '••••  ••••  ••••  $last4';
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

class _HomeHeaderRow extends StatelessWidget {
  const _HomeHeaderRow({
    required this.greetingName,
    required this.unreadCount,
    required this.onNotifications,
  });

  final String greetingName;
  final int unreadCount;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 22,
          backgroundColor: Colors.white24,
          child: Icon(Icons.person, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Hi, $greetingName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          onPressed: onNotifications,
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.12),
          ),
          icon: Badge(
            isLabelVisible: unreadCount > 0,
            label: Text(
              unreadCount > 99 ? '99+' : '$unreadCount',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
            ),
            backgroundColor: WalletColors.accentPink,
            child: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// Wallet card from Figma Card Bank PNG, cropped to the face (no shadow)
/// at credit-card ratio so it reads larger on screen.
class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.holderName,
    required this.maskedNumber,
    required this.balanceLabel,
    required this.currency,
    required this.fromCache,
    required this.loading,
  });

  final String holderName;
  final String maskedNumber;
  final String balanceLabel;
  final String currency;
  final bool fromCache;
  final bool loading;

  // Face inside Group 268.png (375×264) excluding drop-shadow padding.
  static const _faceLeft = 24.0;
  static const _faceTop = 26.0;
  static const _faceW = 327.0;
  static const _faceH = 204.0;
  static const _imgW = 375.0;
  static const _imgH = 264.0;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _faceW / _faceH,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = constraints.maxWidth / _faceW;
            return Stack(
              children: [
                Positioned(
                  left: -_faceLeft * scale,
                  top: -_faceTop * scale,
                  width: _imgW * scale,
                  height: _imgH * scale,
                  child: Image.asset(
                    'assets/images/wallet_card.png',
                    fit: BoxFit.fill,
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          holderName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'WalletApp Platinum',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          maskedNumber,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: loading
                                  ? const Align(
                                      alignment: Alignment.centerLeft,
                                      child: SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$balanceLabel $currency',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 26,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (fromCache)
                                          const Text(
                                            'Hors ligne · dernier solde',
                                            style: TextStyle(
                                              color: Colors.white60,
                                              fontSize: 11,
                                            ),
                                          ),
                                      ],
                                    ),
                            ),
                            // PNG already embeds VISA; keep space clear.
                            const SizedBox(width: 48),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActionsGrid extends StatelessWidget {
  const _ActionsGrid({
    required this.onTransfer,
    required this.onProfile,
  });

  final VoidCallback onTransfer;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final actions = <_GridAction>[
      _GridAction(
        label: 'Account and Card',
        iconAsset: 'assets/icons/action_wallet.svg',
        onTap: onProfile,
      ),
      _GridAction(
        label: 'Transfer',
        iconAsset: 'assets/icons/action_transfer.svg',
        onTap: onTransfer,
      ),
    ];

    // Height follows content (no fixed GridView aspect ratio).
    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _ActionTile(action: actions[i])),
        ],
      ],
    );
  }
}

class _GridAction {
  const _GridAction({
    required this.label,
    required this.onTap,
    this.iconAsset,
    this.icon,
    this.iconColor,
  });

  final String label;
  final VoidCallback onTap;
  final String? iconAsset;
  final IconData? icon;
  final Color? iconColor;
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.action});

  final _GridAction action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WalletColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WalletColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (action.iconAsset != null)
                SvgPicture.asset(action.iconAsset!, width: 28, height: 28)
              else
                Icon(action.icon, size: 28, color: action.iconColor),
              const SizedBox(height: 8),
              Text(
                action.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF1E1E2D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
