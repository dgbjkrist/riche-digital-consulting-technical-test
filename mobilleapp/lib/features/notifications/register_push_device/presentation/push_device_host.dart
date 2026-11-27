import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import '../../list_inbox/presentation/notification_inbox_view_model.dart';
import '../data/push_messaging_bind.dart';

class PushDeviceHost extends ConsumerStatefulWidget {
  const PushDeviceHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushDeviceHost> createState() => _PushDeviceHostState();
}

class _PushDeviceHostState extends ConsumerState<PushDeviceHost> {
  var _registered = false;
  var _registering = false;

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(
      currentSessionProvider.select((s) => s.isAuthenticated),
    );
    if (authed && !_registered && !_registering) {
      Future.microtask(_register);
    }
    if (!authed) {
      _registered = false;
      _registering = false;
    }
    return widget.child;
  }

  Future<void> _register() async {
    if (_registering || _registered) return;
    _registering = true;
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
      onInboxPush:
          ({required title, required body, required type, transferId}) {
            ref
                .read(notificationInboxProvider.notifier)
                .add(
                  title: title,
                  body: body,
                  type: type,
                  transferId: transferId,
                );
          },
    );

    try {
      final token = await bind.start();
      final store = ref.read(sessionStoreProvider);
      await store.saveFcmToken(token);
      debugPrint(
        'FCM local token ready (${token.startsWith('fake') ? 'FAKE' : 'real'}): '
        '${token.substring(0, token.length.clamp(0, 16))}…',
      );

      // Retry a few times: right after OTP the access token / network may lag.
      Object? lastError;
      for (var attempt = 1; attempt <= 3; attempt++) {
        try {
          await ref
              .read(pushDeviceRegistryProvider)
              .register(
                token: token,
                deviceId: await store.deviceId(),
                platform: Platform.isIOS ? 'ios' : 'android',
              );
          _registered = true;
          debugPrint('FCM token registered on API (attempt $attempt)');
          ref.read(walletBalanceTickProvider.notifier).bump();
          return;
        } catch (error) {
          lastError = error;
          debugPrint('FCM API register failed attempt $attempt: $error');
          await Future<void>.delayed(Duration(seconds: attempt));
        }
      }
      debugPrint('FCM API register gave up: $lastError');
    } finally {
      _registering = false;
    }
  }
}
