import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import '../data/push_messaging_bind.dart';

class PushDeviceHost extends ConsumerStatefulWidget {
  const PushDeviceHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushDeviceHost> createState() => _PushDeviceHostState();
}

class _PushDeviceHostState extends ConsumerState<PushDeviceHost> {
  var _registered = false;

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(
      currentSessionProvider.select((s) => s.isAuthenticated),
    );
    if (authed && !_registered) {
      _registered = true;
      Future.microtask(_register);
    }
    if (!authed) {
      _registered = false;
    }
    return widget.child;
  }

  Future<void> _register() async {
    final bind = PushMessagingBind(
      onTransferStatus: ({required transferId, required status}) {
        ref.read(transferHistoryTickProvider.notifier).bump();
        ref.read(walletBalanceTickProvider.notifier).bump();
      },
      onOpenTransfer: (transferId) {
        final ctx = context;
        if (ctx.mounted) ctx.push('/transfers/$transferId');
      },
      onWelcomeBonus: () {
        ref.read(walletBalanceTickProvider.notifier).bump();
      },
    );
    final token = await bind.start();
    final store = ref.read(sessionStoreProvider);
    await store.saveFcmToken(token);
    try {
      await ref
          .read(pushDeviceRegistryProvider)
          .register(
            token: token,
            deviceId: await store.deviceId(),
            platform: Platform.isIOS ? 'ios' : 'android',
          );
      // Welcome push may have been sent; refresh balance.
      ref.read(walletBalanceTickProvider.notifier).bump();
    } catch (_) {
      // Offline / fake token: keep local token for demo.
    }
  }
}
