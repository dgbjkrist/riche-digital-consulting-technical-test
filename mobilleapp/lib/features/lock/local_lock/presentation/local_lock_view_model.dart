import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';

class LocalLockState {
  const LocalLockState({this.hasPin = false, this.busy = false, this.error});

  final bool hasPin;
  final bool busy;
  final String? error;

  LocalLockState copyWith({
    bool? hasPin,
    bool? busy,
    String? error,
    bool clearError = false,
  }) {
    return LocalLockState(
      hasPin: hasPin ?? this.hasPin,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class LocalLockViewModel extends Notifier<LocalLockState> {
  final _auth = LocalAuthentication();

  @override
  LocalLockState build() {
    Future.microtask(_refresh);
    return const LocalLockState();
  }

  Future<void> _refresh() async {
    final hasPin = await ref.read(localLockServiceProvider).hasPin();
    state = state.copyWith(hasPin: hasPin);
  }

  Future<bool> setPin(String pin) async {
    if (pin.length < 4) {
      state = state.copyWith(error: 'PIN trop court (4 chiffres min.)');
      return false;
    }
    await ref.read(localLockServiceProvider).setPin(pin);
    await ref.read(localLockServiceProvider).touch();
    ref.read(currentSessionProvider.notifier).setLocked(false);
    state = state.copyWith(hasPin: true, clearError: true);
    return true;
  }

  Future<bool> unlockWithPin(String pin) async {
    state = state.copyWith(busy: true, clearError: true);
    final ok = await ref.read(localLockServiceProvider).verifyPin(pin);
    if (!ok) {
      state = state.copyWith(busy: false, error: 'PIN incorrect');
      return false;
    }
    await ref.read(localLockServiceProvider).touch();
    ref.read(currentSessionProvider.notifier).setLocked(false);
    state = state.copyWith(busy: false);
    return true;
  }

  Future<bool> unlockWithBiometrics() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Déverrouiller WalletApp',
      );
      if (!ok) return false;
      await ref.read(localLockServiceProvider).touch();
      ref.read(currentSessionProvider.notifier).setLocked(false);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> confirmForTransfer({String? pin}) async {
    if (pin != null) {
      return unlockWithPin(pin);
    }
    return unlockWithBiometrics();
  }

  Future<void> checkInactivity() async {
    final should = await ref.read(localLockServiceProvider).shouldLock();
    if (should) {
      ref.read(currentSessionProvider.notifier).setLocked(true);
    }
  }
}

final localLockProvider = NotifierProvider<LocalLockViewModel, LocalLockState>(
  LocalLockViewModel.new,
);
