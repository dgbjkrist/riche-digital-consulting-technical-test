import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/ports.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class SplashView extends ConsumerStatefulWidget {
  const SplashView({super.key});

  @override
  ConsumerState<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends ConsumerState<SplashView> {
  var _navigated = false;

  @override
  Widget build(BuildContext context) {
    ref.listen(currentSessionProvider, (_, next) {
      if (next.ready) _navigate(next);
    });

    final session = ref.watch(currentSessionProvider);
    if (session.ready && !_navigated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigate(session));
    }

    return const Scaffold(
      backgroundColor: WalletColors.navy,
      body: Center(
        child: Text(
          'WalletApp',
          style: TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Future<void> _navigate(CurrentSessionState session) async {
    if (_navigated || !mounted) return;
    _navigated = true;

    if (!session.isAuthenticated) {
      context.go('/auth/phone');
      return;
    }

    final lock = ref.read(localLockServiceProvider);
    final hasPin = await lock.hasPin();
    final shouldLock = await lock.shouldLock();

    if (!mounted) return;
    if (!hasPin) {
      context.go('/lock/setup');
      return;
    }
    if (shouldLock || session.locked) {
      ref.read(currentSessionProvider.notifier).setLocked(true);
      context.go('/lock');
      return;
    }
    context.go('/app/home');
  }
}
