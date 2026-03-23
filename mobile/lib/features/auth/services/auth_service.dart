import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/auth_result.dart';

const _tokenKey = 'jwt_token';

class AuthService {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  AuthService({
    required Dio dio,
    FlutterSecureStorage? storage,
  })  : _dio = dio,
        _storage = storage ?? const FlutterSecureStorage();

  /// Logs in with [studentId] and [password].
  /// Stores the JWT token in secure storage on success.
  Future<AuthResult> login({
    required String studentId,
    required String password,
  }) async {
    final response = await _dio.post(
      '/api/v1/auth/login',
      data: {'student_id': studentId, 'password': password},
    );
    final result = AuthResult.fromJson(response.data as Map<String, dynamic>);
    await _storage.write(key: _tokenKey, value: result.token);
    return result;
  }

  /// Changes the password for the currently authenticated user.
  Future<void> changePassword({required String newPassword}) async {
    await _dio.post(
      '/api/v1/auth/change-password',
      data: {'new_password': newPassword},
    );
  }

  /// Returns the stored JWT token, or null if not logged in.
  Future<String?> getToken() => _storage.read(key: _tokenKey);

  /// Deletes the stored JWT token.
  Future<void> logout() => _storage.delete(key: _tokenKey);
}
