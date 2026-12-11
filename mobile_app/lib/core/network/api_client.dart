import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

/// One shared HTTP client. Every API answers { success, data, message }.
/// get/post/put/patch/delete return the `data` part or throw ApiException.
class ApiClient {
  ApiClient._() {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(tokenKey);
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }
  static final ApiClient instance = ApiClient._();
  static const tokenKey = 'auth_token';

  final Dio _dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: AppConfig.requestTimeout,
    receiveTimeout: AppConfig.requestTimeout,
  ));

  Dio get dio => _dio; // special cases only (e.g. downloading a PDF as bytes)

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));
  Future<dynamic> post(String path, {dynamic body}) => _send(() => _dio.post(path, data: body));
  Future<dynamic> put(String path, {dynamic body}) => _send(() => _dio.put(path, data: body));
  Future<dynamic> patch(String path, {dynamic body}) => _send(() => _dio.patch(path, data: body));
  Future<dynamic> delete(String path, {dynamic body}) =>
      _send(() => _dio.delete(path, data: body));

  Future<dynamic> _send(Future<Response> Function() call) async {
    try {
      final res = await call();
      final body = res.data;
      if (body is Map && body['success'] == true) {
        return body['data'] ?? body;
      }
      throw ApiException((body is Map ? body['message'] : null) ?? 'Request failed', res.statusCode);
    } on DioException catch (e) {
      final data = e.response?.data;
      final msg = data is Map && data['message'] != null
          ? data['message'].toString()
          : 'Cannot reach server. Check your internet.';
      throw ApiException(msg, e.response?.statusCode);
    }
  }
}
