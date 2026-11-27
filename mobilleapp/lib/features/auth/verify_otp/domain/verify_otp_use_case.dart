import '../../../session/shared/domain/session_manager.dart';
import '../../../session/shared/domain/signed_in_session.dart';
import 'verify_otp_repository.dart';

class VerifyOtpUseCase {
  VerifyOtpUseCase({
    required VerifyOtpRepository repository,
    required SessionManager sessionManager,
  }) : _repository = repository,
       _sessionManager = sessionManager;

  final VerifyOtpRepository _repository;
  final SessionManager _sessionManager;

  Future<SignedInSession> call({
    required String phoneNumber,
    required String code,
    String? deviceId,
  }) async {
    final session = await _repository.verifyOtp(
      phoneNumber: phoneNumber,
      code: code,
      deviceId: deviceId,
    );
    await _sessionManager.adopt(session);
    return session;
  }
}
