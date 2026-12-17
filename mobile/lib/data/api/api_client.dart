import 'package:dio/dio.dart';
import '../../app/config.dart';

class ApiException implements Exception {
  ApiException(this.message, [this.statusCode]);
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

/// Thin Dio wrapper: adds the bearer token, turns errors into readable [ApiException]s
/// and reports expired sessions through [onUnauthorized].
class ApiClient {
  ApiClient({required this.tokenProvider, required this.onUnauthorized, String? baseUrl, Duration receiveTimeout = const Duration(seconds: 60)})
      : _baseUrl = baseUrl ?? AppConfig.apiUrl,
        _dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? AppConfig.apiUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: receiveTimeout, // AI calls can take a while
          contentType: 'application/json',
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final token = tokenProvider();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }

  final Dio _dio;
  final String _baseUrl;
  final String? Function() tokenProvider;
  final void Function() onUnauthorized;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) => _send(() => _dio.get(path, queryParameters: query));
  Future<dynamic> post(String path, [Object? body]) => _send(() => _dio.post(path, data: body));
  Future<dynamic> patch(String path, Object body) => _send(() => _dio.patch(path, data: body));
  Future<dynamic> delete(String path, [Object? body]) => _send(() => _dio.delete(path, data: body));

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      return (await call()).data;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final isAuthRoute = e.requestOptions.path.startsWith('/auth/');
      if (status == 401 && !isAuthRoute) onUnauthorized();
      throw ApiException(_message(e, _baseUrl), status);
    }
  }

  static String _message(DioException e, String baseUrl) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join('\n') : m.toString();
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
        return 'Cannot reach the server. Is it running at $baseUrl?';
      case DioExceptionType.receiveTimeout:
        return 'The server took too long to answer. Please try again.';
      default:
        return 'Something went wrong (${e.response?.statusCode ?? e.type.name}).';
    }
  }
}
