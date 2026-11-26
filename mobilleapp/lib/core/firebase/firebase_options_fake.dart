import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Fake Firebase options so the app boots without real google-services files.
/// Replace with `flutterfire configure` output when a real project is linked.
class FakeFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'fake-web-api-key',
    appId: '1:000000000000:web:fakewebappid',
    messagingSenderId: '000000000000',
    projectId: 'walletapp-fake',
    authDomain: 'walletapp-fake.firebaseapp.com',
    storageBucket: 'walletapp-fake.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'fake-android-api-key',
    appId: '1:000000000000:android:fakeandroidappid',
    messagingSenderId: '000000000000',
    projectId: 'walletapp-fake',
    storageBucket: 'walletapp-fake.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'fake-ios-api-key',
    appId: '1:000000000000:ios:fakeiosappid',
    messagingSenderId: '000000000000',
    projectId: 'walletapp-fake',
    storageBucket: 'walletapp-fake.appspot.com',
    iosBundleId: 'com.example.mobilleapp',
  );
}
