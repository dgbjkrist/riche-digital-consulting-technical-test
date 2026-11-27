import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../app/ports.dart';
import '../../../session/current_session/presentation/current_session_view_model.dart';
import '../domain/local_lock_service.dart';

enum UnlockOutcome { success, failed, lockedOut }

class LocalLockState {
  const LocalLockState({
    this.hasPin = false,
    this.busy = false,
    this.error,
    this.remainingAttempts = LocalLockService.maxPinAttempts,
    this.forceReauth = false,
  });

  final bool hasPin;
  final bool busy;
  final String? error;
  final int remainingAttempts;
  final bool forceReauth;

  LocalLockState copyWith({
    bool? hasPin,
    bool? busy,
    String? error,
    bool clearError = false,
    int? remainingAttempts,
    bool? forceReauth,
  }) {
    return LocalLockState(
      hasPin: hasPin ?? this.hasPin,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      remainingAttempts: remainingAttempts ?? this.remainingAttempts,
      forceReauth: forceReauth ?? this.forceReauth,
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
    final lock = ref.read(localLockServiceProvider);
    final hasPin = await lock.hasPin();
    final remaining = await lock.remainingAttempts();
    state = state.copyWith(hasPin: hasPin, remainingAttempts: remaining);
  }

  Future<bool> setPin(String pin) async {
    if (pin.length < 4) {
      state = state.copyWith(error: 'PIN trop court (4 chiffres min.)');
      return false;
    }
    await ref.read(localLockServiceProvider).setPin(pin);
    await ref.read(localLockServiceProvider).touch();
    ref.read(currentSessionProvider.notifier).setLocked(false);
    state = state.copyWith(
      hasPin: true,
      clearError: true,
      remainingAttempts: LocalLockService.maxPinAttempts,
      forceReauth: false,
    );
    return true;
  }

  Future<UnlockOutcome> unlockWithPin(String pin) async {
    state = state.copyWith(busy: true, clearError: true);
    final result = await ref
        .read(localLockServiceProvider)
        .verifyPinWithPolicy(pin);

    if (result.isSuccess) {
      await ref.read(localLockServiceProvider).touch();
      ref.read(currentSessionProvider.notifier).setLocked(false);
      state = state.copyWith(
        busy: false,
        remainingAttempts: LocalLockService.maxPinAttempts,
        forceReauth: false,
      );
      return UnlockOutcome.success;
    }

    if (result.isLockedOut) {
      await ref.read(currentSessionProvider.notifier).logout();
      state = state.copyWith(
        busy: false,
        forceReauth: true,
        remainingAttempts: 0,
        error:
            'Trop de tentatives PIN (${LocalLockService.maxPinAttempts}). '
            'Compte verrouillé — reconnectez-vous avec votre numéro.',
      );
      return UnlockOutcome.lockedOut;
    }

    state = state.copyWith(
      busy: false,
      remainingAttempts: result.remainingAttempts,
      error:
          'PIN incorrect. '
          '${result.remainingAttempts} tentative'
          '${result.remainingAttempts > 1 ? 's' : ''} restante'
          '${result.remainingAttempts > 1 ? 's' : ''}.',
    );
    return UnlockOutcome.failed;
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

  Future<UnlockOutcome> confirmForTransfer({String? pin}) async {
    if (pin != null) {
      return unlockWithPin(pin);
    }
    final ok = await unlockWithBiometrics();
    return ok ? UnlockOutcome.success : UnlockOutcome.failed;
  }

  Future<void> checkInactivity() async {
    final lock = ref.read(localLockServiceProvider);
    if (!await lock.hasPin()) return;
    final should = await lock.shouldLock();
    if (should) {
      ref.read(currentSessionProvider.notifier).setLocked(true);
    }
  }
}

final localLockProvider = NotifierProvider<LocalLockViewModel, LocalLockState>(
  LocalLockViewModel.new,
);
