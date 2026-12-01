import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = true,
    this.isSigningIn = false,
  });

  final Map<String, dynamic>? user;
  final bool isLoading;
  final bool isSigningIn;
  bool get isAuthenticated => user != null;

  AuthState copyWith({
    Map<String, dynamic>? user,
    bool? isLoading,
    bool? isSigningIn,
  }) =>
      AuthState(
        user: user ?? this.user,
        isLoading: isLoading ?? this.isLoading,
        isSigningIn: isSigningIn ?? this.isSigningIn,
      );
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.read(apiClientProvider));
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._api)
      : _startupStartedAt = DateTime.now(),
        super(const AuthState()) {
    _api.onAuthenticationExpired = () {
      state = const AuthState(isLoading: false);
    };
    _restore();
  }

  final ApiClient _api;
  final DateTime _startupStartedAt;

  static const _minimumSplashDuration = Duration(milliseconds: 850);

  Future<void> _restore() async {
    Map<String, dynamic>? user;
    try {
      final token = await _api.readAccessToken();
      if (token != null) user = await _api.currentUser();
    } on DioException catch (error) {
      // Only a server-side 401 (after the interceptor's refresh attempt) ends the session. Offline, timeouts and 5xx keep the stored tokens.
      if (error.response?.statusCode == 401) await _api.clearTokens();
    }
    final elapsed = DateTime.now().difference(_startupStartedAt);
    if (elapsed < _minimumSplashDuration) {
      await Future<void>.delayed(_minimumSplashDuration - elapsed);
    }
    state = AuthState(user: user, isLoading: false);
  }

  Future<void> signIn(String email, String password) async {
    state = state.copyWith(isSigningIn: true);
    try {
      final user = await _api.login(email.trim(), password);
      state = AuthState(user: user, isLoading: false);
    } finally {
      if (state.isSigningIn) {
        state = state.copyWith(isSigningIn: false);
      }
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSigningIn: true);
    try {
      final user = await _api.signUp(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      state = AuthState(user: user, isLoading: false);
    } finally {
      if (state.isSigningIn) {
        state = state.copyWith(isSigningIn: false);
      }
    }
  }

  Future<void> signOut() async {
    try {
      await _api.logout();
    } finally {
      state = const AuthState(isLoading: false);
    }
  }

  Future<void> updateProfile({
    required String fullName,
    required String email,
    String? currentPassword,
    String? newPassword,
  }) async {
    final user = await _api.put(
      '/auth/me',
      data: {
        'fullName': fullName,
        'email': email,
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
    state = state.copyWith(user: user);
  }
}

/// Signs out, warns if the server could not revoke the session, then returns to /login.
Future<void> signOutAndGoToLogin(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(authProvider.notifier).signOut();
  } on DioException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Signed out locally, but the server could not revoke this session.'),
        ),
      );
    }
  } finally {
    if (context.mounted) context.go('/login');
  }
}
