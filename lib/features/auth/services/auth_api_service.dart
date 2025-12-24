import '../../../core/config/app_config.dart';
import '../../../core/network/dio_client.dart';
import '../models/auth_response.dart';

/// API service for authentication
/// Handles register, login, and logout endpoints
class AuthApiService {
  final _dio = DioClient.instance.dio;

  /// Register a new user
  Future<AuthResponse> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _dio.post(
      AppConfig.registerEndpoint,
      data: <String, dynamic>{
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );

    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// Login with email and password
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post(
      AppConfig.loginEndpoint,
      data: <String, dynamic>{
        'email': email,
        'password': password,
      },
    );

    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }

  /// Logout the current user (revoke token)
  Future<void> logout() async {
    await _dio.post(AppConfig.logoutEndpoint);
  }
}


