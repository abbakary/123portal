import 'package:dio/dio.dart';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../exceptions/app_exception.dart';
import '../storage/token_store.dart';

class ApiClient {
  ApiClient({required AppConfig config, required TokenStore tokenStore})
      : _dio = Dio(BaseOptions(baseUrl: config.apiBaseUrl)),
        _tokenStore = tokenStore {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStore.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Token $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response != null) {
            handler.next(error);
          } else {
            handler.reject(
              DioException(requestOptions: error.requestOptions, error: error.error),
            );
          }
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStore _tokenStore;

  String get baseUrl => _dio.options.baseUrl;

  String resolveUrl(String path) {
    if (path.isEmpty) {
      return baseUrl;
    }
    final uri = Uri.parse(baseUrl);
    if (path.startsWith('http')) {
      return path;
    }
    return uri.resolve(path).toString();
  }

  Future<Response<T>> get<T>(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('GET $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  Future<List<int>> getBytes(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get<List<int>>(path, queryParameters: queryParameters, options: Options(responseType: ResponseType.bytes));
      return response.data ?? <int>[];
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('GET(bytes) $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  Future<Response<T>> post<T>(String path, {Object? data, Map<String, dynamic>? queryParameters}) async {
    try {
      return await _dio.post<T>(path, data: data, queryParameters: queryParameters);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('POST $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  Future<Response<T>> put<T>(String path, {Object? data}) async {
    try {
      return await _dio.put<T>(path, data: data);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('PUT $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) async {
    try {
      return await _dio.patch<T>(path, data: data);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('PATCH $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  Future<Response<T>> delete<T>(String path, {Object? data}) async {
    try {
      return await _dio.delete<T>(path, data: data);
    } on DioException catch (error) {
      final code = error.response?.statusCode;
      final detail = _extractServerMessage(error.response);
      throw AppException('DELETE $path failed${code != null ? ' ($code)' : ''}${detail.isNotEmpty ? ': $detail' : ''}', cause: error);
    }
  }

  String _extractServerMessage(Response<dynamic>? response) {
    if (response == null) return '';
    final data = response.data;
    if (data is String) return data;
    if (data is Map<String, dynamic>) {
      if (data['detail'] is String) return data['detail'] as String;
      for (final entry in data.entries) {
        final value = entry.value;
        if (value is String) return '${entry.key}: $value';
        if (value is List && value.isNotEmpty) return '${entry.key}: ${value.first}';
        if (value is Map && value.isNotEmpty) return '${entry.key}: ${value.values.first}';
      }
    }
    return '';
  }
}
