import 'dart:async' show unawaited;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

/// Kích hoạt hai tính năng trong Notification Settings (Settings >
/// NotificationSettingsWidget) dựa trên các cập nhật trực tiếp về số
/// bước/số phút hoạt động/calo: "Goal Reminders" (nhắc nhở chỉ bằng văn bản
/// khi một chỉ số vượt 90% mục tiêu trong ngày) và "Goal Completed" (rung
/// hai nhịp kèm thông báo khi một chỉ số đạt 100%, trước giai đoạn này vốn
/// là toggle "Haptic Feedback" không có tác dụng gì).
///
/// Sống trong isolate của background service (được khởi tạo một lần mỗi
/// `onStart()`, xem `background_step_service.dart`) vì đó là nơi duy nhất số
/// bước/số phút hoạt động/calo được tính liên tục cả ngày bất kể UI có đang
/// mở hay không - một lời nhắc chỉ bắn khi app tình cờ đang ở foreground sẽ
/// bỏ lỡ phần lớn các lần đi bộ thực tế.
class GoalNotificationsService {
  GoalNotificationsService();

  static const _remindersEnabledKey = 'goal_reminders_enabled';
  static const _completedEnabledKey = 'goal_completed_enabled';

  /// Một chỉ số được tính là "sắp đạt" khi vượt qua tỉ lệ này so với mục tiêu
  /// (và chưa đạt 100%) - ngưỡng "sắp xong rồi" thường thấy ở hầu hết các app
  /// thể thao/sức khỏe khi nhắc mục tiêu.
  static const _almostThreshold = 0.9;

  static const _reminderChannelId = 'goal_reminders';
  static const _completedChannelId = 'goal_completed';

  // Cố tình đặt cách xa id thông báo thường trực của background service
  // (888, xem background_step_service.dart) - Android gán phạm vi id thông
  // báo theo (package, tag, id) mà không có plugin nào dùng tag, nên nếu
  // trùng id sẽ âm thầm thay thế thông báo theo dõi luôn hiện thay vì hiển
  // thị một thông báo riêng.
  static const _idStepsAlmost = 9001;
  static const _idActiveAlmost = 9002;
  static const _idCaloriesAlmost = 9003;
  static const _idStepsCompleted = 9011;
  static const _idActiveCompleted = 9012;
  static const _idCaloriesCompleted = 9013;

  final _notifications = FlutterLocalNotificationsPlugin();

  /// "Goal Reminders" có đang bật hay không. Áp dụng theo thiết bị, không
  /// theo từng tài khoản - theo đúng tiền lệ đã có của app này với các cờ
  /// hành vi thông báo (xem lịch sử step_tracker.dart với key tạm dừng tường
  /// minh theo thiết bị trước đây), đồng thời giữ cho việc load/save toggle ở
  /// Settings đơn giản (không cần email đăng nhập chỉ để đọc một preference).
  /// Được đọc từ cả UI isolate (toggle ở Settings) lẫn background isolate
  /// (class này) - việc đọc/ghi SharedPreferences thuần túy an toàn giữa các
  /// isolate vì cả hai đều chỉ thao tác trên cùng một file SharedPreferences
  /// của Android.
  static Future<bool> remindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_remindersEnabledKey) ?? true;
  }

  static Future<void> setRemindersEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_remindersEnabledKey, value);
  }

  /// "Goal Completed" (rung + thông báo khi đạt mục tiêu trong ngày) có đang
  /// bật hay không.
  static Future<bool> completedEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completedEnabledKey) ?? true;
  }

  static Future<void> setCompletedEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completedEnabledKey, value);
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Gọi một lần cho mỗi vòng đời service, trước lần [checkGoals] đầu tiên.
  Future<void> init() async {
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    // Cả hai channel đều cố tình được tạo với enableVibration: false -
    // tiếng rung của "Goal Completed" được bắn tường minh bên dưới qua
    // package `vibration` thay thế, vì cách đó cho ra đúng pattern hai nhịp
    // mà kiểu rung mặc định đơn lẻ của channel không thể hiện được, và cấu
    // hình rung của channel bị Android khóa cứng ngay từ lần đầu channel id
    // được dùng (không bao giờ đổi được nữa trừ khi người dùng tự sửa trong
    // cài đặt hệ thống) - nên phải đúng ngay từ đầu.
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _reminderChannelId,
        'Goal Reminders',
        description: "Nudges when you're close to a daily goal",
        importance: Importance.high,
        enableVibration: false,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _completedChannelId,
        'Goal Completed',
        description: 'Alerts when you reach a daily goal',
        importance: Importance.high,
        enableVibration: false,
      ),
    );
  }

  /// So sánh số bước/số phút hoạt động/calo hôm nay với mục tiêu và kích
  /// hoạt tính năng nào trong hai tính năng vừa mới vượt ngưỡng. An toàn (và
  /// được thiết kế) để gọi ở mọi lần cập nhật cảm biến - mỗi chỉ số chỉ bao
  /// giờ bắn thông báo "almost" hoặc "completed" đúng một lần mỗi tài khoản
  /// mỗi ngày, theo dõi bằng một cặp cờ theo từng tài khoản, từng ngày, được
  /// xóa ngay khi ngày lưu của [accountKey] không còn khớp với hôm nay
  /// (theo đúng kiểu reset theo ranh giới ngày của `StepTracker`).
  ///
  /// [accountKey] nên là email của người dùng đã đăng nhập (hoặc một giá trị
  /// dự phòng ổn định) - để phân vùng theo từng tài khoản, giống phần còn lại
  /// của trạng thái theo tài khoản trong app này, để việc "đã thông báo hôm
  /// nay" của tài khoản này không chặn mất thông báo của một tài khoản khác
  /// trên cùng thiết bị dùng chung.
  Future<void> checkGoals({
    required String accountKey,
    required int steps,
    required int stepGoal,
    required int activeMinutes,
    required int activeGoal,
    required int calories,
    required int calorieGoal,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _formatDate(DateTime.now());
    final dateKey = 'goal_notify_date_$accountKey';
    if (prefs.getString(dateKey) != today) {
      for (final metric in const ['steps', 'active', 'calories']) {
        await prefs.remove('goal_almost_${metric}_$accountKey');
        await prefs.remove('goal_completed_${metric}_$accountKey');
      }
      await prefs.setString(dateKey, today);
    }

    final remindersOn = prefs.getBool(_remindersEnabledKey) ?? true;
    final completedOn = prefs.getBool(_completedEnabledKey) ?? true;

    await _checkMetric(
      prefs: prefs,
      accountKey: accountKey,
      metricKey: 'steps',
      label: 'Steps',
      value: steps,
      goal: stepGoal,
      remindersOn: remindersOn,
      completedOn: completedOn,
      almostId: _idStepsAlmost,
      completedId: _idStepsCompleted,
    );
    await _checkMetric(
      prefs: prefs,
      accountKey: accountKey,
      metricKey: 'active',
      label: 'Active time',
      value: activeMinutes,
      goal: activeGoal,
      remindersOn: remindersOn,
      completedOn: completedOn,
      almostId: _idActiveAlmost,
      completedId: _idActiveCompleted,
    );
    await _checkMetric(
      prefs: prefs,
      accountKey: accountKey,
      metricKey: 'calories',
      label: 'Calories',
      value: calories,
      goal: calorieGoal,
      remindersOn: remindersOn,
      completedOn: completedOn,
      almostId: _idCaloriesAlmost,
      completedId: _idCaloriesCompleted,
    );
  }

  Future<void> _checkMetric({
    required SharedPreferences prefs,
    required String accountKey,
    required String metricKey,
    required String label,
    required int value,
    required int goal,
    required bool remindersOn,
    required bool completedOn,
    required int almostId,
    required int completedId,
  }) async {
    if (goal <= 0) return;
    final ratio = value / goal;
    final almostKey = 'goal_almost_${metricKey}_$accountKey';
    final completedKey = 'goal_completed_${metricKey}_$accountKey';

    if (ratio >= 1.0) {
      if (prefs.getBool(completedKey) ?? false) return;
      await prefs.setBool(completedKey, true);
      // Đồng thời đánh dấu "almost" đã xử lý, để một delta dồn cục nhảy
      // thẳng qua mốc 100% (ví dụ delta dồn khi resume từ background - xem
      // StepTracker) không bao giờ bắn một lời nhắc "sắp đạt" đã trở nên thừa
      // sau khi mọi chuyện đã xảy ra.
      await prefs.setBool(almostKey, true);
      if (completedOn) await _showCompleted(completedId, label);
      return;
    }

    if (ratio >= _almostThreshold) {
      if (prefs.getBool(almostKey) ?? false) return;
      await prefs.setBool(almostKey, true);
      if (remindersOn) await _showAlmost(almostId, label);
    }
  }

  Future<void> _showAlmost(int id, String label) async {
    await _notifications.show(
      id: id,
      title: 'Almost there!',
      body: 'You almost reach your daily goal on $label, keep it up!',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          'Goal Reminders',
          channelDescription: "Nudges when you're close to a daily goal",
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: false,
        ),
      ),
    );
  }

  Future<void> _showCompleted(int id, String label) async {
    await _notifications.show(
      id: id,
      title: 'Goal reached!',
      body: "You've reached your daily goal on $label! Great job!",
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _completedChannelId,
          'Goal Completed',
          channelDescription: 'Alerts when you reach a daily goal',
          importance: Importance.high,
          priority: Priority.high,
          enableVibration: false,
        ),
      ),
    );
    // Dùng pattern tường minh thay vì HapticFeedback.vibrate() (chỉ tạo ra
    // một nhịp rung "virtual key" ngắn của hệ thống - không điều khiển được
    // độ dài/pattern và dễ bị cảm nhận như một tiếng rung chứ không phải
    // hai) hoặc gọi nó hai lần liên tiếp (cùng vấn đề, thêm việc không đảm
    // bảo có khoảng cách giữa hai lần gọi). API Vibrator mà package này bọc
    // lại cũng hoạt động độc lập với cài đặt "touch haptics" của thiết bị,
    // khác với HapticFeedback.
    if (await Vibration.hasVibrator()) {
      unawaited(Vibration.vibrate(pattern: const [0, 300, 200, 300]));
    }
  }
}
