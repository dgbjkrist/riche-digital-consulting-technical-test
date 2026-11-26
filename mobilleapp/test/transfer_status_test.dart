import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_status.dart';

void main() {
  test('maps COMPLETED to completed (UI: Payé)', () {
    expect(TransferStatus.fromWire('COMPLETED'), TransferStatus.completed);
    expect(TransferStatus.fromWire('PAID'), TransferStatus.completed);
    expect(TransferStatus.completed.labelFr, 'Payé');
  });

  test('client-only statuses are never completed', () {
    expect(TransferStatus.queued.isClientOnly, isTrue);
    expect(TransferStatus.submitting.isClientOnly, isTrue);
    expect(TransferStatus.unknown.isClientOnly, isTrue);
    expect(TransferStatus.queued.isOfficiallyPaidLike, isFalse);
  });
}

extension on TransferStatus {
  bool get isOfficiallyPaidLike => this == TransferStatus.completed;
}
