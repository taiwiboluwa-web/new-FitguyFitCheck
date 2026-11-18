// Firebase options for the registered FitCheck Android app.
// Run `flutterfire configure --project=fitcheck-403da --platforms=android,ios,web`
// after registering the remaining platforms to generate complete options.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

abstract final class DefaultFirebaseOptions {
  static const android = FirebaseOptions(
    apiKey: 'AIzaSyBFZ3UKX4DYib4inljr-AsslPO1z2bgKnA',
    appId: '1:235010229978:android:c0d6a4b88d8b4c9d62c7e3',
    messagingSenderId: '235010229978',
    projectId: 'fitcheck-403da',
    storageBucket: 'fitcheck-403da.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyAoIZFMaRreFttesKhytbKI6cnuWTSJqOI',
    appId: '1:235010229978:ios:892446f61531d3cc62c7e3',
    messagingSenderId: '235010229978',
    projectId: 'fitcheck-403da',
    storageBucket: 'fitcheck-403da.firebasestorage.app',
    iosBundleId: 'com.fitcheck.fitcheck',
  );

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const _storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static FirebaseOptions get currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }

    if (_apiKey.isEmpty || _appId.isEmpty || _senderId.isEmpty || _projectId.isEmpty) {
      throw StateError(
        'Firebase is not configured for this platform. Register the app and run '
        '"flutterfire configure --project=fitcheck-403da --platforms=android,ios,web".',
      );
    }

    if (kIsWeb) {
      return const FirebaseOptions(
        apiKey: _apiKey,
        appId: _appId,
        messagingSenderId: _senderId,
        projectId: _projectId,
        authDomain: _authDomain,
        storageBucket: _storageBucket,
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          storageBucket: _storageBucket,
          iosBundleId: _iosBundleId,
        );
      default:
        throw UnsupportedError('Firebase options are not configured for this platform.');
    }
  }
}
