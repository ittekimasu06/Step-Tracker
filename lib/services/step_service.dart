import 'api_client.dart';

class DailyStepEntry {
  final int stepCount;
  final int activeMinutes;

  const DailyStepEntry({required this.stepCount, required this.activeMinutes});
}

class StepService {
  static StepService? _instance;
  static StepService get instance => _instance ??= StepService._();
  StepService._();

  final _api = ApiClient.instance;

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Lấy entry số bước/số phút hoạt động cho [date]. Trả về null nếu thất
  /// bại (ví dụ: offline); một ngày chưa có entry nào vẫn trả về các giá trị
  /// 0, không phải null.
  ///
  /// [token], nếu được truyền vào, sẽ ghim request này vào đúng tài khoản đó
  /// thay vì tài khoản đang đăng nhập hiện tại - xem [StepTracker].
  Future<DailyStepEntry?> fetchDailyEntry(DateTime date, {String? token}) async {
    try {
      final data = await _api.get('/steps/${_formatDate(date)}', token: token);
      return DailyStepEntry(
        stepCount: data['stepCount'] as int? ?? 0,
        activeMinutes: data['activeMinutes'] as int? ?? 0,
      );
    } on ApiException {
      return null;
    }
  }

  /// Upsert số bước và số phút hoạt động cho [date] cùng lúc, như một hàng
  /// duy nhất. Trả về việc có thành công hay không.
  ///
  /// [token], nếu được truyền vào, sẽ ghim request này vào đúng tài khoản đó
  /// thay vì tài khoản đang đăng nhập hiện tại - xem [StepTracker].
  Future<bool> syncDailyEntry(
    DateTime date, {
    required int stepCount,
    required int activeMinutes,
    String? token,
  }) async {
    try {
      await _api.put(
        '/steps/${_formatDate(date)}',
        data: {'stepCount': stepCount, 'activeMinutes': activeMinutes},
        token: token,
      );
      return true;
    } on ApiException {
      return false;
    }
  }
}
