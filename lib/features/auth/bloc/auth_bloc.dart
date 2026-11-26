import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/api/auth_api.dart';
import '../../../core/services/realtime_service.dart';
import '../../../core/services/live_end_on_swipe.dart';
import '../../../core/models/app_user.dart';
import 'package:google_sign_in/google_sign_in.dart';
part 'auth_event.dart';


part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthApi          _authApi;
  final FlutterSecureStorage _storage;
  final RealtimeService  _realtime;

  AuthBloc({
    required AuthApi           authApi,
    required FlutterSecureStorage storage,
    required RealtimeService   realtime,
  })  : _authApi  = authApi,
        _storage  = storage,
        _realtime = realtime,
        super(AuthInitial()) {
    on<AuthCheckEvent>(_onCheck);
    on<LoginEvent>(_onLogin);
    on<RegisterEvent>(_onRegister);
    on<SendOtpEvent>(_onSendOtp);
    on<VerifyOtpEvent>(_onVerifyOtp);
    on<LogoutEvent>(_onLogout);
    on<GoogleLoginEvent>(_onGoogleLogin);
    on<RefreshUserEvent>(_onRefreshUser);
  }

  static const _cachedUserKey = 'cached_user';

  /// FAST STARTUP
  /// 1. Token + cached user → AuthAuthenticated immediately (splash can leave
  ///    in ~1 s, no network wait).
  /// 2. /auth/me refreshes the user in the background.
  /// 3. Token is deleted ONLY when the server really rejects it (401/403) —
  ///    a slow or offline network no longer logs the user out.
  Future<void> _onCheck(AuthCheckEvent e, Emitter<AuthState> emit) async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) {
      emit(AuthUnauthenticated());
      return;
    }

    // 1) Instant login from cache
    AppUser? cached;
    try {
      final raw = await _storage.read(key: _cachedUserKey);
      if (raw != null && raw.isNotEmpty) {
        cached = AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        emit(AuthAuthenticated(cached));
        unawaited(_realtime.reconnectWithNewToken()); // WS connects in background
      }
    } catch (_) {
      cached = null; // corrupt cache → fall back to network
    }

    // 2) Fresh user from the server
    try {
      final json = await _authApi.meJson()
          .timeout(Duration(seconds: cached != null ? 20 : 6));
      final user = AppUser.fromJson(json);
      unawaited(_storage.write(key: _cachedUserKey, value: jsonEncode(json)));
      if (cached == null) {
        unawaited(_realtime.reconnectWithNewToken());
      }
      emit(AuthAuthenticated(user));
    } catch (ex) {
      final code = ex is DioException ? ex.response?.statusCode : null;
      if (code == 401 || code == 403) {
        // Token really invalid / account blocked → log out
        await _storage.delete(key: 'auth_token');
        await _storage.delete(key: _cachedUserKey);
        _realtime.disconnect();
        emit(AuthUnauthenticated());
      } else if (cached == null) {
        // Network problem and nothing cached → show login, but KEEP the token
        // so the next app start can still auto-login.
        emit(AuthUnauthenticated());
      }
      // cached != null → stay logged in with cached data
    }
  }

  /// Save the current user on the device so the next app start is instant.
  Future<void> _cacheMe() async {
    try {
      final json = await _authApi.meJson();
      await _storage.write(key: _cachedUserKey, value: jsonEncode(json));
    } catch (_) {}
  }

  Future<void> _onLogin(LoginEvent e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authApi.login(email: e.email, password: e.password);
      await _storage.write(key: 'auth_token', value: result.token);
      unawaited(_realtime.reconnectWithNewToken()); // connect WS in background
      // Save token BEFORE emitting authenticated state
      await _storage.write(key: 'auth_token', value: result.token);
      emit(AuthAuthenticated(result.user));
      unawaited(_cacheMe());
    } catch (ex) {
      emit(AuthError(_clean(ex)));
    }
  }

  Future<void> _onRegister(RegisterEvent e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authApi.register(
        username: e.username,
        email:    e.email,
        password: e.password,
      );
      await _storage.write(key: 'auth_token', value: result.token);
      await _realtime.reconnectWithNewToken(); // connect WS after register
      // Save token BEFORE emitting authenticated state
      await _storage.write(key: 'auth_token', value: result.token);
      emit(AuthAuthenticated(result.user));
      unawaited(_cacheMe());
    } catch (ex) {
      emit(AuthError(_clean(ex)));
    }
  }

  Future<void> _onSendOtp(SendOtpEvent e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _authApi.sendOtp(e.phone);
      emit(AuthOtpSent(e.phone));
    } catch (ex) {
      emit(AuthError(_clean(ex)));
    }
  }

  Future<void> _onVerifyOtp(VerifyOtpEvent e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await _authApi.verifyOtp(phone: e.phone, code: e.code);
      await _storage.write(key: 'auth_token', value: result.token);
      // Save token BEFORE emitting authenticated state
      await _storage.write(key: 'auth_token', value: result.token);
      emit(AuthAuthenticated(result.user));
      unawaited(_cacheMe());
    } catch (ex) {
      emit(AuthError(_clean(ex)));
    }
  }

  // Web client ID (google-services.json → "client_type": 3)
  static const _webClientId =
      '464451645285-oeh6au6rvuilil8ajas1jep9h9e66eal.apps.googleusercontent.com';

  static final _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    serverClientId: _webClientId, // without this Android often returns no idToken
  );

  Future<void> _onGoogleLogin(
      GoogleLoginEvent e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      // Sign out first to force account picker — prevents auto-selecting cached account
      await _googleSignIn.signOut();
      final account = await _googleSignIn.signIn();
      if (account == null) {
        emit(AuthError('Google sign-in cancelled.'));
        return;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken ?? '';
      if (idToken.isEmpty) {
        emit(AuthError('Google sign-in failed (no ID token). Please update the app.'));
        return;
      }

      final result = await _authApi.googleLogin(
        idToken:     idToken,
        googleId:    account.id,
        email:       account.email,
        displayName: account.displayName,
        avatarUrl:   account.photoUrl,
      );

      // Save token BEFORE emitting authenticated state
      await _storage.write(key: 'auth_token', value: result.token);
      unawaited(_realtime.reconnectWithNewToken());
      emit(AuthAuthenticated(result.user));
      unawaited(_cacheMe());
    } on PlatformException catch (ex) {
      // ApiException 10 = SHA-1 / package not registered in Firebase
      final msg = RegExp(r'Api(Exception)?:?\s*10\b').hasMatch('${ex.message} ${ex.details}')
          ? 'Google sign-in is not configured for this app build (SHA-1). Please contact support.'
          : 'Google sign-in failed. Please try again.';
      emit(AuthError(msg));
    } catch (ex) {
      emit(AuthError(_clean(ex)));
    }
  }

  Future<void> _onRefreshUser(
    RefreshUserEvent e,
    Emitter<AuthState> emit,
  ) async {
    try {
      final user = await _authApi.me();
      if (state is AuthAuthenticated) {
        emit(AuthAuthenticated(user));
      }
    } catch (_) {
      // Silently fail — don't log out on refresh error
    }
  }

  Future<void> _onLogout(LogoutEvent e, Emitter<AuthState> emit) async {
    await LiveEndOnSwipe.stop(); // live_auto_end_v1: forget a saved live + token
    _realtime.disconnect();
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: _cachedUserKey);
    try { await _authApi.logout(); } catch (_) {}
    // Sign out of Google so account picker shows on next login
    try { await _googleSignIn.signOut(); } catch (_) {}
    emit(AuthUnauthenticated());

  }

  String _clean(Object ex) {
    if (ex is DioException) {
      final data = ex.response?.data;
      if (data is Map) {
        // Extract first validation error if present
        final errors = data['errors'] as Map?;
        if (errors != null && errors.isNotEmpty) {
          final first = errors.values.first;
          if (first is List && first.isNotEmpty) return first.first.toString();
        }
        // Fall back to message field
        final msg = data['message'] as String?;
        if (msg != null && msg.isNotEmpty) return msg;
      }
      // HTTP status fallback
      final code = ex.response?.statusCode;
      if (code == 422) return 'Invalid data. Please check your inputs.';
      if (code == 409) return 'Username or email already taken.';
      if (code == 401) return 'Invalid credentials.';
      if (code == 500) return 'Server error. Please try again.';
    }
    return ex.toString()
        .replaceAll('Exception: ', '')
        .replaceAll('DioException: ', '');
  }
}