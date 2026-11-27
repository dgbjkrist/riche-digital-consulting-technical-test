import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilleapp/features/lock/local_lock/domain/local_lock_service.dart';
import 'package:mobilleapp/features/session/shared/data/session_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('locks out after 5 wrong PIN attempts', () async {
    final store = SessionStore(const FlutterSecureStorage());
    final lock = LocalLockService(store);
    await lock.setPin('1234');

    for (var i = 0; i < LocalLockService.maxPinAttempts - 1; i++) {
      final result = await lock.verifyPinWithPolicy('0000');
      expect(result.status, PinVerifyStatus.failed);
      expect(
        result.remainingAttempts,
        LocalLockService.maxPinAttempts - (i + 1),
      );
    }

    final locked = await lock.verifyPinWithPolicy('0000');
    expect(locked.status, PinVerifyStatus.lockedOut);
    expect(locked.remainingAttempts, 0);
  });

  test('resets attempts after a successful PIN', () async {
    final store = SessionStore(const FlutterSecureStorage());
    final lock = LocalLockService(store);
    await lock.setPin('1234');

    await lock.verifyPinWithPolicy('0000');
    await lock.verifyPinWithPolicy('0000');
    expect(await lock.failedAttempts(), 2);

    final ok = await lock.verifyPinWithPolicy('1234');
    expect(ok.status, PinVerifyStatus.success);
    expect(await lock.failedAttempts(), 0);
    expect(await lock.remainingAttempts(), LocalLockService.maxPinAttempts);
  });
}
