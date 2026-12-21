import 'api_client.dart';

class HourlyStepEntry {
  final int hour;
  final int stepCount;
  final int activeMinutes;

  const HourlyStepEntry({
    required this.hour,
    required this.stepCount,
    required this.activeMinutes,
  });
}

class HourlyStepService {
  static HourlyStepService? _instance;
  static HourlyStepService get instance => _instance ??= HourlyStepService._();
  HourlyStepService._();

  final _api = ApiClient.instance;

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Lấy các entry theo giờ đã ghi nhận cho [date]. Trả về null nếu thất bại
  /// (ví dụ: offline); một ngày chưa có dữ liệu chi tiết theo giờ (kể cả khi
  /// nằm ngoài cửa sổ lưu trữ của backend) trả về một list rỗng, không phải
  /// null.
  ///
  /// [token], nếu được truyền vào, sẽ ghim request này vào đúng tài khoản đó
  /// thay vì tài khoản đang đăng nhập hiện tại - xem [StepTracker].
  Future<List<HourlyStepEntry>?> fetchHourlyEntries(
    DateTime date, {
    String? token,
  }) async {
    try {
      final data = await _api.get('/steps/${_formatDate(date)}/hours', token: token);
      final hours = data['hours'] as List<dynamic>? ?? const [];
      return hours
          .map(
            (e) => HourlyStepEntry(
              hour: e['hourOfDay'] as int,
              stepCount: e['stepCount'] as int? ?? 0,
              activeMinutes: e['activeMinutes'] as int? ?? 0,
            ),
          )
          .toList();
    } on ApiException {
      return null;
    }
  }

  /// Upsert mọi giờ trong [entries] cho [date] trong một request duy nhất.
  /// Trả về việc có thành công hay không; không làm gì cả (trả về true) nếu
  /// [entries] rỗng.
  ///
  /// [token], nếu được truyền vào, sẽ ghim request này vào đúng tài khoản đó
  /// thay vì tài khoản đang đăng nhập hiện tại - xem [StepTracker].
  Future<bool> syncHours(
    DateTime date,
    List<HourlyStepEntry> entries, {
    String? token,
  }) async {
    if (entries.isEmpty) return true;
    try {
      await _api.put(
        '/steps/${_formatDate(date)}/hours',
        data: {
          'hours': entries
              .map(
                (e) => {
                  'hourOfDay': e.hour,
                  'stepCount': e.stepCount,
                  'activeMinutes': e.activeMinutes,
                },
              )
              .toList(),
        },
        token: token,
      );
      return true;
    } on ApiException {
      return false;
    }
  }
}
