import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/models/user.dart';

/// Service for managing authentication tokens and user data
/// Uses secure storage to persist tokens and user information
class TokenStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  /// Save authentication token
  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  /// Get stored authentication token
  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  /// Save user data
  Future<void> saveUser(User user) async {
    final String userJson = jsonEncode(user.toJson());
    await _storage.write(key: _userKey, value: userJson);
  }

  /// Get stored user data
  Future<User?> getUser() async {
    final String? userJson = await _storage.read(key: _userKey);
    if (userJson == null) return null;
    try {
      final Map<String, dynamic> userMap =
          jsonDecode(userJson) as Map<String, dynamic>;
      return User.fromJson(userMap);
    } catch (_) {
      return null;
    }
  }

  /// Delete stored authentication token and user data
  Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  /// Check if user is authenticated (has a token)
  Future<bool> isAuthenticated() async {
    final String? token = await getToken();
    return token != null && token.isNotEmpty;
  }
}


