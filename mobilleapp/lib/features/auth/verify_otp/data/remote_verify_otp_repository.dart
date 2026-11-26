import 'package:dio/dio.dart';

import '../../../session/shared/domain/signed_in_session.dart';
import '../domain/verify_otp_repository.dart';

class RemoteVerifyOtpRepository implements VerifyOtpRepository {
  RemoteVerifyOtpRepository(this._dio);

  final Dio _dio;

  @override
  Future<SignedInSession> verifyOtp({
    required String phoneNumber,
    required String code,
    String? deviceId,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'auth/otp/verify',
      data: {
        'phoneNumber': phoneNumber,
        'code': code,
        if (deviceId != null) 'deviceId': deviceId,
      },
    );
    final data = response.data ?? const {};
    final user = data['user'] as Map<String, dynamic>? ?? const {};
    return SignedInSession(
      userId: user['id'] as String? ?? '',
      phoneNumber: user['phoneNumber'] as String? ?? phoneNumber,
      accessToken: data['accessToken'] as String? ?? '',
      refreshToken: data['refreshToken'] as String? ?? '',
      expiresIn: data['expiresIn'] as int? ?? 300,
      displayName: user['displayName'] as String?,
    );
  }
}
