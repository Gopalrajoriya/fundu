import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  // ── OTP send — Firebase Phone Auth (matches website's sendOtp flow) ──────
  // Step 1: Firebase verificationId stored here
  String? _firebaseVerificationId;

  Future<({bool success, String? serverMessage})> sendOtp(String phone) async {
    _setLoading(true);
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    final digits = clean.length > 10 ? clean.substring(clean.length - 10) : clean;
    final phoneWithCode = '+91$digits';

    try {
      // Try Firebase Phone Auth first (same as website)
      final completer = Completer<({bool success, String? error})>();

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneWithCode,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verify (Android only) — sign in directly
          try {
            final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
            final idToken = await userCred.user?.getIdToken();
            if (idToken != null) {
              await _verifyWithBackend(idToken, digits);
              if (!completer.isCompleted) {
                completer.complete((success: true, error: null));
              }
            }
          } catch (e) {
            if (!completer.isCompleted) {
              completer.complete((success: false, error: e.toString()));
            }
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!completer.isCompleted) {
            completer.complete((success: false, error: e.message ?? e.code));
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          _firebaseVerificationId = verificationId;
          if (!completer.isCompleted) {
            completer.complete((success: true, error: null));
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _firebaseVerificationId = verificationId;
          if (!completer.isCompleted) {
            completer.complete((success: true, error: null));
          }
        },
      );

      final result = await completer.future;
      _setLoading(false);

      if (result.success) {
        return (success: true, serverMessage: 'OTP sent to $phoneWithCode');
      } else {
        // Firebase failed — try backend OTP as fallback
        return await _sendBackendOtp(digits);
      }
    } catch (e) {
      _setLoading(false);
      // Firebase exception — fallback to backend
      return await _sendBackendOtp(digits);
    }
  }

  Future<({bool success, String? serverMessage})> _sendBackendOtp(String digits) async {
    try {
      final res = await API.instance.authPost('/auth/otp/send', {'phone': digits});
      _setLoading(false);
      final data = res.data;
      if (data is Map && data['error'] != null) {
        return (success: false, serverMessage: data['error'] as String);
      }
      return (success: true, serverMessage: 'OTP sent');
    } catch (e) {
      _setLoading(false);
      return (success: false, serverMessage: _parseError(e));
    }
  }

  // ── OTP verify — Firebase first, then backend fallback ────────────────────
  Future<bool> verifyOtp(String phone, String otp) async {
    _setLoading(true);
    final clean = phone.replaceAll(RegExp(r'[^\d]'), '');
    final digits = clean.length > 10 ? clean.substring(clean.length - 10) : clean;

    // Try Firebase verification if we have a verificationId
    if (_firebaseVerificationId != null) {
      try {
        final credential = PhoneAuthProvider.credential(
          verificationId: _firebaseVerificationId!,
          smsCode: otp.trim(),
        );
        final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
        final idToken = await userCred.user?.getIdToken();

        if (idToken != null) {
          // Send Firebase idToken to backend → get JWT
          final success = await _verifyWithBackend(idToken, digits);
          if (success) return true;
        }
      } on FirebaseAuthException catch (e) {
        final msg = e.code == 'invalid-verification-code'
            ? 'Incorrect OTP. Please check and try again.'
            : e.code == 'session-expired'
                ? 'OTP has expired. Please request a new one.'
                : e.message ?? 'OTP verification failed.';
        _setError(msg);
        return false;
      } catch (_) {
        // Fall through to backend verify
      }
    }

    // Backend OTP verify fallback
    try {
      final res = await API.instance.authPost('/auth/otp/verify', {
        'phone': digits,
        'otp': otp.trim(),
      });
      final data = res.data;
      if (data is Map && data['error'] != null) {
        _setError(data['error'] as String);
        return false;
      }
      await _handleAuthResponse(data);
      return true;
    } catch (e) {
      final errStr = e.toString();
      final match = RegExp(r'"error"\s*:\s*"([^"]+)"').firstMatch(errStr);
      _setError(match?.group(1) ?? _parseError(e));
      return false;
    }
  }

  // Send Firebase idToken to backend /auth/otp/verify-firebase
  Future<bool> _verifyWithBackend(String idToken, String phone) async {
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
    // DioException with response body
    if (s.contains('DioException') || s.contains('DioError')) {
      // Try to extract backend error message from the exception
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
