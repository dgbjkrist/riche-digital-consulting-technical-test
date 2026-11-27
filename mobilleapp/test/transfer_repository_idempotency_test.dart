import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/core/local/app_database.dart';
import 'package:mobilleapp/features/transfers/shared/data/local_transfer_data_source.dart';
import 'package:mobilleapp/features/transfers/shared/data/remote_transfer_data_source.dart';
import 'package:mobilleapp/features/transfers/shared/data/transfer_repository_impl.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_status.dart';

void main() {
  test('persists intent before remote call and keeps same idempotency key on retry', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final local = LocalTransferDataSource(db);

    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionTimeout,
              ),
            );
          },
        ),
      );

    final repo = TransferRepositoryImpl(
      local: local,
      remote: RemoteTransferDataSource(dio),
    );

    final result = await repo.queueAndSubmit(
      recipientPhone: '+2250700000000',
      amount: 10000,
      currency: 'XOF',
    );

    expect(result.isOk, isTrue);
    expect(result.transfer!.status, TransferStatus.unknown);
    final stored = await local.listAll();
    expect(stored, hasLength(1));
    expect(stored.first.idempotencyKey, isNotEmpty);
    expect(stored.first.status, TransferStatus.unknown);

    final keyBefore = stored.first.idempotencyKey;
    await repo.syncPending();
    final after = await local.byId(stored.first.id);
    expect(after?.idempotencyKey, keyBefore);
    expect(after?.status, TransferStatus.unknown);

    await db.close();
  });
}
