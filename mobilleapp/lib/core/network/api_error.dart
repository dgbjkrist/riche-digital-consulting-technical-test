import 'package:dio/dio.dart';

/// Short user-facing message from Dio / network failures.
String friendlyApiError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    String? serverMessage;
    if (data is Map && data['message'] != null) {
      serverMessage = '${data['message']}';
    }
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'Délai dépassé. Vérifiez votre connexion.',
      DioExceptionType.connectionError =>
        'Impossible de joindre le serveur (${error.requestOptions.uri.host}).',
      DioExceptionType.badResponse =>
        serverMessage ??
            'Erreur serveur${status != null ? ' ($status)' : ''} '
                'sur ${error.requestOptions.uri.path}.',
      _ => serverMessage ?? 'Erreur réseau.',
    };
  }
  return '$error';
}
