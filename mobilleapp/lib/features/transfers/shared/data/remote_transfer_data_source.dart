import 'package:dio/dio.dart';

import '../../../../core/network/api_error.dart';
import 'transfer_dto.dart';

class RemoteTransferDataSource {
  RemoteTransferDataSource(this._dio);

  final Dio _dio;

  /// Creates a transfer. Client errors (4xx) are returned as [ApiException]
  /// without throwing [DioException] (avoids debug breakpoints on badResponse).
  Future<({TransferDto? dto, ApiException? error})> create({
    required String idempotencyKey,
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'transfers',
      data: {
        'recipientPhone': recipientPhone,
        'amount': amount,
        'currency': currency,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
      // Accept 4xx as Response so Dio does not throw DioException.badResponse.
      options: apiOptions(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final code = response.statusCode ?? 0;
    if (code >= 400) {
      return (dto: null, error: ApiException.fromResponse(response));
    }
    return (dto: TransferDto.fromJson(response.data ?? const {}), error: null);
  }

  Future<List<TransferDto>> list() async {
    final response = await _dio.get<List<dynamic>>('transfers');
    final raw = response.data ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(TransferDto.fromJson)
        .toList();
  }

  Future<TransferDto> getOne(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('transfers/$id');
    return TransferDto.fromJson(response.data ?? const {});
  }

  Future<({String id, String status, String updatedAt})> getStatus(
    String id,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'transfers/$id/status',
    );
    final data = response.data ?? const {};
    return (
      id: data['id'] as String? ?? id,
      status: data['status'] as String? ?? 'UNKNOWN',
      updatedAt:
          data['updatedAt'] as String? ?? DateTime.now().toIso8601String(),
    );
  }

  Future<List<TransferDto>> syncPush(
    List<Map<String, dynamic>> transfers,
  ) async {
    final response = await _dio.post<Map<String, dynamic>>(
      'sync/transfers',
      data: {'transfers': transfers},
    );
    final items = (response.data?['items'] as List<dynamic>?) ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(TransferDto.fromJson)
        .toList();
  }

  Future<List<TransferDto>> changesSince(DateTime? since) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'sync/changes',
      queryParameters: {
        if (since != null) 'since': since.toUtc().toIso8601String(),
      },
    );
    final items =
        (response.data?['transfers'] as List<dynamic>?) ??
        (response.data?['items'] as List<dynamic>?) ??
        const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(TransferDto.fromJson)
        .toList();
  }
}
