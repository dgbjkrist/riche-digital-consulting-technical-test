import 'package:dio/dio.dart';

import '../domain/push_device_registry.dart';

class RemotePushDeviceRegistry implements PushDeviceRegistry {
  RemotePushDeviceRegistry(this._dio);

  final Dio _dio;

  @override
  Future<void> register({
    required String token,
    String? deviceId,
    String? platform,
  }) async {
    await _dio.post(
      'notifications/devices/register',
      data: <String, dynamic>{
        'token': token,
        if (deviceId != null) 'deviceId': deviceId,
        if (platform != null) 'platform': platform,
      },
    );
  }

  @override
  Future<void> unregister(String registryId) async {
    await _dio.delete('notifications/devices/$registryId');
  }
}
