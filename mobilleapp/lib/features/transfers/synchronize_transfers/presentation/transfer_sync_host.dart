import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

/// Starts TransferSyncService when the user is authenticated.
class TransferSyncHost extends ConsumerStatefulWidget {
  const TransferSyncHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TransferSyncHost> createState() => _TransferSyncHostState();
}

class _TransferSyncHostState extends ConsumerState<TransferSyncHost> {
  var _started = false;

  @override
  Widget build(BuildContext context) {
    final authed = ref.watch(
      currentSessionProvider.select((s) => s.isAuthenticated),
    );
    if (authed && !_started) {
      _started = true;
      Future.microtask(() async {
        await ref.read(transferSyncServiceProvider).start();
      });
    }
    return widget.child;
  }
}
