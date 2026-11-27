import 'request_otp_repository.dart';

class RequestOtpUseCase {
  RequestOtpUseCase(this._repository);

  final RequestOtpRepository _repository;

  Future<OtpChallenge> call(String phoneNumber) =>
      _repository.requestOtp(phoneNumber);
}
