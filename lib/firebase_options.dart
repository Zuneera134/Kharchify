// Firebase options for project `myflutterapp-2bad8`, generated from
// `firebase apps:sdkconfig`. These are live values, so Kharchify now runs in
// cloud mode (Auth + Firestore + Storage).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Kharchify is configured for web and Android. '
          'Run `flutterfire configure` to add another platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD076kfz-jHZoE4HshzaSD2F8WAvj2htnI',
    appId: '1:585923361035:web:8d3fbe0a2ee3c889e7ca0e',
    messagingSenderId: '585923361035',
    projectId: 'myflutterapp-2bad8',
    authDomain: 'myflutterapp-2bad8.firebaseapp.com',
    storageBucket: 'myflutterapp-2bad8.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDKaVQzd1x-0daKfyrYxhLKYsStVUY1LYs',
    appId: '1:585923361035:android:52fd49023abc8978e7ca0e',
    messagingSenderId: '585923361035',
    projectId: 'myflutterapp-2bad8',
    storageBucket: 'myflutterapp-2bad8.firebasestorage.app',
  );
}
