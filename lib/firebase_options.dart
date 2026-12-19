// Конфігурація проєкту Firebase zakushniak-lr11 у форматі FlutterFire CLI.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDQCgG5T405NVdJJ3u8B0QG86lu2fQ1pgc',
    appId: '1:545277931702:android:82910722e65d99c6b37617',
    messagingSenderId: '545277931702',
    projectId: 'zakushniak-lr11',
    storageBucket: 'zakushniak-lr11.firebasestorage.app',
  );
}
