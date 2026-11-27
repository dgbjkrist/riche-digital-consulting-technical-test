import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../notifications/list_inbox/presentation/notification_inbox_view_model.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.child});

  final Widget child;

  int _indexFor(String location) {
    if (location.startsWith('/app/history')) return 1;
    if (location.startsWith('/app/notifications')) return 2;
    if (location.startsWith('/app/profile')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final index = _indexFor(location);
    final unread = ref.watch(
      notificationInboxProvider.select((s) => s.unreadCount),
    );

    return Scaffold(
      body: child,
      backgroundColor: index == 0 ? WalletColors.navy : WalletColors.background,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: WalletColors.card,
          border: Border(top: BorderSide(color: WalletColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                _TabItem(
                  selected: index == 0,
                  label: 'Home',
                  asset: 'assets/icons/tab_home.svg',
                  onTap: () => context.go('/app/home'),
                ),
                _TabItem(
                  selected: index == 1,
                  label: 'History',
                  icon: Icons.receipt_long_rounded,
                  onTap: () => context.go('/app/history'),
                ),
                _TabItem(
                  selected: index == 2,
                  label: 'Alerts',
                  icon: Icons.notifications_none_rounded,
                  badgeCount: unread,
                  onTap: () => context.go('/app/notifications'),
                ),
                _TabItem(
                  selected: index == 3,
                  label: 'Profile',
                  asset: 'assets/icons/tab_settings.svg',
                  colorFilter: true,
                  onTap: () => context.go('/app/profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.selected,
    required this.onTap,
    this.label,
    this.asset,
    this.icon,
    this.colorFilter = false,
    this.badgeCount = 0,
  });

  final bool selected;
  final VoidCallback onTap;
  final String? label;
  final String? asset;
  final IconData? icon;
  final bool colorFilter;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : WalletColors.muted;

    Widget glyph;
    if (asset != null) {
      glyph = SvgPicture.asset(
        asset!,
        width: 22,
        height: 22,
        colorFilter: colorFilter || !selected
            ? ColorFilter.mode(color, BlendMode.srcIn)
            : null,
      );
    } else {
      glyph = Icon(icon, size: 22, color: color);
    }

    if (badgeCount > 0) {
      glyph = Badge(
        label: Text(
          badgeCount > 99 ? '99+' : '$badgeCount',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        ),
        backgroundColor: WalletColors.accentPink,
        child: glyph,
      );
    }

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? WalletColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: selected && label != null
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    glyph,
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                )
              : glyph,
        ),
      ),
    );
  }
}
