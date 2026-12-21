import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';

class AuthService {
  static AuthService? _instance;
  static AuthService get instance => _instance ??= AuthService._();
  AuthService._();

  final _api = ApiClient.instance;
  bool _googleSignInInitialized = false;

  Future<bool> get isSignedIn async => await _api.getToken() != null;

  /// Đọc token đã lưu, nếu có, và báo cáo xem token đó có vẻ còn dùng được
  /// không (tồn tại và chưa quá hạn). Đây chỉ là kiểm tra cục bộ, offline -
  /// không xác nhận tài khoản còn tồn tại hay chữ ký còn nguyên vẹn; request
  /// có xác thực đầu tiên trả về 401 sẽ xóa token qua
  /// [ApiClient.onUnauthorized].
  Future<bool> hasValidStoredSession() async {
    final token = await _api.getToken();
    if (token == null) return false;
    if (_isExpired(token)) {
      await _api.clearToken();
      return false;
    }
    return true;
  }

  /// *Không* đăng nhập cho người dùng - tài khoản chưa dùng được cho tới khi
  /// [verifyEmail] thành công (backend hoàn toàn không trả về token ở bước
  /// này nữa), khác với mọi method khác trong class này.
  Future<void> registerWithEmail({
    required String email,
    required String username,
    required String password,
  }) async {
    await _api.post(
      '/auth/register',
      data: {
        'email': email,
        'username': username,
        'password': password,
        'passwordConfirm': password,
      },
    );
  }

  Future<String> verifyEmail({required String email, required String code}) async {
    final data = await _api.post(
      '/auth/verify-email',
      data: {'email': email, 'code': code},
    );
    final token = data['token'] as String;
    await _api.saveToken(token);
    return token;
  }

  Future<void> resendVerificationCode(String email) async {
    await _api.post('/auth/resend-verification', data: {'email': email});
  }

  /// Luôn thành công từ góc nhìn của caller - backend trả về cùng một
  /// message chung chung bất kể [email] có phải tài khoản đã đăng ký hay
  /// không, nên hàm này không bao giờ ném lỗi "not found" (xem
  /// AuthController.forgotPassword).
  Future<void> requestPasswordReset(String email) async {
    await _api.post('/auth/forgot-password', data: {'email': email});
  }

  /// Khi thành công, đăng nhập ngay cho caller bằng mật khẩu mới - giống
  /// [verifyEmail], không cần bước đăng nhập riêng sau đó.
  Future<String> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final data = await _api.post(
      '/auth/reset-password',
      data: {
        'email': email,
        'code': code,
        'newPassword': newPassword,
        'newPasswordConfirm': newPassword,
      },
    );
    final token = data['token'] as String;
    await _api.saveToken(token);
    return token;
  }

  Future<void> requestEmailChange({
    required String currentPassword,
    required String newEmail,
  }) async {
    await _api.post(
      '/profile/email/change',
      data: {'currentPassword': currentPassword, 'newEmail': newEmail},
    );
  }

  /// Khi thành công, thay vào token vừa được trả về - subject của token cũ
  /// (email cũ) ngừng xác thực được bất cứ thứ gì ngay khi thay đổi được
  /// commit ở phía server.
  Future<String> confirmEmailChange(String code) async {
    final data = await _api.post('/profile/email/confirm', data: {'code': code});
    final token = data['token'] as String;
    await _api.saveToken(token);
    return token;
  }

  Future<void> resendEmailChangeCode() async {
    await _api.post('/profile/email/resend');
  }

  Future<String> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final token = data['token'] as String;
    await _api.saveToken(token);
    return token;
  }

  /// Đăng nhập bằng Google trên Android/iOS. Không khả dụng trên web - xem
  /// [GoogleSignIn.supportsAuthenticate], luôn trả về false ở plugin web vì
  /// SDK web của Google yêu cầu nút bấm tự render riêng thay vì gọi bằng
  /// code.
  Future<String> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn.instance;
    if (!googleSignIn.supportsAuthenticate()) {
      throw ApiException('Google sign-in is not available on this platform yet.');
    }

    await _ensureGoogleSignInInitialized();

    final GoogleSignInAccount account;
    try {
      account = await googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      throw ApiException(e.description ?? 'Google sign-in failed.');
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw ApiException('Google did not return an ID token.');
    }

    final data = await _api.post('/auth/google', data: {'idToken': idToken});
    final token = data['token'] as String;
    await _api.saveToken(token);
    return token;
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    const webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    await GoogleSignIn.instance.initialize(
      serverClientId: webClientId.isEmpty ? null : webClientId,
    );
    _googleSignInInitialized = true;
  }

  Future<void> signOut() async {
    await _api.clearToken();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Cố gắng tốt nhất có thể - một lần đăng xuất Google cục bộ thất bại
        // không nên chặn việc đăng xuất khỏi app.
      }
    }
  }

  Future<void> deleteAccount() async {
    await _api.delete('/profile');
    await signOut();
  }

  /// Email của người dùng đã đăng nhập (claim `sub` của JWT), hoặc null nếu
  /// không có token nào được lưu.
  Future<String?> currentUserEmail() async {
    final token = await _api.getToken();
    if (token == null) return null;
    return emailFromToken(token);
  }

  /// Đọc thẳng claim `sub` từ một JWT cụ thể, không đụng tới token đang được
  /// lưu hiện tại. Được [StepTracker] sử dụng, vì nó tự ghim vào một token đã
  /// chụp lại cho suốt vòng đời của mình thay vì dùng session đăng nhập
  /// ambient (có thể thay đổi) - xem doc của class đó để biết lý do.
  String? emailFromToken(String jwt) => _decodePayload(jwt)?['sub'] as String?;

  bool _isExpired(String jwt) {
    final payload = _decodePayload(jwt);
    if (payload == null) return true;
    final exp = payload['exp'] as int?;
    if (exp == null) return false;
    return DateTime.now().millisecondsSinceEpoch >= exp * 1000;
  }

  Map<String, dynamic>? _decodePayload(String jwt) {
    final parts = jwt.split('.');
    if (parts.length != 3) return null;
    try {
      return jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
