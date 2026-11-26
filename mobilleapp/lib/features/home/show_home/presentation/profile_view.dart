import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider).session;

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
          Card(
            child: ListTile(
              title: const Text('User ID'),
              subtitle: Text(session?.userId ?? '—'),
            ),
          ),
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
