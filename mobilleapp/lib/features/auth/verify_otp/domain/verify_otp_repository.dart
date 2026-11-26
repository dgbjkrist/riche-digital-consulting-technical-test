import '../../../session/shared/domain/signed_in_session.dart';

abstract class VerifyOtpRepository {
  Future<SignedInSession> verifyOtp({
    required String phoneNumber,
    required String code,
    String? deviceId,
  });
}
