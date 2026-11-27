import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobilleapp/app/ports.dart';
import 'package:mobilleapp/core/theme/app_theme.dart';
import 'package:mobilleapp/features/auth/request_otp/presentation/phone_view.dart';
import 'package:mobilleapp/features/auth/verify_otp/presentation/otp_view.dart';
import 'package:mobilleapp/features/home/show_home/presentation/home_shell.dart';
import 'package:mobilleapp/features/home/show_home/presentation/home_view.dart';
import 'package:mobilleapp/features/lock/local_lock/presentation/local_lock_view_model.dart';
import 'package:mobilleapp/features/lock/local_lock/presentation/lock_views.dart';
import 'package:mobilleapp/features/notifications/list_inbox/presentation/notification_inbox_view_model.dart';
import 'package:mobilleapp/features/session/current_session/presentation/current_session_view_model.dart';
import 'package:mobilleapp/features/session/shared/domain/signed_in_session.dart';
import 'package:mobilleapp/features/transfers/get_transfer_details/domain/get_transfer_details_use_case.dart';
import 'package:mobilleapp/features/transfers/list_transfer_history/presentation/history_view.dart';
import 'package:mobilleapp/features/transfers/list_transfer_history/presentation/transfer_history_view_model.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_repository.dart';
import 'package:mobilleapp/features/transfers/shared/domain/transfer_status.dart';
import 'package:mobilleapp/features/transfers/submit_transfer/presentation/submit_transfer_view_model.dart';
import 'package:mobilleapp/features/transfers/submit_transfer/presentation/transfer_form_view.dart';
import 'package:mobilleapp/features/transfers/submit_transfer/presentation/transfer_result_view.dart';
import 'package:mobilleapp/features/wallet/get_wallet_balance/presentation/wallet_balance_view_model.dart';

/// Captures UI frames for the livrable user-journey doc.
///
/// `flutter test test/parcours_screenshots_test.dart`
final _outDir = Directory('${Directory.current.path}/../livrable/captures');

const _phone = Size(390, 844);

final _demoTransfer = Transfer(
  id: 'local-ok',
  remoteId: 'srv-42',
  idempotencyKey: 'idem-42',
  recipientPhone: '+2250700000099',
  amount: 5000,
  currency: 'XOF',
  status: TransferStatus.completed,
  createdAt: DateTime(2026, 11, 27, 19, 5),
  updatedAt: DateTime(2026, 11, 27, 19, 5),
  completedAt: DateTime(2026, 11, 27, 19, 5),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await _loadFonts();
    if (!_outDir.existsSync()) {
      _outDir.createSync(recursive: true);
    }
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('ListTile background color or ink splashes') ||
          msg.contains('A RenderFlex overflowed')) {
        return;
      }
      previous?.call(details);
    };
  });

  Future<void> prepare(WidgetTester tester) async {
    tester.view.physicalSize = Size(_phone.width * 2, _phone.height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('01 phone', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '01-phone',
      const PhoneView(),
      afterPump: (t) async {
        await t.enterText(find.byType(TextField), '+2250700000001');
        await t.pump();
      },
    );
  });

  testWidgets('02 otp', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '02-otp',
      const OtpView(phone: '+2250700000001', devCode: '123456'),
      afterPump: (t) async {
        await t.enterText(find.byType(TextField), '123456');
        await t.pump();
      },
    );
  });

  testWidgets('03 pin setup', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '03-pin-setup',
      const SetupPinView(),
      overrides: [localLockProvider.overrideWith(_SeededLocalLock.new)],
    );
  });

  testWidgets('04 home', (tester) async {
    await prepare(tester);
    await _captureRoute(
      tester,
      '04-home',
      initialLocation: '/app/home',
      overrides: _authenticatedOverrides(),
    );
  });

  testWidgets('05 transfer form', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '05-transfer-form',
      const TransferFormView(),
      overrides: _authenticatedOverrides(),
      afterPump: (t) async {
        final fields = find.byType(TextField);
        await t.enterText(fields.at(0), '0700000099');
        await t.enterText(fields.at(1), '5000');
        await t.enterText(fields.at(2), '5000');
        await t.pump();
      },
    );
  });

  testWidgets('06 transfer pin', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '06-transfer-pin',
      const Scaffold(
        backgroundColor: WalletColors.background,
        body: ConfirmPinSheet(),
      ),
      overrides: [localLockProvider.overrideWith(_SeededLocalLock.new)],
    );
  });

  testWidgets('07 transfer result', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '07-transfer-result',
      const TransferResultView(),
      overrides: [
        ..._authenticatedOverrides(),
        submitTransferProvider.overrideWith(_SeededSubmitResult.new),
      ],
    );
  });

  testWidgets('08 history', (tester) async {
    await prepare(tester);
    await _captureRoute(
      tester,
      '08-history',
      initialLocation: '/app/history',
      overrides: _authenticatedOverrides(online: false),
    );
  });

  testWidgets('09 lock', (tester) async {
    await prepare(tester);
    await _captureWidget(
      tester,
      '09-lock',
      const UnlockView(),
      overrides: [localLockProvider.overrideWith(_SeededLocalLock.new)],
    );
  });
}

Future<void> _loadFonts() async {
  const materialFonts =
      '/Users/dgbjkrist/development/flutter/bin/cache/artifacts/material_fonts';
  Future<ByteData> load(String file) async {
    final bytes = await File('$materialFonts/$file').readAsBytes();
    return ByteData.sublistView(bytes);
  }

  await (FontLoader('Roboto')
        ..addFont(load('Roboto-Regular.ttf'))
        ..addFont(load('Roboto-Medium.ttf'))
        ..addFont(load('Roboto-Bold.ttf')))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(load('MaterialIcons-Regular.otf')))
      .load();
}

List<Override> _authenticatedOverrides({bool online = true}) {
  return [
    currentSessionProvider.overrideWith(_SeededSession.new),
    walletBalanceProvider.overrideWith(_SeededWallet.new),
    transferHistoryProvider.overrideWith(() => _SeededHistory(online: online)),
    notificationInboxProvider.overrideWith(_SeededInbox.new),
    localLockProvider.overrideWith(_SeededLocalLock.new),
    getTransferDetailsUseCaseProvider.overrideWithValue(
      GetTransferDetailsUseCase(_StubTransferRepository()),
    ),
  ];
}

Future<void> _captureWidget(
  WidgetTester tester,
  String name,
  Widget child, {
  List<Override> overrides = const [],
  Future<void> Function(WidgetTester tester)? afterPump,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('fr'),
        home: RepaintBoundary(
          key: const ValueKey('capture-root'),
          child: child,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  if (afterPump != null) await afterPump(tester);
  await tester.pump();
  _drainFrameworkExceptions(tester);
  await _writeCapture(tester, name);
}

Future<void> _captureRoute(
  WidgetTester tester,
  String name, {
  required String initialLocation,
  required List<Override> overrides,
}) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: '/app/home',
            builder: (context, state) => const HomeView(),
          ),
          GoRoute(
            path: '/app/history',
            builder: (context, state) =>
                const HistoryView(embeddedInShell: true),
          ),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('fr'),
        routerConfig: router,
        builder: (context, child) => RepaintBoundary(
          key: const ValueKey('capture-root'),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  _drainFrameworkExceptions(tester);
  await _writeCapture(tester, name);
}

void _drainFrameworkExceptions(WidgetTester tester) {
  Object? error;
  while ((error = tester.takeException()) != null) {
    final msg = error.toString();
    if (msg.contains('ListTile background color or ink splashes') ||
        msg.contains('A RenderFlex overflowed') ||
        msg.contains('Multiple exceptions')) {
      continue;
    }
    fail('Unexpected framework exception: $error');
  }
}

Future<void> _writeCapture(WidgetTester tester, String name) async {
  final boundary =
      tester.renderObject(find.byKey(const ValueKey('capture-root')))
          as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${_outDir.path}/$name.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    debugPrint('Wrote ${file.path}');
  });
}

class _SeededSession extends CurrentSessionViewModel {
  @override
  CurrentSessionState build() {
    return const CurrentSessionState(
      ready: true,
      locked: false,
      session: SignedInSession(
        userId: 'u-demo',
        phoneNumber: '+2250700000001',
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresIn: 3600,
        displayName: 'Demo',
      ),
    );
  }
}

class _SeededWallet extends WalletBalanceViewModel {
  @override
  WalletBalanceState build() {
    return const WalletBalanceState(
      balance: 125000,
      currency: 'XOF',
      loading: false,
    );
  }
}

class _SeededHistory extends TransferHistoryViewModel {
  _SeededHistory({required this.online});

  final bool online;

  @override
  TransferHistoryState build() {
    final now = DateTime(2026, 11, 27, 18, 30);
    return TransferHistoryState(
      loading: false,
      online: online,
      lastSyncedAt: now.subtract(const Duration(minutes: 12)),
      transfers: [
        Transfer(
          id: 't1',
          remoteId: 'srv-1',
          idempotencyKey: 'k1',
          recipientPhone: '+2250700000099',
          amount: 5000,
          currency: 'XOF',
          status: TransferStatus.completed,
          createdAt: now.subtract(const Duration(hours: 2)),
          updatedAt: now.subtract(const Duration(hours: 2)),
          completedAt: now.subtract(const Duration(hours: 2)),
        ),
        Transfer(
          id: 't2',
          remoteId: 'srv-2',
          idempotencyKey: 'k2',
          recipientPhone: '+2250700000088',
          amount: 15000,
          currency: 'XOF',
          status: TransferStatus.processing,
          createdAt: now.subtract(const Duration(minutes: 40)),
          updatedAt: now.subtract(const Duration(minutes: 40)),
        ),
        Transfer(
          id: 't3',
          remoteId: 'srv-3',
          idempotencyKey: 'k3',
          recipientPhone: '+2250700000077',
          amount: 2500,
          currency: 'XOF',
          status: TransferStatus.failed,
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      ],
    );
  }
}

class _SeededInbox extends NotificationInboxViewModel {
  @override
  NotificationInboxState build() => const NotificationInboxState();
}

class _SeededLocalLock extends LocalLockViewModel {
  @override
  LocalLockState build() {
    return const LocalLockState(hasPin: true, remainingAttempts: 5);
  }
}

class _SeededSubmitResult extends SubmitTransferViewModel {
  @override
  SubmitTransferState build() {
    return SubmitTransferState(result: _demoTransfer);
  }
}

class _StubTransferRepository implements TransferRepository {
  @override
  Future<Transfer?> getById(String id) async => _demoTransfer;

  @override
  Future<List<Transfer>> listLocalFirst() async => [_demoTransfer];

  @override
  Future<List<Transfer>> refreshFromRemote() async => [_demoTransfer];

  @override
  Future<TransferSubmitResult> queueAndSubmit({
    required String recipientPhone,
    required int amount,
    required String currency,
    String? description,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> syncPending() async {}

  @override
  Future<DateTime?> lastSyncedAt() async => DateTime.now();
}
