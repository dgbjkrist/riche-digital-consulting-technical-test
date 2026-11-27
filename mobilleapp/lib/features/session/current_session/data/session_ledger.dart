import 'package:flutter/foundation.dart';

import '../../../../core/local/app_database.dart';
import '../../shared/data/session_store.dart';
import '../../shared/domain/session_manager.dart';
import '../../shared/domain/signed_in_session.dart';

class SessionLedger extends ChangeNotifier implements SessionManager {
  SessionLedger({required SessionStore store, required AppDatabase database})
    : _store = store,
      _database = database;

  final SessionStore _store;
  final AppDatabase _database;

  SignedInSession? _current;
  bool ready = false;

  @override
  SignedInSession? get current => _current;

  @override
  Future<void> restore() async {
    _current = await _store.readSession();
    ready = true;
    notifyListeners();
  }

  @override
  Future<void> adopt(SignedInSession session) async {
    _current = session;
    await _store.saveSession(session);
    await _store.touchActivity();
    ready = true;
    notifyListeners();
  }

  @override
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
  }) async {
    final current = _current;
    if (current == null) return;
    _current = current.copyWithTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
    );
    await _store.saveSession(_current!);
    notifyListeners();
  }

  @override
  Future<void> close({bool clearLocalAccountData = true}) async {
    await _store.clearSession();
    await _store.clearPin();
    await _store.clearPinFailedAttempts();
    await _store.clearFcmToken();
    await _store.clearCachedBalance();
    if (clearLocalAccountData) {
      await _database.clearAccountData(keepUnresolvedIntents: true);
    }
    _current = null;
    ready = true;
    notifyListeners();
  }
}
