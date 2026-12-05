import 'dart:convert';
import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/k.dart';
import '../../core/network/api.dart';

// ─── Models ───────────────────────────────────────────────────────────────────

class AuthUser {
  final String id;
  final String? email;
  final String? phone;
  final String? name;
  final String? fullName;
  final String role;

  const AuthUser({
    required this.id,
    this.email,
    this.phone,
    this.name,
    this.fullName,
    this.role = 'customer',
  });

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
        id: j['id']?.toString() ?? '',
        email: j['email'] as String?,
        phone: j['phone'] as String?,
        name: j['name'] as String? ?? j['full_name'] as String?,
        fullName: j['full_name'] as String? ?? j['name'] as String?,
        role: j['role'] as String? ?? 'customer',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'phone': phone,
        'name': name,
        'full_name': fullName,
        'role': role,
      };

  String get displayName => fullName ?? name ?? email ?? phone ?? 'User';

  String get initials {
    final n = displayName;
    final parts = n.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return n.isNotEmpty ? n[0].toUpperCase() : 'U';
  }
}

class AuthSession {
  final String? accessToken;
  final AuthUser? user;
  final bool isLoggedIn;

  const AuthSession({this.accessToken, this.user, this.isLoggedIn = false});
  const AuthSession.empty()
      : accessToken = null,
        user = null,
        isLoggedIn = false;
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class AuthNotifier extends ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  AuthSession _session = const AuthSession.empty();
  bool _isLoading = false;
  String? _error;

  AuthSession get state => _session;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> init() async {
    try {
      final raw = await _storage.read(key: K.keySession);
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        final token = j['access_token'] as String?;
        final userJson = j['user'] as Map<String, dynamic>?;
        if (token != null && token.isNotEmpty) {
          _session = AuthSession(
            accessToken: token,
            user: userJson != null ? AuthUser.fromJson(userJson) : null,
            isLoggedIn: true,
          );
          API.instance.setToken(token);
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  // ── Email / Password login ─────────────────────────────────────────────────
  Future<bool> loginWithEmail(String email, String password) async {
    _setLoading(true);
    try {
      final res = await API.instance.authPost('/auth/login', {
        'email': email.trim(),
        'password': password,
      });
      await _handleAuthResponse(res.data);
      return true;
    } catch (e) {
      _setError(_parseError(e));
      return false;
    }
  }

  // ── OTP ─────────────────────────────────────────────────────────────────────
  // Flow (same as website):
  //   1. Firebase verifyPhoneNumber → codeSent → store verificationId
  //   2. User enters OTP → signInWithCredential → get idToken
  //   3. POST /auth/otp/verify-firebase {idToken, phone} → JWT session
  //   Fallback: if Firebase fails → POST /auth/otp/send + /auth/otp/verify (backend SMS)
  String? _verificationId;

  Future<({bool success, String? serverMessage})> sendOtp(String phone) async {
    _setLoading(true);
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    final digits = clean.length > 10 ? clean.substring(clean.length - 10) : clean;
    final phoneE164 = '+91$digits';

    // ── Try Firebase first ──────────────────────────────────────────────────
    try {
      final completer = Completer<({bool success, String? error})>();

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneE164,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential cred) async {
          // Android auto-verify
          try {
            final uc = await FirebaseAuth.instance.signInWithCredential(cred);
            final idToken = await uc.user?.getIdToken();
            if (idToken != null) {
              await _verifyFirebase(idToken, digits);
            }
          } catch (_) {}
          if (!completer.isCompleted) {
            completer.complete((success: true, error: null));
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('Firebase verificationFailed: ${e.code} — ${e.message}');
          // Give codeSent a 2s chance to arrive first before giving up
          Future.delayed(const Duration(seconds: 2), () {
            if (!completer.isCompleted) {
              completer.complete((success: false, error: e.message ?? e.code));
            }
          });
        },
        codeSent: (String vid, int? _) {
          _verificationId = vid;
          debugPrint('Firebase codeSent — OTP SMS dispatched');
          if (!completer.isCompleted) {
            completer.complete((success: true, error: null));
          }
        },
        codeAutoRetrievalTimeout: (String vid) {
          _verificationId = vid;
          if (!completer.isCompleted) {
            completer.complete((success: true, error: null));
          }
        },
      );

      final result = await completer.future;
      _setLoading(false);

      if (result.success) {
        return (success: true, serverMessage: 'OTP sent to $phoneE164');
      }
      debugPrint('Firebase failed (${result.error}), trying backend OTP...');
    } catch (e) {
      debugPrint('Firebase exception: $e — trying backend OTP...');
      _setLoading(false);
    }

    // ── Fallback: backend SMS ────────────────────────────────────────────────
    return _sendBackendOtp(digits);
  }

  Future<({bool success, String? serverMessage})> _sendBackendOtp(String digits) async {
    final phoneWithCode = '+91$digits';
    try {
      final res = await API.instance.authPostToUrl(
        '${K.websiteApi}/auth/otp/send',
        {'phone': phoneWithCode},
      );
      _setLoading(false);
      final data = res.data;
      if (data is Map && data['error'] != null) {
        final err = data['error'] as String;
        if (err.toLowerCase().contains('wait') || err.toLowerCase().contains('seconds')) {
          return (success: true, serverMessage: 'OTP already sent. Check your SMS.');
        }
        return (success: false, serverMessage: err);
      }
      return (success: true, serverMessage: 'OTP sent');
    } on DioException catch (e) {
      _setLoading(false);
      final body = e.response?.data;
      if (body is Map && body['error'] != null) {
        final err = body['error'] as String;
        if (err.toLowerCase().contains('wait') || err.toLowerCase().contains('seconds')) {
          return (success: true, serverMessage: 'OTP already sent. Check your SMS.');
        }
        return (success: false, serverMessage: err);
      }
      return (success: false, serverMessage: 'Could not send OTP. Please try Email login.');
    } catch (e) {
      _setLoading(false);
      return (success: false, serverMessage: 'Could not send OTP. Please try Email login.');
    }
  }

  // ── OTP verify ───────────────────────────────────────────────────────────
  Future<bool> verifyOtp(String phone, String otp) async {
    _setLoading(true);
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    final digits = clean.length > 10 ? clean.substring(clean.length - 10) : clean;
    final phoneWithCode = '+91$digits';

    // ── Try Firebase credential first ───────────────────────────────────────
    if (_verificationId != null) {
      try {
        final cred = PhoneAuthProvider.credential(
          verificationId: _verificationId!,
          smsCode: otp.trim(),
        );
        final uc = await FirebaseAuth.instance.signInWithCredential(cred);
        final idToken = await uc.user?.getIdToken();
        if (idToken != null) {
          final ok = await _verifyFirebase(idToken, digits);
          if (ok) return true;
        }
      } on FirebaseAuthException catch (e) {
        final msg = e.code == 'invalid-verification-code'
            ? 'Incorrect OTP. Please check and try again.'
            : e.code == 'session-expired'
                ? 'OTP expired. Please request a new one.'
                : e.message ?? 'OTP verification failed.';
        _setError(msg);
        return false;
      } catch (_) {}
    }

    // ── Fallback: backend verify ─────────────────────────────────────────────
    try {
      final res = await API.instance.authPostToUrl(
        '${K.websiteApi}/auth/otp/verify',
        {'phone': phoneWithCode, 'otp': otp.trim()},
      );
      final data = res.data;
      if (data is Map && data['error'] != null) {
        _setError(data['error'] as String);
        return false;
      }
      await _handleAuthResponse(data);
      return true;
    } on DioException catch (e) {
      final body = e.response?.data;
      _setError(body is Map && body['error'] != null
          ? body['error'] as String
          : 'OTP verification failed. Please try again.');
      return false;
    } catch (e) {
      _setError(_parseError(e));
      return false;
    }
  }

  // Send Firebase idToken to backend → get JWT
  Future<bool> _verifyFirebase(String idToken, String phone) async {
    try {
      final res = await API.instance.authPost('/auth/otp/verify-firebase', {
        'idToken': idToken,
        'phone': phone,
      });
      final data = res.data;
      if (data is Map && data['error'] != null) return false;
      await _handleAuthResponse(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ── Register ───────────────────────────────────────────────────────────────
  /// Matches /auth/register expected body: {fullName, email, phone, password}
  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
      final digits = clean.length > 10 ? clean.substring(clean.length - 10) : clean;
      final res = await API.instance.authPost('/auth/register', {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': digits,
        'password': password,
      });
      await _handleAuthResponse(res.data);
      return true;
    } catch (e) {
      _setError(_parseError(e));
      return false;
    }
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.delete(key: K.keySession);
    API.instance.setToken(null);
    _session = const AuthSession.empty();
    _error = null;
    notifyListeners();
  }

  // ── Handle auth response ───────────────────────────────────────────────────
  /// Backend returns: { data: { session: { access_token, user }, profile } }
  /// OR: { data: { session: { access_token, user } } }
  /// OR on login: { data: { session: { access_token, user } } }
  Future<void> _handleAuthResponse(dynamic rawData) async {
    String? token;
    Map<String, dynamic>? userJson;

    try {
      if (rawData is Map) {
        // Try nested: data.session.access_token (register/OTP)
        final dataBlock = rawData['data'];
        if (dataBlock is Map) {
          final sessionBlock = dataBlock['session'];
          if (sessionBlock is Map) {
            token = sessionBlock['access_token'] as String?;
            final u = sessionBlock['user'];
            if (u is Map) userJson = u.cast<String, dynamic>();
          }
          // Merge profile data if available
          final profileBlock = dataBlock['profile'];
          if (profileBlock is Map && userJson != null) {
            userJson = {...userJson, ...profileBlock.cast<String, dynamic>()};
          }
        }
        // Fallback: direct access_token at top level
        token ??= rawData['access_token'] as String?;
        if (userJson == null) {
          final u = rawData['user'];
          if (u is Map) userJson = u.cast<String, dynamic>();
        }
      }
    } catch (_) {}

    if (token == null || token.isEmpty) {
      throw Exception('Authentication failed — no token received');
    }

    // Persist
    final toSave = jsonEncode({'access_token': token, 'user': userJson ?? {}});
    await _storage.write(key: K.keySession, value: toSave);

    API.instance.setToken(token);
    _session = AuthSession(
      accessToken: token,
      user: userJson != null ? AuthUser.fromJson(userJson) : null,
      isLoggedIn: true,
    );
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  void _setLoading(bool v) {
    _isLoading = v;
    if (v) _error = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _isLoading = false;
    _error = msg;
    notifyListeners();
  }

  String _parseError(dynamic e) {
    final s = e.toString();
    if (s.contains('DioException') || s.contains('DioError')) {
      // Always try to extract backend error message first
      final match = RegExp(r'"error"\s*:\s*"([^"]+)"').firstMatch(s);
      if (match != null) return match.group(1)!;
      if (s.contains('401')) return 'Invalid credentials. Please try again.';
      if (s.contains('400')) return 'Invalid request. Check your details.';
      if (s.contains('404')) return 'Account not found.';
      if (s.contains('429')) return 'Too many attempts. Please wait a moment.';
      if (s.contains('500') || s.contains('503')) return 'Server error. Please try again later.';
      return 'Network error. Check your internet connection.';
    }
    if (s.contains('SocketException') || s.contains('connection')) {
      return 'No internet connection. Please check your network.';
    }
    if (s.contains('TimeoutException') || s.contains('timeout')) {
      return 'Request timed out. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}

// ─── Providers ────────────────────────────────────────────────────────────────

final authProvider = ChangeNotifierProvider<AuthNotifier>((ref) {
  final n = AuthNotifier();
  n.init();
  return n;
});

final currentUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(authProvider).state.user;
});

final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).state.isLoggedIn;
});
