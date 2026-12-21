import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService.instance;

  bool _isAuthenticated = false;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;
  // Xác định user vừa đăng nhập có nên bỏ qua profile-setup hay không. Được
  // fetch và xử lý xong *trước* khi [_isAuthenticated] chuyển thành true và
  // [notifyListeners] được gọi, không phải sau - `redirect` của router (qua
  // `refreshListenable`) phản ứng với notification đó ngay lập tức và nếu
  // không sẽ chạy đua tới dashboard trước, unmount màn hình login/register
  // trước khi một lệnh điều hướng post-await riêng biệt kịp chạy.
  bool _profileCompleted = true;

  // Email của user đang đăng nhập, được giữ ở đây (thay vì để từng widget cần hiển thị
  // tự fetch lại) vì AccountSettingsWidget sống bên trong IndexedStack của
  // StatefulShellRoute - nó không bao giờ bị dispose/recreate khi điều hướng quay lại
  // Settings (qua push/pop HOẶC go()), nên nếu chỉ tự fetch trong initState sẽ bị cũ
  // sau confirmEmailChange. Watch field này thay vào đó giúp nó cập nhật ngay khi thay
  // đổi được commit, bất kể user quay lại Settings bằng cách nào.
  String? _currentEmail;

  // Được set sau một lệnh register hoặc một lệnh login bị từ chối cụ thể vì
  // email chưa xác thực (HTTP 403 - xem nhánh gọi AuthService.signInWithEmail
  // bên dưới) - UI kiểm tra giá trị này để quyết định có điều hướng tới
  // VerifyEmailScreen hay chỉ hiển thị lỗi inline. Được clear khi verifyEmail
  // thành công.
  String? _pendingVerificationEmail;

  // Được set bởi [requestEmailChange] khi thành công, chỉ để bước confirm của
  // ChangeEmailScreen hiển thị "Code sent to {email}" - không liên quan tới
  // [_pendingVerificationEmail] ở trên, vốn tồn tại để sống sót qua redirect
  // pre-auth của router (xem check isAuthRoute trong app_routes.dart); luồng
  // này chỉ chạy khi đã authenticated nên không cần điều đó.
  String? _pendingNewEmail;

  // Được set bởi [requestPasswordReset] khi thành công, để bước confirm của
  // ForgotPasswordScreen hiển thị "Code sent to {email}" - vai trò giống
  // [_pendingNewEmail] nhưng dành cho luồng forgot-password lúc chưa đăng
  // nhập, nên cần sống sót qua check isAuthRoute của app_routes.dart giống
  // như [_pendingVerificationEmail].
  String? _pendingPasswordResetEmail;

  bool get isAuthenticated => _isAuthenticated;
  String? get currentEmail => _currentEmail;
  bool get profileCompleted => _profileCompleted;
  String? get pendingVerificationEmail => _pendingVerificationEmail;
  String? get pendingNewEmail => _pendingNewEmail;
  String? get pendingPasswordResetEmail => _pendingPasswordResetEmail;

  /// True khi việc kiểm tra session đã lưu lúc khởi động đã hoàn tất. Router
  /// dùng giá trị này để giữ ở trạng thái splash thay vì chớp màn hình login
  /// trước khi check đó xong.
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    ApiClient.instance.onUnauthorized = _handleUnauthorized;
  }

  /// Xử lý trường hợp user *quay lại* cho background step tracking: khởi
  /// động service nếu permission đã được cấp từ phiên trước, để tracking
  /// tiếp tục khi mở app dù user có vào tab nào khác ngoài dashboard trong
  /// phiên này (nơi permission được *yêu cầu* lần đầu - xem
  /// ActivityDashboardScreen - vì hỏi permission ở đây, trước khi có UI nào
  /// hiển thị, vừa thiếu ổn định do chưa chắc có Android Activity, vừa là một
  /// bước lùi UX so với hành vi hỏi-khi-vào-dashboard hiện tại). Chỉ check
  /// status, không bao giờ gọi `.request()` - cùng lý do trên.
  Future<void> _resumeBackgroundTrackingIfPermitted() async {
    if (kIsWeb || !Platform.isAndroid) return;
    final granted = await Permission.activityRecognition.status;
    if (!granted.isGranted) return;
    if (!(await FlutterBackgroundService().isRunning())) {
      await FlutterBackgroundService().startService();
    }
  }

  /// Khôi phục trạng thái auth từ token được lưu an toàn. Gọi một lần lúc
  /// app khởi động, trước frame đầu tiên phụ thuộc vào [isAuthenticated].
  Future<void> initialize() async {
    final hasSession = await _authService.hasValidStoredSession();
    if (hasSession) {
      _profileCompleted = await ProfileService.instance.shouldSkipProfileSetup();
      _currentEmail = await _authService.currentUserEmail();
      await _resumeBackgroundTrackingIfPermitted();
    }
    _isAuthenticated = hasSession;
    _isInitialized = true;
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (!_isAuthenticated) return;
    _isAuthenticated = false;
    _currentEmail = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// *Không* đăng nhập user khi thành công - xem doc của
  /// AuthService.registerWithEmail. Trả về true nghĩa là "mã đã được gửi,
  /// chuyển tới VerifyEmailScreen" (check [pendingVerificationEmail]), không
  /// phải "bạn đã đăng nhập".
  Future<bool> signUpWithEmail({
    required String email,
    required String username,
    required String password,
  }) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.registerWithEmail(
        email: email,
        username: username,
        password: password,
      );
      _pendingVerificationEmail = email;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.signInWithEmail(email: email, password: password);
      _profileCompleted = await ProfileService.instance.shouldSkipProfileSetup();
      _currentEmail = email;
      await _resumeBackgroundTrackingIfPermitted();
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      // /auth/login chỉ trả về 403 vì đúng một lý do - xem nhánh
      // EmailNotVerifiedException trong AuthController.login - nên chỉ cần
      // dựa vào status code là đủ để điều hướng tới VerifyEmailScreen thay
      // vì chỉ hiển thị e.message như một lỗi cụt.
      if (e.statusCode == 403) {
        _pendingVerificationEmail = email;
      }
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Hoàn tất lượt đăng nhập mà [signUpWithEmail]/một [signInWithEmail] bị
  /// 403 đã để lại ở trạng thái pending.
  Future<bool> verifyEmail(String code) async {
    final email = _pendingVerificationEmail;
    if (email == null) {
      _setError('Nothing to verify.');
      return false;
    }
    _setLoading(true);
    _setError(null);
    try {
      await _authService.verifyEmail(email: email, code: code);
      _pendingVerificationEmail = null;
      _profileCompleted = await ProfileService.instance.shouldSkipProfileSetup();
      _currentEmail = email;
      await _resumeBackgroundTrackingIfPermitted();
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resendVerificationCode() async {
    final email = _pendingVerificationEmail;
    if (email == null) return false;
    _setLoading(true);
    _setError(null);
    try {
      await _authService.resendVerificationCode(email);
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Luôn trả về true (trừ khi có lỗi network/server) - xem doc của
  /// AuthService.requestPasswordReset để biết vì sao "account not found"
  /// không bao giờ được hiển thị ra ở đây.
  Future<bool> requestPasswordReset(String email) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.requestPasswordReset(email);
      _pendingPasswordResetEmail = email;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Hoàn tất bước reset mà [requestPasswordReset] đã bắt đầu, và đăng nhập
  /// user bằng mật khẩu mới - cùng thứ tự xử lý-xong-rồi-mới-notify như
  /// [verifyEmail], vì cùng một lý do.
  Future<bool> resetPassword(String code, String newPassword) async {
    final email = _pendingPasswordResetEmail;
    if (email == null) {
      _setError('Nothing to reset.');
      return false;
    }
    _setLoading(true);
    _setError(null);
    try {
      await _authService.resetPassword(email: email, code: code, newPassword: newPassword);
      _pendingPasswordResetEmail = null;
      _profileCompleted = await ProfileService.instance.shouldSkipProfileSetup();
      _currentEmail = email;
      await _resumeBackgroundTrackingIfPermitted();
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> requestEmailChange({
    required String currentPassword,
    required String newEmail,
  }) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.requestEmailChange(
        currentPassword: currentPassword,
        newEmail: newEmail,
      );
      _pendingNewEmail = newEmail;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> confirmEmailChange(String code) async {
    _setLoading(true);
    _setError(null);
    try {
      final token = await _authService.confirmEmailChange(code);
      _currentEmail = _authService.emailFromToken(token);
      _pendingNewEmail = null;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> resendEmailChangeCode() async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.resendEmailChangeCode();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.signInWithGoogle();
      _profileCompleted = await ProfileService.instance.shouldSkipProfileSetup();
      _currentEmail = await _authService.currentUserEmail();
      await _resumeBackgroundTrackingIfPermitted();
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('Google sign-in failed. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.signOut();
      _stopBackgroundTracking();
      _isAuthenticated = false;
      _currentEmail = null;
      notifyListeners();
    } catch (e) {
      _setError('Sign out failed. Please try again.');
    } finally {
      _setLoading(false);
    }
  }

  void _stopBackgroundTracking() {
    if (kIsWeb || !Platform.isAndroid) return;
    FlutterBackgroundService().invoke('stop');
  }

  /// Xóa vĩnh viễn tài khoản, sau đó đăng xuất cục bộ.
  Future<bool> deleteAccount() async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.deleteAccount();
      _stopBackgroundTracking();
      _isAuthenticated = false;
      _currentEmail = null;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _setError(e.message);
      return false;
    } catch (e) {
      _setError('Failed to delete account. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
