import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Top-level background handler (required by FCM when app is killed/background).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Keep minimal: native tray already shows the notification payload.
  // Navigation is handled when the user taps (getInitialMessage / onMessageOpenedApp).
  debugPrint(
    'FCM background: type=${message.data['type']} transferId=${message.data['transferId']}',
  );
}

/// Initializes Firebase from native config (`google-services.json` on Android).
Future<bool> bindFirebaseMessaging() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    debugPrint('Firebase initialized — FCM ready');
    return true;
  } catch (error, stack) {
    debugPrint('Firebase init failed: $error');
    debugPrint('$stack');
    return false;
  }
}

bool get firebaseReady => Firebase.apps.isNotEmpty;
