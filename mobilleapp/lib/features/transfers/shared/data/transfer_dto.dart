import '../domain/transfer.dart';
import '../domain/transfer_status.dart';

class TransferDto {
  const TransferDto({
    required this.id,
    required this.status,
    required this.amount,
    required this.currency,
    required this.recipientPhone,
    required this.idempotencyKey,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.completedAt,
  });

  final String id;
  final String status;
  final int amount;
  final String currency;
  final String recipientPhone;
  final String? description;
  final String idempotencyKey;
  final String createdAt;
  final String updatedAt;
  final String? completedAt;

  factory TransferDto.fromJson(Map<String, dynamic> json) {
    return TransferDto(
      id: json['id'] as String,
      status: json['status'] as String,
      amount: json['amount'] as int,
      currency: json['currency'] as String? ?? 'XOF',
      recipientPhone: json['recipientPhone'] as String,
      description: json['description'] as String?,
      idempotencyKey: json['idempotencyKey'] as String? ?? '',
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
      completedAt: json['completedAt'] as String?,
    );
  }

  Transfer toDomain({String? localId}) {
    return Transfer(
      id: localId ?? id,
      remoteId: id,
      idempotencyKey: idempotencyKey,
      recipientPhone: recipientPhone,
      amount: amount,
      currency: currency,
      description: description,
      status: TransferStatus.fromWire(status),
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
      completedAt: completedAt == null ? null : DateTime.tryParse(completedAt!),
    );
  }
}
