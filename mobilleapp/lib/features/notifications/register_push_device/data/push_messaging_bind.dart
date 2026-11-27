import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

typedef TransferNotificationHandler = void Function({
  required String transferId,
  required String status,
});

typedef InboxPushHandler = void Function({
  required String title,
  required String body,
  required String type,
  String? transferId,
});

/// FCM bind: foreground local notification + tap → open transfer.
class PushMessagingBind {
  PushMessagingBind({
    required this.onTransferStatus,
    required this.onOpenTransfer,
    this.onWelcomeBonus,
    this.onInboxPush,
  });

  final TransferNotificationHandler onTransferStatus;
  final void Function(String transferId) onOpenTransfer;
  final void Function()? onWelcomeBonus;
  final InboxPushHandler? onInboxPush;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const _androidChannel = AndroidNotificationChannel(
    'transfers',
    'Transferts',
    description: 'Statuts de transfert et bonus FinPay',
    importance: Importance.high,
  );

  Future<String> start() async {
    await _initLocalNotifications();

    if (Firebase.apps.isEmpty) {
      debugPrint('PushMessagingBind: no Firebase app — using fake token');
      return _fakeToken();
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onOpened);
      final initial = await messaging.getInitialMessage();
      if (initial != null) _onOpened(initial);

      final fid = await _registerInstallationId(messaging);
      if (fid != null && fid.isNotEmpty) {
        debugPrint('FCM FID: ${fid.substring(0, 12)}…');
        return fid;
      }
    } catch (error) {
      debugPrint('FCM unavailable, using fake token: $error');
    }
    return _fakeToken();
  }

  Future<String?> _registerInstallationId(FirebaseMessaging messaging) async {
    final completer = Completer<String?>();
    late final StreamSubscription<String> sub;
    sub = messaging.onRegistered.listen(
      (fid) {
        if (!completer.isCompleted) completer.complete(fid);
      },
      onError: (Object error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
    );
    try {
      await messaging.register();
      return await completer.future.timeout(const Duration(seconds: 15));
    } finally {
      await sub.cancel();
    }
  }

  String _fakeToken() => 'fake-fcm-token-${Platform.isIOS ? 'ios' : 'android'}';

  Future<void> _initLocalNotifications() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      await _local.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          if (payload == 'WELCOME_BONUS') {
            onWelcomeBonus?.call();
            return;
          }
          onOpenTransfer(payload);
        },
      );

      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(_androidChannel);
      await androidPlugin?.requestNotificationsPermission();
    } catch (error) {
      debugPrint('Local notifications init skipped: $error');
    }
  }

  void _onForeground(RemoteMessage message) {
    final data = message.data;
    final type = data['type']?.toString() ?? 'UNKNOWN';
    final title = message.notification?.title ?? 'FinPay';
    final body = message.notification?.body ?? '';

    if (type == 'TRANSFER_STATUS_CHANGED') {
      final transferId = data['transferId']?.toString() ?? '';
      final status = data['status']?.toString() ?? '';
      final resolvedTitle = title.isEmpty ? 'Transfert mis à jour' : title;
      final resolvedBody = body.isEmpty ? 'Statut: $status' : body;
      onTransferStatus(transferId: transferId, status: status);
      onInboxPush?.call(
        title: resolvedTitle,
        body: resolvedBody,
        type: type,
        transferId: transferId.isEmpty ? null : transferId,
      );
      _showLocal(
        id: transferId.hashCode,
        title: resolvedTitle,
        body: resolvedBody,
        payload: transferId,
      );
      return;
    }

    if (type == 'WELCOME_BONUS') {
      final resolvedTitle = title.isEmpty ? 'Bonus de bienvenue' : title;
      final resolvedBody = body.isEmpty ? '20 000 XOF crédités' : body;
      onWelcomeBonus?.call();
      onInboxPush?.call(title: resolvedTitle, body: resolvedBody, type: type);
      _showLocal(
        id: 'welcome'.hashCode,
        title: resolvedTitle,
        body: resolvedBody,
        payload: 'WELCOME_BONUS',
      );
      return;
    }

    onInboxPush?.call(
      title: title.isEmpty ? 'Notification' : title,
      body: body,
      type: type,
      transferId: data['transferId']?.toString(),
    );
  }

  void _onOpened(RemoteMessage message) {
    final data = message.data;
    if (data['type'] == 'WELCOME_BONUS') {
      onWelcomeBonus?.call();
      return;
    }
    final transferId = data['transferId'];
    if (transferId is String && transferId.isNotEmpty) {
      onOpenTransfer(transferId);
    }
  }

  Future<void> _showLocal({
    required int id,
    required String title,
    required String body,
    required String payload,
  }) {
    return _local.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }
}
