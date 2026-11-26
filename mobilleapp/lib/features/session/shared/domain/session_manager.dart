import 'signed_in_session.dart';

abstract class SessionManager {
  SignedInSession? get current;
  Future<void> restore();
  Future<void> adopt(SignedInSession session);
  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresIn,
  });
  Future<void> close({bool clearLocalAccountData = true});
}
