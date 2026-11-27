import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../../router/app_router.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import 'local_lock_view_model.dart';

/// Locks the session when the app returns from background / process death
/// after [LocalLockService.inactivity] (10s).
class AppLifecycleLockHost extends ConsumerStatefulWidget {
  const AppLifecycleLockHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLifecycleLockHost> createState() =>
      _AppLifecycleLockHostState();
}

class _AppLifecycleLockHostState extends ConsumerState<AppLifecycleLockHost>
    with WidgetsBindingObserver {
  var _backgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _onLeaveForeground();
      case AppLifecycleState.resumed:
        _onResume();
    }
  }

  void _onLeaveForeground() {
    if (_backgrounded) return;
    _backgrounded = true;
    final session = ref.read(currentSessionProvider);
    if (!session.isAuthenticated || session.locked) return;
    // Persist background timestamp (survives process kill).
    ref.read(localLockServiceProvider).markBackgrounded();
  }

  Future<void> _onResume() async {
    _backgrounded = false;
    final session = ref.read(currentSessionProvider);
    if (!session.isAuthenticated || !session.ready) return;

    final lock = ref.read(localLockServiceProvider);
    final hasPin = await lock.hasPin();
    if (!hasPin) return;

    await ref.read(localLockProvider.notifier).checkInactivity();
    if (!mounted) return;

    final locked = ref.read(currentSessionProvider).locked;
    if (!locked) return;

    final router = ref.read(routerProvider);
    final path = router.state.uri.path;
    if (path.startsWith('/lock')) return;
    router.go('/lock');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
