import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

typedef TransferNotificationHandler = void Function({
  required String transferId,
  required String status,
});

/// FCM bind. If Firebase is not configured, returns a deterministic fake token
/// and still wires local notifications for foreground demo payloads.
class PushMessagingBind {
  PushMessagingBind({
    required this.onTransferStatus,
    required this.onOpenTransfer,
  });

  final TransferNotificationHandler onTransferStatus;
  final void Function(String transferId) onOpenTransfer;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  Future<String> start() async {
    await _initLocalNotifications();

    if (Firebase.apps.isEmpty) {
      debugPrint('PushMessagingBind: no Firebase app — using fake token');
      return _fakeToken();
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onOpened);
      final initial = await messaging.getInitialMessage();
      if (initial != null) _onOpened(initial);
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) return token;
    } catch (error) {
      debugPrint('FCM unavailable, using fake token: $error');
    }
    return _fakeToken();
  }

  String _fakeToken() => 'fake-fcm-token-${Platform.isIOS ? 'ios' : 'android'}';

  Future<void> _initLocalNotifications() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings();
      await _local.initialize(
        settings: const InitializationSettings(android: android, iOS: ios),
        onDidReceiveNotificationResponse: (response) {
          final id = response.payload;
          if (id != null && id.isNotEmpty) onOpenTransfer(id);
        },
      );
    } catch (error) {
      debugPrint('Local notifications init skipped: $error');
    }
  }

  void _onForeground(RemoteMessage message) {
    final data = message.data;
    if (data['type'] == 'TRANSFER_STATUS_CHANGED') {
      final transferId = data['transferId'] ?? '';
      final status = data['status'] ?? '';
      onTransferStatus(transferId: transferId, status: status);
      _local.show(
        id: transferId.hashCode,
        title: 'Transfert mis à jour',
        body: 'Statut: $status',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'transfers',
            'Transferts',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: transferId,
      );
    }
  }

  void _onOpened(RemoteMessage message) {
    final transferId = message.data['transferId'];
    if (transferId is String && transferId.isNotEmpty) {
      onOpenTransfer(transferId);
    }
  }
}
