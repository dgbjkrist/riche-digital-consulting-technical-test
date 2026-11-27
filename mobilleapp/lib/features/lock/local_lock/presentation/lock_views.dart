import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/ui/indigo_rounded_scaffold.dart';
import '../domain/local_lock_service.dart';
import 'local_lock_view_model.dart';

class SetupPinView extends ConsumerStatefulWidget {
  const SetupPinView({super.key});

  @override
  ConsumerState<SetupPinView> createState() => _SetupPinViewState();
}

class _SetupPinViewState extends ConsumerState<SetupPinView> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(localLockProvider);

    return IndigoRoundedScaffold(
      header: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Créer un code PIN',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Sécurisez votre application',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ce code protège l\'application et confirme les transferts.',
                    style: TextStyle(color: WalletColors.muted),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _pin,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'PIN'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Confirmer le PIN',
                    ),
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      state.error!,
                      style: const TextStyle(color: WalletColors.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              if (_pin.text != _confirm.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Les PIN ne correspondent pas')),
                );
                return;
              }
              final ok = await ref
                  .read(localLockProvider.notifier)
                  .setPin(_pin.text);
              if (ok && context.mounted) context.go('/app/home');
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}

class UnlockView extends ConsumerStatefulWidget {
  const UnlockView({super.key});

  @override
  ConsumerState<UnlockView> createState() => _UnlockViewState();
}

class _UnlockViewState extends ConsumerState<UnlockView> {
  final _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(localLockProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              const Text(
                'Application verrouillée',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: WalletColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Entrez votre PIN ou utilisez la biométrie',
                textAlign: TextAlign.center,
                style: TextStyle(color: WalletColors.muted),
              ),
              const SizedBox(height: 8),
              Text(
                '${state.remainingAttempts} tentative'
                '${state.remainingAttempts > 1 ? 's' : ''} restante'
                '${state.remainingAttempts > 1 ? 's' : ''} '
                '(max ${LocalLockService.maxPinAttempts})',
                textAlign: TextAlign.center,
                style: const TextStyle(color: WalletColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _pin,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN'),
              ),
              if (state.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.error!,
                  style: const TextStyle(color: WalletColors.danger),
                ),
              ],
              const Spacer(),
              ElevatedButton(
                onPressed: state.busy
                    ? null
                    : () async {
                        final outcome = await ref
                            .read(localLockProvider.notifier)
                            .unlockWithPin(_pin.text);
                        if (!context.mounted) return;
                        if (outcome == UnlockOutcome.lockedOut) {
                          context.go('/auth/phone');
                          return;
                        }
                        if (outcome == UnlockOutcome.success) {
                          context.go('/app/home');
                        }
                      },
                child: const Text('Déverrouiller'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  final ok = await ref
                      .read(localLockProvider.notifier)
                      .unlockWithBiometrics();
                  if (ok && context.mounted) context.go('/app/home');
                },
                child: const Text('Biométrie'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConfirmPinSheet extends ConsumerStatefulWidget {
  const ConfirmPinSheet({super.key});

  @override
  ConsumerState<ConfirmPinSheet> createState() => _ConfirmPinSheetState();
}

class _ConfirmPinSheetState extends ConsumerState<ConfirmPinSheet> {
  final _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Confirmer le transfert',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Saisissez votre PIN pour autoriser cette opération financière.',
            style: TextStyle(color: WalletColors.muted),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'PIN'),
          ),
          const SizedBox(height: 16),
          Consumer(
            builder: (context, ref, _) {
              final lockState = ref.watch(localLockProvider);
              if (lockState.error == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  lockState.error!,
                  style: const TextStyle(color: WalletColors.danger),
                ),
              );
            },
          ),
          ElevatedButton(
            onPressed: () async {
              final outcome = await ref
                  .read(localLockProvider.notifier)
                  .unlockWithPin(_pin.text);
              if (!context.mounted) return;
              if (outcome == UnlockOutcome.lockedOut) {
                Navigator.of(context).pop(false);
                context.go('/auth/phone');
                return;
              }
              Navigator.of(context).pop(outcome == UnlockOutcome.success);
            },
            child: const Text('Confirmer'),
          ),
          TextButton(
            onPressed: () async {
              final ok = await ref
                  .read(localLockProvider.notifier)
                  .unlockWithBiometrics();
              if (context.mounted) Navigator.of(context).pop(ok);
            },
            child: const Text('Utiliser la biométrie'),
          ),
        ],
      ),
    );
  }
}
