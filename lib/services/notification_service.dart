import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  NotificationService._();

  static StreamSubscription<String>? _tokenSubscription;

  static Future<bool> enableForCurrentUser() async {
    if (kIsWeb) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    if (permission.authorizationStatus == AuthorizationStatus.denied) return false;

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return false;
    await _saveToken(user.uid, token);

    await _tokenSubscription?.cancel();
    _tokenSubscription = messaging.onTokenRefresh.listen((freshToken) {
      _saveToken(user.uid, freshToken);
    });
    return true;
  }

  static Future<void> _saveToken(String uid, String token) {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'other',
    };
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('device_tokens')
        .doc(token)
        .set({
          'platform': platform,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }
}
