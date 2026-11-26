import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ports.dart';
import '../../shared/domain/signed_in_session.dart';
import '../data/session_ledger.dart';

class CurrentSessionState {
  const CurrentSessionState({
    this.session,
    this.ready = false,
    this.locked = false,
  });

  final SignedInSession? session;
  final bool ready;
  final bool locked;

  bool get isAuthenticated => session != null;

  CurrentSessionState copyWith({
    SignedInSession? session,
    bool? ready,
    bool? locked,
    bool clearSession = false,
  }) {
    return CurrentSessionState(
      session: clearSession ? null : (session ?? this.session),
      ready: ready ?? this.ready,
      locked: locked ?? this.locked,
    );
  }
}

class CurrentSessionViewModel extends Notifier<CurrentSessionState> {
  @override
  CurrentSessionState build() {
    final manager = ref.watch(sessionManagerProvider);
    final ledger = manager is SessionLedger ? manager : null;

    void pull() {
      state = state.copyWith(
        session: manager.current,
        clearSession: manager.current == null,
        ready: ledger?.ready ?? true,
      );
    }

    ledger?.addListener(pull);
    ref.onDispose(() => ledger?.removeListener(pull));
    Future.microtask(manager.restore);
    return CurrentSessionState(
      session: manager.current,
      ready: ledger?.ready ?? false,
    );
  }

  void setLocked(bool locked) {
    state = state.copyWith(locked: locked);
  }

  Future<void> logout() async {
    try {
      // Best-effort: logout endpoint is called from ProfileView.
    } catch (_) {}
    await ref.read(sessionManagerProvider).close(clearLocalAccountData: true);
  }
}

final currentSessionProvider =
    NotifierProvider<CurrentSessionViewModel, CurrentSessionState>(
      CurrentSessionViewModel.new,
    );
