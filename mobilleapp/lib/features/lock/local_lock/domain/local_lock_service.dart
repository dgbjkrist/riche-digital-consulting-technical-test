import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../session/shared/data/session_store.dart';

enum PinVerifyStatus { success, failed, lockedOut }

class PinVerifyResult {
  const PinVerifyResult({
    required this.status,
    required this.failedAttempts,
    required this.remainingAttempts,
  });

  final PinVerifyStatus status;
  final int failedAttempts;
  final int remainingAttempts;

  bool get isSuccess => status == PinVerifyStatus.success;
  bool get isLockedOut => status == PinVerifyStatus.lockedOut;
}

class LocalLockService {
  LocalLockService(this._store);

  final SessionStore _store;

  /// After this duration in background (or since last activity stamp),
  /// the app must ask for PIN / biometrics again.
  static const inactivity = Duration(seconds: 10);

  /// Wrong PIN attempts before local session wipe + forced OTP re-login.
  static const maxPinAttempts = 5;

  Future<bool> hasPin() async => (await _store.readPinHash()) != null;

  Future<void> setPin(String pin) async {
    await _store.savePinHash(_hash(pin));
    await _store.clearPinFailedAttempts();
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _store.readPinHash();
    if (stored == null) return false;
    return stored == _hash(pin);
  }

  Future<int> failedAttempts() => _store.readPinFailedAttempts();

  Future<int> remainingAttempts() async {
    final failed = await failedAttempts();
    final left = maxPinAttempts - failed;
    return left < 0 ? 0 : left;
  }

  /// Verifies PIN and enforces the attempt budget.
  /// On [PinVerifyStatus.lockedOut], the caller must logout / force OTP.
  Future<PinVerifyResult> verifyPinWithPolicy(String pin) async {
    final ok = await verifyPin(pin);
    if (ok) {
      await _store.clearPinFailedAttempts();
      return const PinVerifyResult(
        status: PinVerifyStatus.success,
        failedAttempts: 0,
        remainingAttempts: maxPinAttempts,
      );
    }

    final failed = (await _store.readPinFailedAttempts()) + 1;
    await _store.savePinFailedAttempts(failed);
    final remaining = maxPinAttempts - failed;
    if (failed >= maxPinAttempts) {
      return PinVerifyResult(
        status: PinVerifyStatus.lockedOut,
        failedAttempts: failed,
        remainingAttempts: 0,
      );
    }
    return PinVerifyResult(
      status: PinVerifyStatus.failed,
      failedAttempts: failed,
      remainingAttempts: remaining < 0 ? 0 : remaining,
    );
  }

  Future<void> touch() => _store.touchActivity();

  /// Stamp the moment the app leaves the foreground (pause / kill path).
  Future<void> markBackgrounded() => _store.touchActivity();

  Future<bool> shouldLock() async {
    final last = await _store.readLastActive();
    if (last == null) return true;
    return DateTime.now().difference(last) >= inactivity;
  }

  String _hash(String pin) => sha256.convert(utf8.encode(pin)).toString();
}
