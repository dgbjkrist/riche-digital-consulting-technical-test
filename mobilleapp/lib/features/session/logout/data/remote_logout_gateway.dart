import 'package:dio/dio.dart';

import '../domain/logout_remote.dart';

class RemoteLogoutGateway implements LogoutRemote {
  RemoteLogoutGateway(this._dio);

  final Dio _dio;

  @override
  Future<void> logout() async {
    await _dio.post('auth/logout');
  }
}
