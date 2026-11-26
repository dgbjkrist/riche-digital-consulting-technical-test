import 'transfer_status.dart';

class Transfer {
  const Transfer({
    required this.id,
    required this.idempotencyKey,
    required this.recipientPhone,
    required this.amount,
    required this.currency,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.description,
    this.completedAt,
  });

  final String id;
  final String idempotencyKey;
  final String? remoteId;
  final String recipientPhone;
  final int amount;
  final String currency;
  final String? description;
  final TransferStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  bool get isOfficiallyPaid => status == TransferStatus.completed;

  String get amountLabel {
    final formatted = amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
    return '$formatted $currency';
  }

  Transfer copyWith({
    String? id,
    String? idempotencyKey,
    String? remoteId,
    String? recipientPhone,
    int? amount,
    String? currency,
    String? description,
    TransferStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return Transfer(
      id: id ?? this.id,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      remoteId: remoteId ?? this.remoteId,
      recipientPhone: recipientPhone ?? this.recipientPhone,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
