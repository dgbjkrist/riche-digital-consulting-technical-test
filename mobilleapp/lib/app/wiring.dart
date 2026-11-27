import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/local/app_database.dart';
import '../core/network/access_credentials.dart';
import '../core/network/dio_client.dart';
import '../core/network/link_status.dart';
import '../features/auth/request_otp/data/remote_request_otp_repository.dart';
import '../features/auth/request_otp/domain/request_otp_use_case.dart';
import '../features/auth/verify_otp/data/remote_verify_otp_repository.dart';
import '../features/auth/verify_otp/domain/verify_otp_use_case.dart';
import '../features/lock/local_lock/domain/local_lock_service.dart';
import '../features/notifications/register_push_device/data/remote_push_device_registry.dart';
import '../features/session/current_session/data/session_ledger.dart';
import '../features/session/logout/data/remote_logout_gateway.dart';
import '../features/session/logout/domain/logout_use_case.dart';
import '../features/session/shared/data/session_store.dart';
import '../features/transfers/get_transfer_details/domain/get_transfer_details_use_case.dart';
import '../features/transfers/list_transfer_history/domain/get_transfer_history_use_case.dart';
import '../features/transfers/shared/data/local_transfer_data_source.dart';
import '../features/transfers/shared/data/remote_transfer_data_source.dart';
import '../features/transfers/shared/data/transfer_repository_impl.dart';
import '../features/transfers/submit_transfer/domain/submit_transfer_use_case.dart';
import '../features/transfers/synchronize_transfers/domain/transfer_sync_service.dart';
import '../features/wallet/get_wallet_balance/data/remote_wallet_balance_repository.dart';
import '../features/wallet/get_wallet_balance/domain/get_wallet_balance_use_case.dart';
import 'ports.dart';

/// Composition root — only startup mounts this frame.
class WalletScope extends StatefulWidget {
  const WalletScope({super.key, required this.child});

  final Widget child;

  @override
  State<WalletScope> createState() => _WalletScopeState();
}

class _WalletScopeState extends State<WalletScope> {
  late final AppDatabase _database = AppDatabase();

  SessionStore? _store;
  AccessCredentials? _credentials;
  DioClient? _dioClient;
  SessionLedger? _ledger;
  TransferRepositoryImpl? _transfers;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final store = await SessionStore.open();
    final credentials = AccessCredentials();
    final existing = await store.readSession();
    if (existing != null) {
      credentials.apply(
        access: existing.accessToken,
        refresh: existing.refreshToken,
      );
    }

    late final SessionLedger ledger;
    final dioClient = DioClient(
      credentials: credentials,
      onCredentialsChanged:
          ({
            required accessToken,
            required refreshToken,
            required expiresIn,
          }) async {
            await ledger.updateTokens(
              accessToken: accessToken,
              refreshToken: refreshToken,
              expiresIn: expiresIn,
            );
          },
    );

    ledger = SessionLedger(store: store, database: _database);
    ledger.addListener(() {
      final next = ledger.current;
      if (next != null) {
        credentials.apply(access: next.accessToken, refresh: next.refreshToken);
      } else {
        credentials.clear();
      }
    });

    final local = LocalTransferDataSource(_database);
    final remote = RemoteTransferDataSource(dioClient.dio);
    final transfers = TransferRepositoryImpl(local: local, remote: remote);

    setState(() {
      _store = store;
      _credentials = credentials;
      _dioClient = dioClient;
      _ledger = ledger;
      _transfers = transfers;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _ledger?.dispose();
    _database.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const ColoredBox(
        color: Color(0xFFF5F6FA),
        child: SizedBox.expand(),
      );
    }

    final store = _store!;
    final credentials = _credentials!;
    final dioClient = _dioClient!;
    final ledger = _ledger!;
    final transfers = _transfers!;

    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(_database),
        sessionStoreProvider.overrideWithValue(store),
        accessCredentialsProvider.overrideWithValue(credentials),
        dioClientProvider.overrideWithValue(dioClient),
        sessionManagerProvider.overrideWithValue(ledger),
        requestOtpRepositoryProvider.overrideWithValue(
          RemoteRequestOtpRepository(dioClient.dio),
        ),
        requestOtpUseCaseProvider.overrideWith(
          (ref) => RequestOtpUseCase(ref.watch(requestOtpRepositoryProvider)),
        ),
        verifyOtpRepositoryProvider.overrideWithValue(
          RemoteVerifyOtpRepository(dioClient.dio),
        ),
        verifyOtpUseCaseProvider.overrideWith(
          (ref) => VerifyOtpUseCase(
            repository: ref.watch(verifyOtpRepositoryProvider),
            sessionManager: ledger,
          ),
        ),
        transferRepositoryProvider.overrideWithValue(transfers),
        submitTransferUseCaseProvider.overrideWithValue(
          SubmitTransferUseCase(transfers),
        ),
        getTransferHistoryUseCaseProvider.overrideWithValue(
          GetTransferHistoryUseCase(transfers),
        ),
        getTransferDetailsUseCaseProvider.overrideWithValue(
          GetTransferDetailsUseCase(transfers),
        ),
        walletBalanceRepositoryProvider.overrideWithValue(
          RemoteWalletBalanceRepository(
            dio: dioClient.dio,
            sessionStore: store,
          ),
        ),
        getWalletBalanceUseCaseProvider.overrideWith(
          (ref) => GetWalletBalanceUseCase(
            ref.watch(walletBalanceRepositoryProvider),
          ),
        ),
        logoutRemoteProvider.overrideWithValue(
          RemoteLogoutGateway(dioClient.dio),
        ),
        logoutUseCaseProvider.overrideWith(
          (ref) => LogoutUseCase(
            remote: ref.watch(logoutRemoteProvider),
            sessionManager: ledger,
          ),
        ),
        transferSyncServiceProvider.overrideWith((ref) {
          final sync = TransferSyncService(
            repository: transfers,
            linkStatus: ref.watch(linkStatusProvider),
            onSynced: () =>
                ref.read(transferHistoryTickProvider.notifier).bump(),
          );
          ref.onDispose(sync.dispose);
          return sync;
        }),
        localLockServiceProvider.overrideWithValue(LocalLockService(store)),
        pushDeviceRegistryProvider.overrideWithValue(
          RemotePushDeviceRegistry(dioClient.dio),
        ),
      ],
      child: widget.child,
    );
  }
}
