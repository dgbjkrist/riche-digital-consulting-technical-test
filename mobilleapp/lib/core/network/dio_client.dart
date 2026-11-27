import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'access_credentials.dart';

typedef CredentialPersistence = Future<void> Function({
  required String accessToken,
  required String refreshToken,
  required int expiresIn,
});

/// Dio with Bearer injection and single-flight refresh on 401.
///
/// Important: [baseUrl] must end with `/` and request paths must be relative
/// (no leading `/`). Otherwise Dio resolves
/// `http://host/api/v1` + `/auth/...` → `http://host/auth/...` (drops `/api/v1`).
class DioClient {
  DioClient({
    required this.credentials,
    required this.onCredentialsChanged,
    Dio? dio,
    this.refreshPath = 'auth/refresh',
  }) : dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: normalizeApiBaseUrl(AppConfig.current.apiBaseUrl),
               connectTimeout: const Duration(seconds: 15),
               // 45s so SLOW_30S is observable instead of a client timeout.
               receiveTimeout: Duration(
                 seconds: AppConfig.current.enableSimulationLab ? 45 : 20,
               ),
               headers: {'Content-Type': 'application/json'},
             ),
           ) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = credentials.accessToken;
          if (token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          // ignore: avoid_print
          print('HTTP → ${options.method} ${options.uri}');
          handler.next(options);
        },
        onError: (error, handler) async {
          // ignore: avoid_print
          print(
            'HTTP ✗ ${error.response?.statusCode} ${error.requestOptions.uri}',
          );
          if (error.response?.statusCode != 401 ||
              error.requestOptions.extra['retried'] == true) {
            return handler.next(error);
          }
          try {
            await _refreshOnce();
            final req = error.requestOptions;
            req.headers['Authorization'] = 'Bearer ${credentials.accessToken}';
            req.extra['retried'] = true;
            final response = await this.dio.fetch(req);
            return handler.resolve(response);
          } catch (_) {
            return handler.next(error);
          }
        },
      ),
    );
  }

  final Dio dio;
  final AccessCredentials credentials;
  final CredentialPersistence onCredentialsChanged;
  final String refreshPath;

  Future<void>? _refreshInFlight;

  Future<void> _refreshOnce() {
    return _refreshInFlight ??= _doRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<void> _doRefresh() async {
    if (!credentials.hasRefresh) {
      throw StateError('No refresh token');
    }
    final bare = Dio(
      BaseOptions(
        baseUrl: normalizeApiBaseUrl(AppConfig.current.apiBaseUrl),
        headers: {'Content-Type': 'application/json'},
      ),
    );
    final response = await bare.post<Map<String, dynamic>>(
      refreshPath,
      data: {'refreshToken': credentials.refreshToken},
    );
    final data = response.data ?? const {};
    final access = data['accessToken'] as String?;
    final refresh = data['refreshToken'] as String?;
    final expiresIn = data['expiresIn'] as int? ?? 300;
    if (access == null || refresh == null) {
      throw StateError('Refresh response incomplete');
    }
    credentials.apply(access: access, refresh: refresh);
    await onCredentialsChanged(
      accessToken: access,
      refreshToken: refresh,
      expiresIn: expiresIn,
    );
  }
}

String normalizeApiBaseUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed.endsWith('/') ? trimmed : '$trimmed/';
}
