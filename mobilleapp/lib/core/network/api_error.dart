import 'package:dio/dio.dart';

/// App-level API failure (not a DioException — avoids debug "Break on all
/// exceptions" pausing inside the Dio package for expected 4xx).
class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromResponse(Response<dynamic> response) {
    return ApiException(
      statusCode: response.statusCode,
      message:
          _extractServerMessage(response.data) ??
          (response.statusCode == 400
              ? 'Requête invalide. Vérifiez le numéro et le montant.'
              : 'Erreur serveur (${response.statusCode}).'),
    );
  }

  factory ApiException.fromDio(DioException error) {
    return ApiException(
      statusCode: error.response?.statusCode,
      message: friendlyApiError(error),
    );
  }

  @override
  String toString() => message;
}

/// Short user-facing message from Dio / network failures.
String friendlyApiError(Object error) {
  if (error is ApiException) {
    return error.message;
  }
  if (error is DioException) {
    final status = error.response?.statusCode;
    final serverMessage = _extractServerMessage(error.response?.data);
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout =>
        'Délai dépassé. Vérifiez votre connexion.',
      DioExceptionType.connectionError =>
        'Impossible de joindre le serveur (${error.requestOptions.uri.host}).',
      DioExceptionType.badResponse =>
        serverMessage ??
            (status == 400
                ? 'Requête invalide. Vérifiez le numéro et le montant.'
                : 'Erreur serveur${status != null ? ' ($status)' : ''}.'),
      _ => serverMessage ?? 'Erreur réseau.',
    };
  }
  if (error is ArgumentError) {
    return error.message?.toString() ?? 'Données invalides';
  }
  return error.toString();
}

String? _extractServerMessage(Object? data) {
  if (data is! Map) return null;
  final message = data['message'];
  if (message is List) {
    final parts = message.map((e) => '$e').where((e) => e.isNotEmpty);
    if (parts.isEmpty) return null;
    return parts.join('\n');
  }
  if (message != null) {
    final text = '$message'.trim();
    return text.isEmpty ? null : text;
  }
  return null;
}

/// Treats HTTP 4xx as a normal [Response] so Dio does not throw
/// [DioException.badResponse] (which pauses the debugger when
/// "Break on all exceptions" is enabled).
Options apiOptions({
  Map<String, dynamic>? headers,
  bool acceptClientErrors = true,
}) {
  return Options(
    headers: headers,
    validateStatus: acceptClientErrors
        ? (status) => status != null && status < 500
        : null,
  );
}

/// Throws [ApiException] when the response is a client/server error body.
void ensureSuccess(Response<dynamic> response) {
  final code = response.statusCode ?? 0;
  if (code >= 400) {
    throw ApiException.fromResponse(response);
  }
}
