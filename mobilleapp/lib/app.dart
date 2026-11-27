import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/lock/local_lock/presentation/app_lifecycle_lock_host.dart';
import 'features/notifications/register_push_device/presentation/push_device_host.dart';
import 'features/transfers/synchronize_transfers/presentation/transfer_sync_host.dart';
import 'router/app_router.dart';

class WalletApp extends ConsumerWidget {
  const WalletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PushDeviceHost(
      child: TransferSyncHost(
        child: AppLifecycleLockHost(
          child: MaterialApp.router(
            title: 'WalletApp',
            theme: AppTheme.light,
            locale: const Locale('fr'),
            supportedLocales: const [Locale('fr'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: ref.watch(routerProvider),
          ),
        ),
      ),
    );
  }
}
