import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Được ném ra cho mọi request thất bại, kèm một message an toàn để hiển thị
/// cho người dùng.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Giao tiếp với backend Spring Boot và lưu trữ JWT mà backend cấp.
///
/// Base URL mặc định tùy theo platform: 10.0.2.2 là alias của Android
/// emulator trỏ tới localhost của máy host, điều mà "localhost" thường
/// không chạm tới được từ bên trong emulator. Ghi đè bằng
/// --dart-define=API_BASE_URL=... khi chạy trên thiết bị thật, cổng khác,
/// hoặc một backend đã triển khai.
class ApiClient {
  ApiClient._() {
    final baseUrl = _configuredBaseUrl.isNotEmpty
        ? _configuredBaseUrl
        : _defaultBaseUrlForPlatform();

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Caller có thể ghim một request vào một token cụ thể (xem tham số
          // `token` của [get]/[put]) thay vì dùng token đang đăng nhập hiện
          // tại - không được ghi đè nó bằng token ambient.
          if (!options.headers.containsKey('Authorization')) {
            final token = await getToken();
            if (token != null) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) {
          if (error.response?.statusCode == 401) {
            clearToken();
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  static ApiClient? _instance;
  static ApiClient get instance => _instance ??= ApiClient._();

  static const String _tokenKey = 'auth_token';
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String _defaultBaseUrlForPlatform() {
    if (kIsWeb) return 'http://localhost:8080/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080/api';
    }
    return 'http://localhost:8080/api';
  }

  final _storage = const FlutterSecureStorage();
  late final Dio _dio;

  /// Được gọi mỗi khi một request trả về 401, để các listener (AuthProvider)
  /// có thể xóa trạng thái auth trong bộ nhớ của chúng cho khớp với token đã
  /// lưu vừa bị xóa.
  void Function()? onUnauthorized;

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  /// [token], nếu được truyền vào, sẽ ghim request này vào đúng token đó
  /// thay vì token đang đăng nhập hiện tại - xem [StepTracker] để biết tại
  /// sao điều này quan trọng: một request được xây dựng từ dữ liệu thu thập
  /// dưới một tài khoản không bao giờ được gửi dưới session của một tài
  /// khoản khác.
  Future<Map<String, dynamic>> get(String path, {String? token}) async {
    final response = await _send(
      () => _dio.get<Map<String, dynamic>>(path, options: _optionsFor(token)),
    );
    return response.data ?? const {};
  }

  Future<Map<String, dynamic>> post(String path, {Object? data, String? token}) async {
    final response = await _send(
      () => _dio.post<Map<String, dynamic>>(path, data: data, options: _optionsFor(token)),
    );
    return response.data ?? const {};
  }

  Future<Map<String, dynamic>> put(String path, {Object? data, String? token}) async {
    final response = await _send(
      () => _dio.put<Map<String, dynamic>>(path, data: data, options: _optionsFor(token)),
    );
    return response.data ?? const {};
  }

  Options? _optionsFor(String? token) {
    if (token == null) return null;
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<void> delete(String path) async {
    await _send(() => _dio.delete<void>(path));
  }

  Future<Response<T>> _send<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw ApiException(_messageFor(e), statusCode: e.response?.statusCode);
    }
  }

  String _messageFor(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out. Check your network and try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach the server. Check your network and try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}
