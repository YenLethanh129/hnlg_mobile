import 'package:dio/dio.dart';

import '../models/auth_session.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}

abstract class AuthRepository {
  Future<AuthSession> login({
    required String phoneNumber,
    required String password,
  });

  Future<AuthSession> register({
    required String phoneNumber,
    required String password,
  });

  Future<bool> checkTokenHealthy();
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio);

  final Dio _dio;

  @override
  Future<AuthSession> login({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/login',
        data: {'phoneNumber': phoneNumber, 'password': password},
      );

      return AuthSession.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw AuthException(_messageFromDio(error, fallback: 'Login failed.'));
    }
  }

  @override
  Future<AuthSession> register({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/auth/register',
        data: {'phoneNumber': phoneNumber, 'password': password},
      );

      return AuthSession.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw AuthException(_messageFromDio(error, fallback: 'Register failed.'));
    }
  }

  @override
  Future<bool> checkTokenHealthy() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/api/auth/healthy');
      final data = response.data ?? const {};
      return data['valid'] == true;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        return false;
      }
      throw AuthException(
        _messageFromDio(error, fallback: 'Token check failed.'),
      );
    }
  }

  String _messageFromDio(DioException error, {required String fallback}) {
    final data = error.response?.data;
    if (data is Map<String, dynamic> && data['message'] is String) {
      return data['message'] as String;
    }
    return fallback;
  }
}
