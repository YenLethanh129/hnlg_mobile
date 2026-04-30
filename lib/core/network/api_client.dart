import 'package:dio/dio.dart';

class ApiClient {
  ApiClient({
    required String baseUrl,
    String? Function()? tokenProvider,
    bool Function(RequestOptions options)? shouldAttachToken,
  })
      : _tokenProvider = tokenProvider,
        _shouldAttachToken = shouldAttachToken,
        dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _tokenProvider?.call();
          final shouldAttach =
              _shouldAttachToken == null || _shouldAttachToken!(options);
          if (shouldAttach && token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio dio;
  String? Function()? _tokenProvider;
  bool Function(RequestOptions options)? _shouldAttachToken;

  void setTokenProvider(String? Function()? provider) {
    _tokenProvider = provider;
  }

  void setShouldAttachToken(bool Function(RequestOptions options)? predicate) {
    _shouldAttachToken = predicate;
  }
}
