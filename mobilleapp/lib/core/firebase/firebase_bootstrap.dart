import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import 'firebase_options_fake.dart';

/// Returns true only when a real Firebase app was configured.
///
/// Fake options must NOT call [Firebase.initializeApp]: invalid GOOGLE_APP_ID
/// throws a native NSException on iOS that Dart try/catch cannot catch, which
/// kills the process ("Lost connection to device").
Future<bool> bindFirebaseMessaging() async {
  // Dev/demo without google-services: skip native Firebase entirely.
  if (AppConfig.current.isDev && !_hasRealFirebaseOptions) {
    debugPrint(
      'Firebase skipped (fake/dev). Push uses a local fake FCM token.',
    );
    return false;
  }

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: FakeFirebaseOptions.currentPlatform,
      );
    }
    return true;
  } catch (error, stack) {
    debugPrint('Firebase init failed: $error');
    debugPrint('$stack');
    return false;
  }
}

/// Flip to true and replace [FakeFirebaseOptions] when you add real
/// GoogleService-Info.plist / google-services.json.
const bool _hasRealFirebaseOptions = false;

bool get firebaseReady => _hasRealFirebaseOptions && Firebase.apps.isNotEmpty;
