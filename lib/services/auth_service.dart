import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/guard_model.dart';

/// Error with a message that is safe to show to the user.
class AuthException implements Exception {
  final String message;
  final int? statusCode;
  const AuthException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// A logged-in guard and their bearer token.
class AuthSession {
  final String token;
  final SecurityGuard guard;
  const AuthSession({required this.token, required this.guard});
}

/// Talks to the Spring Boot auth API and keeps the current session.
///
/// - The bearer token is kept in memory and, only when "Remember me" is ticked,
///   in Flutter Secure Storage (Android Keystore backed).
/// - Passwords are never stored anywhere on the device.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kToken = 'auth_token';
  static const _kEmail = 'remembered_email';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Current session. The app shell listens to this to switch Login <-> Home.
  final ValueNotifier<AuthSession?> session = ValueNotifier<AuthSession?>(null);

  bool _sessionExpiredNotice = false;

  String? get token => session.value?.token;

  /// Headers for authenticated API calls.
  Map<String, String> get authHeaders => {
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // ── Remembered e-mail (pre-fills the login form) ───────────────────────────

  Future<String?> rememberedEmail() async {
    try {
      return await _storage.read(key: _kEmail);
    } catch (_) {
      return null;
    }
  }

  /// True once after the server rejected our token (so Login can explain why).
  bool consumeSessionExpiredNotice() {
    final v = _sessionExpiredNotice;
    _sessionExpiredNotice = false;
    return v;
  }

  // ── Session restore on app start ───────────────────────────────────────────

  /// Re-validates a remembered token with GET /api/auth/me.
  Future<void> restoreSession() async {
    String? stored;
    try {
      stored = await _storage.read(key: _kToken);
    } catch (_) {
      stored = null;
    }
    if (stored == null || stored.isEmpty) return;

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/api/auth/me'),
            headers: {'Authorization': 'Bearer $stored'},
          )
          .timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final guard = SecurityGuard.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        session.value = AuthSession(token: stored, guard: guard);
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await _clearStoredToken(); // expired / revoked
      }
    } catch (_) {
      // Server unreachable: keep the token and let the user log in manually.
    }
  }

  // ── Login ──────────────────────────────────────────────────────────────────

  Future<AuthSession> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final body = await _post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
      'rememberMe': rememberMe,
    });

    final token = body['token']?.toString();
    final guardJson = body['guard'];
    if (token == null || guardJson is! Map<String, dynamic>) {
      throw const AuthException('Unexpected response from the server.');
    }
    final newSession = AuthSession(
      token: token,
      guard: SecurityGuard.fromJson(guardJson),
    );

    // Persist only what "Remember me" allows. Never the password.
    try {
      if (rememberMe) {
        await _storage.write(key: _kToken, value: token);
        await _storage.write(key: _kEmail, value: email.trim());
      } else {
        await _clearStoredToken();
        await _storage.delete(key: _kEmail);
      }
    } catch (_) {
      // Secure storage problems must not block logging in.
    }

    _sessionExpiredNotice = false;
    session.value = newSession;
    return newSession;
  }

  // ── Register / forgot / reset ──────────────────────────────────────────────

  Future<String> register({
    required String email,
    required String password,
    required String confirmPassword,
    required String guardNumber,
    required String fullName,
    String? nickname,
    required String phoneNumber,
  }) async {
    final body = await _post('/api/auth/register', {
      'email': email.trim(),
      'password': password,
      'confirmPassword': confirmPassword,
      'guardNumber': guardNumber.trim(),
      'fullName': fullName.trim(),
      'nickname': (nickname ?? '').trim(),
      'phoneNumber': phoneNumber.trim(),
    });
    return body['message']?.toString() ?? 'Account created.';
  }

  Future<String> requestPasswordReset(String email) async {
    final body = await _post('/api/auth/forgot-password', {
      'email': email.trim(),
    });
    return body['message']?.toString() ??
        'Your password reset request has been submitted successfully. '
            'Please contact your administrator or wait for approval.';
  }

  Future<String> resetPassword({
    required String email,
    required String resetCode,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final body = await _post('/api/auth/reset-password', {
      'email': email.trim(),
      'resetCode': resetCode.trim(),
      'newPassword': newPassword,
      'confirmPassword': confirmPassword,
    });
    return body['message']?.toString() ?? 'Password reset.';
  }

  // ── Logout / expiry ────────────────────────────────────────────────────────

  Future<void> logout() async {
    final t = token;
    // Clear local state first so the UI never waits on the network.
    await _clearStoredToken();
    session.value = null;
    if (t != null) {
      try {
        await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/api/auth/logout'),
              headers: {'Authorization': 'Bearer $t'},
            )
            .timeout(const Duration(seconds: 5));
      } catch (_) {
        // Token will simply expire server-side.
      }
    }
  }

  /// Called by API services when the server answers 401 (token expired/revoked).
  void handleUnauthorized() {
    if (session.value == null) return;
    _sessionExpiredNotice = true;
    _clearStoredToken();
    session.value = null;
  }

  // ── internals ──────────────────────────────────────────────────────────────

  Future<void> _clearStoredToken() async {
    try {
      await _storage.delete(key: _kToken);
    } catch (_) {}
  }

  /// POST JSON and return the decoded object, or throw a friendly [AuthException].
  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(ApiConfig.timeout);

      Map<String, dynamic> decoded = {};
      if (response.body.isNotEmpty) {
        try {
          final d = jsonDecode(response.body);
          if (d is Map<String, dynamic>) decoded = d;
        } catch (_) {}
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }
      throw AuthException(
        decoded['message']?.toString() ??
            'Something went wrong (code ${response.statusCode}). Please try again.',
        statusCode: response.statusCode,
      );
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
        'The server took too long to respond. Please try again.',
      );
    } on SocketException {
      throw const AuthException(
        'Cannot reach the GeoMap server. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const AuthException(
        'Cannot reach the GeoMap server. Check your connection and try again.',
      );
    } catch (_) {
      throw const AuthException('Unexpected error. Please try again.');
    }
  }
}
