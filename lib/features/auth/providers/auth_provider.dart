import 'package:flutter/foundation.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_response.dart';
import '../models/user.dart';
import '../services/auth_api_service.dart';

/// Authentication state base class
abstract class AuthState {
  const AuthState();
}

/// Initial state - checking authentication status
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Loading state - authentication operation in progress
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Authenticated state - user is logged in
class AuthAuthenticated extends AuthState {
  final User user;

  const AuthAuthenticated(this.user);
}

/// Unauthenticated state - user is not logged in
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Error state - authentication operation failed
class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);
}

/// Provider for managing authentication state and operations
class AuthProvider extends ChangeNotifier {
  final AuthApiService _authApiService;
  final TokenStorage _tokenStorage;

  AuthState _state = const AuthInitial();
  AuthState get state => _state;

  AuthProvider({
    AuthApiService? authApiService,
    TokenStorage? tokenStorage,
  })  : _authApiService = authApiService ?? AuthApiService(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  void _setState(AuthState newState) {
    _state = newState;
    notifyListeners();
  }

  /// Register a new user
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _setState(const AuthLoading());

    try {
      final AuthResponse authResponse = await _authApiService.register(
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

      await _persistAuth(authResponse);
      _setState(AuthAuthenticated(authResponse.user));
    } catch (e) {
      final String errorMessage = e.toString().replaceAll('Exception: ', '');
      _setState(AuthError(errorMessage));
    }
  }

  /// Login with email and password
  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setState(const AuthLoading());

    try {
      final AuthResponse authResponse = await _authApiService.login(
        email: email,
        password: password,
      );

      await _persistAuth(authResponse);
      _setState(AuthAuthenticated(authResponse.user));
    } catch (e) {
      final String errorMessage = e.toString().replaceAll('Exception: ', '');
      _setState(AuthError(errorMessage));
    }
  }

  /// Logout current user
  Future<void> logout() async {
    _setState(const AuthLoading());

    try {
      await _authApiService.logout();
    } catch (_) {
      // Even if logout fails on server, clear local token
    } finally {
      await _tokenStorage.deleteToken();
      _updateDioToken(null);
      _setState(const AuthUnauthenticated());
    }
  }

  /// Initialize auth state with stored token and user data
  Future<void> initialize() async {
    _setState(const AuthLoading());

    final String? token = await _tokenStorage.getToken();
    final User? user = await _tokenStorage.getUser();

    if (token != null && token.isNotEmpty && user != null) {
      _updateDioToken(token);
      _setState(AuthAuthenticated(user));
    } else {
      if (token != null) await _tokenStorage.deleteToken();
      _setState(const AuthUnauthenticated());
    }
  }

  /// Internal helper: persist token/user and update dio
  Future<void> _persistAuth(AuthResponse authResponse) async {
    await _tokenStorage.saveToken(authResponse.token);
    await _tokenStorage.saveUser(authResponse.user);
    _updateDioToken(authResponse.token);
  }

  /// Update Dio client with authentication token
  void _updateDioToken(String? token) {
    final dio = DioClient.instance.dio;
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      dio.options.headers.remove('Authorization');
    }
  }
}


