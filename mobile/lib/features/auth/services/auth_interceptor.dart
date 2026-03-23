import 'package:dio/dio.dart';
import 'auth_service.dart';

/// Dio interceptor that attaches the JWT Bearer token to every request
/// and handles 401 Unauthorized responses by clearing the stored token.
class AuthInterceptor extends Interceptor {
  final AuthService _authService;

  AuthInterceptor(this._authService);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _authService.getToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      await _authService.logout();
    }
    handler.next(err);
  }
}
