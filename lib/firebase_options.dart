import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAUYAyxfaRTWgDQBezscTnXg-h7ZK8kHa0',
    appId: '1:75711544696:web:9247ff7631a7dc589fdc8d',
    messagingSenderId: '75711544696',
    projectId: 'meowcare-app',
    authDomain: 'meowcare-app.firebaseapp.com',
    storageBucket: 'meowcare-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCkT8a6pXGPW0BcJhdGrRjKlGZ1VYVJ_AM',
    appId: '1:75711544696:android:523840f69c1f01a59fdc8d',
    messagingSenderId: '75711544696',
    projectId: 'meowcare-app',
    storageBucket: 'meowcare-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBwJqHW7SiOe1cNx_8VEm2_TihAX_p0YcA',
    appId: '1:75711544696:ios:16e0315477328dbd9fdc8d',
    messagingSenderId: '75711544696',
    projectId: 'meowcare-app',
    storageBucket: 'meowcare-app.firebasestorage.app',
    iosBundleId: 'com.example.maobulous',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBwJqHW7SiOe1cNx_8VEm2_TihAX_p0YcA',
    appId: '1:75711544696:ios:16e0315477328dbd9fdc8d',
    messagingSenderId: '75711544696',
    projectId: 'meowcare-app',
    storageBucket: 'meowcare-app.firebasestorage.app',
    iosBundleId: 'com.example.maobulous',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAUYAyxfaRTWgDQBezscTnXg-h7ZK8kHa0',
    appId: '1:75711544696:web:ec80a56be12d4a749fdc8d',
    messagingSenderId: '75711544696',
    projectId: 'meowcare-app',
    authDomain: 'meowcare-app.firebaseapp.com',
    storageBucket: 'meowcare-app.firebasestorage.app',
  );

}