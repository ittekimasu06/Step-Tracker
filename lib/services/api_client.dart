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
        onError: (error, handler) async {
          final options = error.requestOptions;
          final isPinned = options.extra['pinned'] == true;
          final alreadyRefreshed = options.extra['refreshed'] == true;

          // Request dùng token đã ghim (StepTracker) tự lo việc refresh của riêng nó -
          // xem [StepTracker]. KHÔNG được thử refresh bằng refresh token ambient ở đây,
          // và càng không được gọi onUnauthorized (đăng xuất phiên hiện tại) chỉ vì một
          // tracker nền không liên quan vừa gặp 401 - đúng bất biến mà việc ghim token đã
          // thiết lập từ đầu.
          if (error.response?.statusCode == 401 && !isPinned && !alreadyRefreshed) {
            final refreshToken = await getRefreshToken();
            final newAccessToken = refreshToken == null
                ? null
                : await refreshAccessToken(refreshToken: refreshToken);
            if (newAccessToken != null) {
              options.extra['refreshed'] = true;
              options.headers['Authorization'] = 'Bearer $newAccessToken';
              try {
                final retried = await _dio.fetch(options);
                handler.resolve(retried);
                return;
              } on DioException catch (retryError) {
                handler.next(retryError);
                return;
              }
            }
            // Không có refresh token, hoặc bản thân nó cũng không còn dùng được - phiên
            // này thực sự đã hết hạn.
            await clearToken();
            onUnauthorized?.call();
            handler.next(error);
            return;
          }

          handler.next(error);
        },
      ),
    );
  }

  static ApiClient? _instance;
  static ApiClient get instance => _instance ??= ApiClient._();

  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'auth_refresh_token';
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

  Future<void> saveRefreshToken(String token) =>
      _storage.write(key: _refreshTokenKey, value: token);

  Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

  /// Xóa cả access token lẫn refresh token - mọi call site đều gọi hàm này
  /// đúng lúc một phiên thực sự kết thúc (đăng xuất, 401 không thể refresh,
  /// xóa tài khoản), nên luôn muốn xóa cả hai cùng lúc; không có call site
  /// nào chỉ muốn xóa một trong hai.
  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }

  /// Xin một access token mới bằng [refreshToken]. [persist] mặc định true
  /// nghĩa là access token mới (nếu thành công) được lưu đè lên token ambient
  /// đang dùng - truyền false khi caller tự ghim và tự giữ token của riêng nó
  /// (xem [StepTracker]), để không đụng tới session ambient có thể đã khác.
  /// Trả về null nếu refresh thất bại (refresh token không hợp lệ/đã hết
  /// hạn/đã bị thu hồi) thay vì ném lỗi, để caller tự quyết định bước tiếp
  /// theo (coi như chưa đăng nhập, hay giữ nguyên token cũ chờ lượt sau).
  Future<String?> refreshAccessToken({
    required String refreshToken,
    bool persist = true,
  }) async {
    try {
      final data = await post('/auth/refresh', data: {'refreshToken': refreshToken});
      final newAccessToken = data['token'] as String?;
      if (newAccessToken != null && persist) {
        await saveToken(newAccessToken);
      }
      return newAccessToken;
    } on ApiException {
      return null;
    }
  }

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
    // `extra['pinned']` đánh dấu để interceptor onError ở trên biết đây không phải một
    // request dùng session ambient - xem onError để biết tại sao điều đó quan trọng.
    return Options(headers: {'Authorization': 'Bearer $token'}, extra: {'pinned': true});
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
