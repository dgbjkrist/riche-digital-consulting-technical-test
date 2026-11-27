import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/copyable_id_tile.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider).session;
    final showLab = AppConfig.current.enableSimulationLab;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Profil',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: WalletColors.navy,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              title: const Text('Téléphone'),
              subtitle: Text(session?.phoneNumber ?? '—'),
            ),
          ),
          CopyableIdTile(
            label: 'User ID',
            value: session?.userId ?? '',
            tip: 'User ID copié',
          ),
          if (showLab) ...[
            const SizedBox(height: 8),
            Card(
              color: WalletColors.navy.withValues(alpha: 0.06),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Tip Swagger : ouvre un transfert → copie « ID serveur » → '
                  'dans Swagger utilise PATCH /api/v1/dev/transfers/{id}/status '
                  'avec body {"status":"COMPLETED"}.',
                  style: TextStyle(height: 1.35),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.science_outlined),
                title: const Text('Labo simulation'),
                subtitle: const Text(
                  'Activer SLOW_30S, ACCEPT_THEN_DISCONNECT, etc.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/app/simulation-lab'),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WalletColors.danger,
            ),
            onPressed: () async {
              try {
                final dio = ref.read(dioClientProvider).dio;
                await dio.post('auth/logout');
              } catch (_) {
                // Still clear local session.
              }
              await ref.read(currentSessionProvider.notifier).logout();
              if (context.mounted) context.go('/auth/phone');
            },
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}
