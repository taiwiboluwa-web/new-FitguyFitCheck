import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Flutter bridge for Better Auth email/password sessions.
///
/// Better Auth owns email/password credentials and sessions. After a successful
/// sign-in, a Firebase callable validates the Better Auth session and returns
/// a Firebase custom token so existing Firestore/Storage/Functions authorization
/// continues to use Firebase Auth without changing existing user document IDs.
class BetterAuthService {
  BetterAuthService._();

  static final BetterAuthService instance = BetterAuthService._();
  static const String _baseUrl = String.fromEnvironment(
    'BETTER_AUTH_URL',
    defaultValue: 'https://fitcheck-one-theta.vercel.app',
  );
  static const String _cookieStorageKey = 'fitcheck_better_auth_session_cookie';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static final http.Client _client = http.Client();

  Future<UserCredential> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _authenticate(
        path: '/api/auth/sign-up/email',
        body: {'name': name, 'email': email, 'password': password},
      );

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) =>
      _authenticate(
        path: '/api/auth/sign-in/email',
        body: {'email': email, 'password': password, 'rememberMe': true},
      );

  Future<UserCredential> _authenticate({
    required String path,
    required Map<String, dynamic> body,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    // Native HTTP clients do not add Origin automatically; Better Auth checks
    // it on state-changing endpoints. Browsers add Origin themselves.
    if (!kIsWeb) headers['Origin'] = _baseUrl;
    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );

    final payload = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BetterAuthException(
        _readMessage(payload) ?? 'Better Auth could not complete your request.',
      );
    }

    await _saveSessionCookie(response.headers['set-cookie'] ?? '');
    final cookie = await _storage.read(key: _cookieStorageKey);
    if (cookie == null || cookie.isEmpty) {
      throw BetterAuthException(
        'The authentication session was not returned. Please try again.',
      );
    }

    try {
      final callable = FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('exchangeBetterAuthSession');
      final result = await callable.call(<String, dynamic>{
        'sessionCookie': cookie,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final token = data['firebaseCustomToken'] as String?;
      if (token == null || token.isEmpty) {
        throw BetterAuthException('FitCheck could not establish your app session.');
      }
      return await FirebaseAuth.instance.signInWithCustomToken(token);
    } on FirebaseFunctionsException catch (error) {
      throw BetterAuthException(
        error.message ?? 'Your account could not be connected to FitCheck.',
        code: error.code,
      );
    }
  }

  Future<void> _saveSessionCookie(String setCookieHeader) async {
    final match = RegExp(
      r'(?:(?:__Secure-|__Host-)?better-auth\.session_token)=[^;,\\s]+',
    ).firstMatch(setCookieHeader);
    if (match != null) {
      await _storage.write(key: _cookieStorageKey, value: match.group(0));
    }
  }

  Future<void> deleteAccount() async {
    final cookie = await _storage.read(key: _cookieStorageKey);
    if (cookie == null || cookie.isEmpty) return;

    final headers = <String, String>{
      'Cookie': cookie,
      'Accept': 'application/json',
    };
    if (!kIsWeb) headers['Origin'] = _baseUrl;
    final response = await _client.post(
      Uri.parse('$_baseUrl/api/auth/delete-user'),
      headers: headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final payload = _decode(response.body);
      throw BetterAuthException(
        _readMessage(payload) ?? 'The Better Auth account could not be deleted.',
      );
    }
    await _storage.delete(key: _cookieStorageKey);
  }

  Future<void> signOut() async {
    final cookie = await _storage.read(key: _cookieStorageKey);
    if (cookie != null) {
      try {
        final headers = <String, String>{'Cookie': cookie};
        if (!kIsWeb) headers['Origin'] = _baseUrl;
        await _client.post(
          Uri.parse('$_baseUrl/api/auth/sign-out'),
          headers: headers,
        );
      } catch (_) {
        // Local Firebase sign-out must still complete if the network is offline.
      }
    }
    await _storage.delete(key: _cookieStorageKey);
    await FirebaseAuth.instance.signOut();
  }

  Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  String? _readMessage(Map<String, dynamic> payload) {
    final direct = payload['message'];
    if (direct is String && direct.isNotEmpty) return direct;
    final error = payload['error'];
    if (error is Map && error['message'] is String) {
      return error['message'] as String;
    }
    return null;
  }
}

class BetterAuthException implements Exception {
  const BetterAuthException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}
