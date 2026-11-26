class OtpChallenge {
  const OtpChallenge({
    required this.message,
    required this.expiresIn,
    this.devCode,
  });

  final String message;
  final int expiresIn;
  final String? devCode;
}

abstract class RequestOtpRepository {
  Future<OtpChallenge> requestOtp(String phoneNumber);
}
