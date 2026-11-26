import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../session/shared/data/session_store.dart';

class LocalLockService {
  LocalLockService(this._store);

  final SessionStore _store;

  static const inactivity = Duration(minutes: 30);

  Future<bool> hasPin() async => (await _store.readPinHash()) != null;

  Future<void> setPin(String pin) async {
    await _store.savePinHash(_hash(pin));
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _store.readPinHash();
    if (stored == null) return false;
    return stored == _hash(pin);
  }

  Future<void> touch() => _store.touchActivity();

  Future<bool> shouldLock() async {
    final last = await _store.readLastActive();
    if (last == null) return false;
    return DateTime.now().difference(last) >= inactivity;
  }

  String _hash(String pin) => sha256.convert(utf8.encode(pin)).toString();
}
