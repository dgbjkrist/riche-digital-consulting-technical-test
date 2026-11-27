import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../domain/signed_in_session.dart';

/// Tokens + PIN hash live in secure storage. Never put OTP here.
class SessionStore {
  SessionStore(this._secure);

  final FlutterSecureStorage _secure;

  static const _accessKey = 'wallet_access_token';
  static const _refreshKey = 'wallet_refresh_token';
  static const _userIdKey = 'wallet_user_id';
  static const _phoneKey = 'wallet_phone';
  static const _displayNameKey = 'wallet_display_name';
  static const _expiresInKey = 'wallet_expires_in';
  static const _pinHashKey = 'wallet_pin_hash';
  static const _pinAttemptsKey = 'wallet_pin_failed_attempts';
  static const _lastActiveKey = 'wallet_last_active_at';
  static const _fcmTokenKey = 'wallet_fcm_token';
  static const _deviceIdKey = 'wallet_device_id';
  static const _balanceKey = 'wallet_cached_balance';
  static const _balanceCurrencyKey = 'wallet_cached_currency';
  static const _balanceAtKey = 'wallet_cached_balance_at';

  static Future<SessionStore> open() async {
    return SessionStore(const FlutterSecureStorage());
  }

  Future<SignedInSession?> readSession() async {
    final access = await _secure.read(key: _accessKey);
    final refresh = await _secure.read(key: _refreshKey);
    final userId = await _secure.read(key: _userIdKey);
    final phone = await _secure.read(key: _phoneKey);
    if (access == null || refresh == null || userId == null || phone == null) {
      return null;
    }
    final expiresRaw = await _secure.read(key: _expiresInKey);
    final displayName = await _secure.read(key: _displayNameKey);
    return SignedInSession(
      userId: userId,
      phoneNumber: phone,
      accessToken: access,
      refreshToken: refresh,
      expiresIn: int.tryParse(expiresRaw ?? '') ?? 300,
      displayName: displayName,
    );
  }

  Future<void> saveSession(SignedInSession session) async {
    await Future.wait([
      _secure.write(key: _accessKey, value: session.accessToken),
      _secure.write(key: _refreshKey, value: session.refreshToken),
      _secure.write(key: _userIdKey, value: session.userId),
      _secure.write(key: _phoneKey, value: session.phoneNumber),
      _secure.write(key: _expiresInKey, value: '${session.expiresIn}'),
      if (session.displayName != null)
        _secure.write(key: _displayNameKey, value: session.displayName),
    ]);
  }

  Future<void> clearSession() async {
    await Future.wait([
      _secure.delete(key: _accessKey),
      _secure.delete(key: _refreshKey),
      _secure.delete(key: _userIdKey),
      _secure.delete(key: _phoneKey),
      _secure.delete(key: _displayNameKey),
      _secure.delete(key: _expiresInKey),
    ]);
  }

  Future<void> savePinHash(String hash) =>
      _secure.write(key: _pinHashKey, value: hash);

  Future<String?> readPinHash() => _secure.read(key: _pinHashKey);

  Future<void> clearPin() => _secure.delete(key: _pinHashKey);

  Future<int> readPinFailedAttempts() async {
    final raw = await _secure.read(key: _pinAttemptsKey);
    return int.tryParse(raw ?? '') ?? 0;
  }

  Future<void> savePinFailedAttempts(int count) =>
      _secure.write(key: _pinAttemptsKey, value: '$count');

  Future<void> clearPinFailedAttempts() =>
      _secure.delete(key: _pinAttemptsKey);

  Future<void> touchActivity() => _secure.write(
    key: _lastActiveKey,
    value: DateTime.now().toIso8601String(),
  );

  Future<DateTime?> readLastActive() async {
    final raw = await _secure.read(key: _lastActiveKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveFcmToken(String token) =>
      _secure.write(key: _fcmTokenKey, value: token);

  Future<String?> readFcmToken() => _secure.read(key: _fcmTokenKey);

  Future<void> clearFcmToken() => _secure.delete(key: _fcmTokenKey);

  Future<String> deviceId() async {
    final existing = await _secure.read(key: _deviceIdKey);
    // Prefer a real UUID (API accepts any string, but UUID is stable & valid).
    if (existing != null && existing.isNotEmpty) {
      final uuidLike = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      );
      if (uuidLike.hasMatch(existing)) return existing;
    }
    final created = const Uuid().v4();
    await _secure.write(key: _deviceIdKey, value: created);
    return created;
  }

  Future<void> saveCachedBalance({
    required int balance,
    required String currency,
  }) async {
    await Future.wait([
      _secure.write(key: _balanceKey, value: '$balance'),
      _secure.write(key: _balanceCurrencyKey, value: currency),
      _secure.write(
        key: _balanceAtKey,
        value: DateTime.now().toIso8601String(),
      ),
    ]);
  }

  Future<({int balance, String currency, DateTime? at})?>
  readCachedBalance() async {
    final raw = await _secure.read(key: _balanceKey);
    if (raw == null) return null;
    final balance = int.tryParse(raw);
    if (balance == null) return null;
    final currency = await _secure.read(key: _balanceCurrencyKey) ?? 'XOF';
    final atRaw = await _secure.read(key: _balanceAtKey);
    return (
      balance: balance,
      currency: currency,
      at: atRaw == null ? null : DateTime.tryParse(atRaw),
    );
  }

  Future<void> clearCachedBalance() async {
    await Future.wait([
      _secure.delete(key: _balanceKey),
      _secure.delete(key: _balanceCurrencyKey),
      _secure.delete(key: _balanceAtKey),
    ]);
  }

  /// Kept for reference — lock timeout lives in [LocalLockService.inactivity].
  static const inactivitySeconds = 10;
}
