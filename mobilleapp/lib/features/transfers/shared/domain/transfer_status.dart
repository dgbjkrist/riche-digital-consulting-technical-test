/// Client + server transfer lifecycle.
///
/// Client-only: [queued], [submitting], [unknown].
/// Server: [pending], [processing], [completed], [failed], [cancelled].
/// UI maps [completed] → "Payé" (brief's PAID).
enum TransferStatus {
  queued,
  submitting,
  unknown,
  pending,
  processing,
  completed,
  failed,
  cancelled;

  static TransferStatus fromWire(String value) {
    final normalized = value.trim().toUpperCase();
    return switch (normalized) {
      'QUEUED' => TransferStatus.queued,
      'SUBMITTING' => TransferStatus.submitting,
      'UNKNOWN' => TransferStatus.unknown,
      'PENDING' => TransferStatus.pending,
      'PROCESSING' => TransferStatus.processing,
      'COMPLETED' || 'PAID' => TransferStatus.completed,
      'FAILED' => TransferStatus.failed,
      'CANCELLED' || 'CANCELED' => TransferStatus.cancelled,
      _ => TransferStatus.unknown,
    };
  }

  String get wireValue => name.toUpperCase();

  String get labelFr => switch (this) {
    TransferStatus.queued => 'File d\'attente',
    TransferStatus.submitting => 'Envoi en cours',
    TransferStatus.unknown => 'Statut inconnu',
    TransferStatus.pending => 'En attente',
    TransferStatus.processing => 'Traitement',
    TransferStatus.completed => 'Payé',
    TransferStatus.failed => 'Échoué',
    TransferStatus.cancelled => 'Annulé',
  };

  bool get isClientOnly =>
      this == TransferStatus.queued ||
      this == TransferStatus.submitting ||
      this == TransferStatus.unknown;

  bool get isTerminal =>
      this == TransferStatus.completed ||
      this == TransferStatus.failed ||
      this == TransferStatus.cancelled;

  bool get needsSync =>
      this == TransferStatus.queued ||
      this == TransferStatus.submitting ||
      this == TransferStatus.unknown;
}
