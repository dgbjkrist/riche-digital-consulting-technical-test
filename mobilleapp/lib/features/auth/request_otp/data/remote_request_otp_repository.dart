import 'package:dio/dio.dart';

import '../domain/request_otp_repository.dart';

class RemoteRequestOtpRepository implements RequestOtpRepository {
  RemoteRequestOtpRepository(this._dio);

  final Dio _dio;

  @override
  Future<OtpChallenge> requestOtp(String phoneNumber) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'auth/otp/request',
      data: {'phoneNumber': phoneNumber},
    );
    final data = response.data ?? const {};
    return OtpChallenge(
      message: data['message'] as String? ?? 'OTP sent',
      expiresIn: data['expiresIn'] as int? ?? 180,
      devCode: data['devCode'] as String?,
    );
  }
}
