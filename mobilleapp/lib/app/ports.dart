import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/local/app_database.dart';
import '../core/network/access_credentials.dart';
import '../core/network/dio_client.dart';
import '../features/auth/request_otp/domain/request_otp_repository.dart';
import '../features/auth/request_otp/domain/request_otp_use_case.dart';
import '../features/auth/verify_otp/domain/verify_otp_repository.dart';
import '../features/auth/verify_otp/domain/verify_otp_use_case.dart';
import '../features/lock/local_lock/domain/local_lock_service.dart';
import '../features/notifications/register_push_device/domain/push_device_registry.dart';
import '../features/session/logout/domain/logout_remote.dart';
import '../features/session/logout/domain/logout_use_case.dart';
import '../features/session/shared/data/session_store.dart';
import '../features/session/shared/domain/session_manager.dart';
import '../features/transfers/get_transfer_details/domain/get_transfer_details_use_case.dart';
import '../features/transfers/list_transfer_history/domain/get_transfer_history_use_case.dart';
import '../features/transfers/shared/domain/transfer_repository.dart';
import '../features/transfers/submit_transfer/domain/submit_transfer_use_case.dart';
import '../features/transfers/synchronize_transfers/domain/transfer_sync_service.dart';
import '../features/wallet/get_wallet_balance/domain/get_wallet_balance_use_case.dart';
import '../features/wallet/get_wallet_balance/domain/wallet_balance_repository.dart';

Never _unwired(String name) =>
    throw StateError('$name non composé — vérifier WalletScope / wiring.dart');

final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => _unwired('appDatabaseProvider'),
);

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => _unwired('sessionStoreProvider'),
);

final accessCredentialsProvider = Provider<AccessCredentials>(
  (ref) => _unwired('accessCredentialsProvider'),
);

final dioClientProvider = Provider<DioClient>(
  (ref) => _unwired('dioClientProvider'),
);

final sessionManagerProvider = Provider<SessionManager>(
  (ref) => _unwired('sessionManagerProvider'),
);

final requestOtpRepositoryProvider = Provider<RequestOtpRepository>(
  (ref) => _unwired('requestOtpRepositoryProvider'),
);

final requestOtpUseCaseProvider = Provider<RequestOtpUseCase>(
  (ref) => _unwired('requestOtpUseCaseProvider'),
);

final verifyOtpRepositoryProvider = Provider<VerifyOtpRepository>(
  (ref) => _unwired('verifyOtpRepositoryProvider'),
);

final verifyOtpUseCaseProvider = Provider<VerifyOtpUseCase>(
  (ref) => _unwired('verifyOtpUseCaseProvider'),
);

final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => _unwired('transferRepositoryProvider'),
);

final submitTransferUseCaseProvider = Provider<SubmitTransferUseCase>(
  (ref) => _unwired('submitTransferUseCaseProvider'),
);

final getTransferHistoryUseCaseProvider = Provider<GetTransferHistoryUseCase>(
  (ref) => _unwired('getTransferHistoryUseCaseProvider'),
);

final getTransferDetailsUseCaseProvider = Provider<GetTransferDetailsUseCase>(
  (ref) => _unwired('getTransferDetailsUseCaseProvider'),
);

final walletBalanceRepositoryProvider = Provider<WalletBalanceRepository>(
  (ref) => _unwired('walletBalanceRepositoryProvider'),
);

final getWalletBalanceUseCaseProvider = Provider<GetWalletBalanceUseCase>(
  (ref) => _unwired('getWalletBalanceUseCaseProvider'),
);

final logoutRemoteProvider = Provider<LogoutRemote>(
  (ref) => _unwired('logoutRemoteProvider'),
);

final logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => _unwired('logoutUseCaseProvider'),
);

final transferSyncServiceProvider = Provider<TransferSyncService>(
  (ref) => _unwired('transferSyncServiceProvider'),
);

final localLockServiceProvider = Provider<LocalLockService>(
  (ref) => _unwired('localLockServiceProvider'),
);

final pushDeviceRegistryProvider = Provider<PushDeviceRegistry>(
  (ref) => _unwired('pushDeviceRegistryProvider'),
);

final transferHistoryTickProvider = NotifierProvider<TransferHistoryTick, int>(
  TransferHistoryTick.new,
);

class TransferHistoryTick extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Bumped when wallet balance may have changed (bonus, transfer, push).
final walletBalanceTickProvider = NotifierProvider<WalletBalanceTick, int>(
  WalletBalanceTick.new,
);

class WalletBalanceTick extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
