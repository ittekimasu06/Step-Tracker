import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_background_service/flutter_background_service.dart';

import 'activity_estimator.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'goal_notifications_service.dart';
import 'profile_service.dart';
import 'step_tracker.dart';

/// Cấu hình foreground service trên Android để giữ cho [StepTracker] chạy
/// liên tục - dù UI của app đang ở foreground, background, hay đã đóng hẳn -
/// để số phút hoạt động được tính từ các sự kiện cảm biến thực, liên tục cả
/// ngày, thay vì ước lượng sau khi xảy ra từ một delta dồn cục khi app resume
/// (xem cơ chế ước lượng khoảng trống dự phòng của [StepTracker], vẫn được
/// giữ lại làm phương án backup cho trường hợp service này bị một trình quản
/// lý pin OEM hung hãn kill dù đã có `isForegroundMode`+`health`).
///
/// Chỉ dành cho Android: iOS không có mô hình foreground service thường trực
/// tương đương, và việc sử dụng/kiểm thử thực tế của app này chỉ trên
/// Android. `iosConfiguration` vẫn bắt buộc phải có vì API của plugin yêu
/// cầu, nhưng không có chỗ nào gọi `startService()` trên iOS - xem các điều
/// kiện `Platform.isAndroid` ở mọi nơi gọi start (`AuthProvider`,
/// `ActivityDashboardScreen`).
///
/// Gọi một lần, sớm trong `main()`, trước frame đầu tiên - hàm này chỉ đăng
/// ký cấu hình, không xin quyền hay khởi động gì cả (`autoStart: true` chỉ có
/// tác dụng khi có nơi khác xin được quyền rồi gọi `startService()`).
Future<void> initializeStepTrackingService() async {
  // `flutter_background_service` chưa có bản triển khai cho web - gọi
  // `.configure()` ở đó sẽ ném lỗi (MissingPluginException) trước khi frame
  // đầu tiên kịp render, vì đoạn này chạy ngay đầu `main()`.
  if (kIsWeb) return;
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      // KHÔNG giống autoStartOnBoot bên dưới dù tên gần giống nhau -
      // `autoStart: true` khiến plugin tự gọi `start()` một cách đồng bộ
      // ngay bên trong configure() (đã xác nhận bằng cách đọc
      // FlutterBackgroundServicePlugin.java: `if (autoStart) { start(); }`),
      // tức là chạy ở *mọi lần mở app*, ngay từ lệnh gọi này trong main(),
      // trước khi bất kỳ quyền nào được xin và trước khi frame đầu tiên
      // render. Việc khởi động tracking/notification một cách tường minh
      // thuộc về AuthProvider/ActivityDashboardScreen, với điều kiện quyền đã
      // được cấp - không phải ở đây.
      autoStart: false,
      // Đây mới là cờ thực sự giúp service sống sót qua reboot (thông qua
      // BootReceiver/WatchdogReceiver riêng của plugin) - chỉ có tác dụng
      // sau khi service đã từng được khởi động tường minh ít nhất một lần
      // qua startService() ở nơi khác, việc này chỉ xảy ra sau khi quyền
      // được cấp.
      autoStartOnBoot: true,
      isForegroundMode: true,
      // Cố tình không đặt notificationChannelId tùy chỉnh: truyền vào đây
      // đòi hỏi app phải tự tạo trước đúng channel đó (đã xác nhận bằng
      // cách đọc onCreate của BackgroundService.java - nó chỉ tự tạo channel
      // khi notificationChannelId là null, nếu không sẽ dùng mặc định
      // "FOREGROUND_DEFAULT" của riêng nó). Codebase này không tạo channel
      // nào cả (cố tình không phụ thuộc flutter_local_notifications - xem
      // doc của class), nên nếu đặt id tùy chỉnh ở đây, startForeground() sẽ
      // post vào một channel chưa từng tồn tại - đây chính là nguyên nhân
      // khiến app crash ở mọi lần khởi chạy. Bỏ trống để plugin tự tạo và
      // dùng channel mặc định của chính nó.
      initialNotificationTitle: 'steptrack is tracking your activity',
      initialNotificationContent: 'Counting steps and active minutes',
      foregroundServiceNotificationId: 888,
      // Phải khớp với android:foregroundServiceType="health" trong
      // AndroidManifest.xml - Android 14+ từ chối khởi động foreground
      // service nếu (các) loại khai báo lúc runtime không khớp với manifest.
      foregroundServiceTypes: [AndroidForegroundType.health],
    ),
    iosConfiguration: IosConfiguration(),
  );
}

/// Chạy trong một Flutter engine/isolate riêng mà OS giữ sống thông qua
/// foreground service của Android - không phải engine của UI, và không bị
/// dispose chỉ vì UI bị đưa xuống background hay bị đóng.
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // Bắt buộc phải gọi để các plugin channel của
  // shared_preferences/flutter_secure_storage/permission_handler hoạt động
  // trong isolate này - đã xác nhận qua ví dụ chính thức của plugin, nơi họ
  // chỉ gọi đúng hàm này (không có WidgetsFlutterBinding.ensureInitialized())
  // trước khi đụng tới các plugin đó từ một onStart trên Android.
  DartPluginRegistrant.ensureInitialized();

  final tracker = StepTracker();
  final goalNotifier = GoalNotificationsService();
  await goalNotifier.init();

  // Lấy token độc lập ở đây thay vì qua tracker.authToken, để các goal đã có
  // sẵn trong tay *trước khi* subscribe bên dưới - broadcast seed được bắn ra
  // đồng bộ giữa chừng tracker.start() (xem comment ở các lệnh listen() bên
  // dưới) nếu không sẽ có thể race với một lần fetch profile trong cùng
  // isolate chỉ được kích hoạt sau thời điểm đó, khiến lần kiểm tra ngưỡng
  // goal đầu tiên chạy nhầm với các giá trị mặc định kDefault* thay vì goal
  // thật của người dùng đã đăng nhập. Làm theo đúng cách StepTracker tự giữ
  // token của nó (xem doc của class đó) thay vì đọc token từ tracker, chính
  // vì lý do thứ tự này - không phải vì hai giá trị đó có thể khác nhau.
  final token = await ApiClient.instance.getToken();
  final accountKey =
      (token != null ? AuthService.instance.emailFromToken(token) : null) ??
      'anonymous';
  final profile = await ProfileService.instance.fetchProfile(token: token);

  // Gộp mọi thứ dashboard cần (số bước, số phút hoạt động, và cả hai map
  // theo giờ) thành một event duy nhất mỗi khi một trong hai stream bắn ra,
  // thay vì hai event riêng - các biểu đồ theo giờ/dải tuần của dashboard
  // cũng cần các map theo giờ, và nếu tách thành event "steps" và "active
  // minutes" riêng (theo đúng hai stream của StepTracker) thì sẽ không có
  // event nào mang một snapshot đảm bảo nhất quán của cả hai. Không có race
  // condition: _onStepCount hoàn tất việc mutate mọi field của StepTracker
  // một cách đồng bộ trước khi bất kỳ lệnh gọi StreamController.add() nào bên
  // dưới chạy (cả hai controller đều không được khởi tạo với `sync: true`),
  // nên việc đọc đồng bộ hourlyStepsToday/hourlyActiveMinutesToday ở đây luôn
  // thấy một snapshot đã ổn định hoàn toàn, bất kể listener nào vừa bắn.
  var lastSteps = 0;
  var lastActiveMinutes = 0;

  void broadcastActivity() {
    service.invoke('activityUpdate', {
      'steps': lastSteps,
      'activeMinutes': lastActiveMinutes,
      // Chủ động chuyển key int thành string thay vì gửi Map<int,int> - để
      // phòng ngừa các ràng buộc về key của map codec chuẩn khi dữ liệu đi
      // qua ranh giới isolate.
      'hourlySteps': tracker.hourlyStepsToday.map((h, v) => MapEntry('$h', v)),
      'hourlyActiveMinutes':
          tracker.hourlyActiveMinutesToday.map((h, v) => MapEntry('$h', v)),
    });
  }

  // Gọi theo kiểu fire-and-forget ở mỗi lần cập nhật, giống broadcastActivity
  // - chi phí thấp (chỉ vài lần đọc/ghi SharedPreferences, xem
  // GoalNotificationsService), và mỗi goal chỉ thực sự bắn thông báo
  // "almost"/"completed" đúng một lần mỗi ngày dù hàm này chạy bao nhiêu lần.
  void checkGoals() {
    final calories = ActivityEstimator.sumHourlyActivityCalories(
      tracker.hourlyStepsToday,
      tracker.hourlyActiveMinutesToday,
      weightKg: profile?.weightKg,
      heightCm: profile?.heightCm,
    );
    goalNotifier.checkGoals(
      accountKey: accountKey,
      steps: lastSteps,
      stepGoal: profile?.stepGoal ?? kDefaultStepGoal,
      activeMinutes: lastActiveMinutes,
      activeGoal: profile?.activeMinutesGoal ?? kDefaultActiveMinutesGoal,
      calories: calories,
      calorieGoal: profile?.calorieGoal ?? kDefaultCalorieGoal,
    );
  }

  // Cố tình subscribe TRƯỚC KHI await start() - lần fetch seed từ backend
  // bên trong start() gọi StreamController.add() bên dưới
  // todaySteps/todayActiveMinutes một cách đồng bộ ngay giữa chừng quá trình
  // thực thi của nó (từ rất lâu trước khi Future trả về hoàn tất), và cả hai
  // đều không phải buffered stream. Nếu await start() xong rồi mới subscribe
  // (như một phiên bản cũ của file này từng làm) thì broadcast seed đó - tức
  // tổng số liệu thật của hôm nay từ backend - sẽ bị mất lặng lẽ với bất kỳ
  // subscriber nào đăng ký sau đó, vì một broadcast StreamController không
  // bao giờ phát lại event đã bỏ lỡ. Subscribe trước rồi mới gọi start() mà
  // không đợi phần việc nội bộ của nó đã bắt đầu, là theo đúng thứ tự mà code
  // của dashboard từ trước khi có background service luôn dùng, chính vì lý
  // do này.
  tracker.todaySteps.listen((steps) {
    lastSteps = steps;
    broadcastActivity();
    checkGoals();
  });
  tracker.todayActiveMinutes.listen((minutes) {
    lastActiveMinutes = minutes;
    broadcastActivity();
    checkGoals();
  });

  // Không bao giờ gọi .request() ở đây - isolate này không có Android
  // Activity nào để hiển thị hộp thoại xin quyền; chỉ kiểm tra lại quyền mà
  // UI isolate đã xin được từ trước. Xem doc của StepTracker.start.
  await tracker.start(requestPermission: false);

  service.invoke('trackerStatus', {
    'permissionDenied': tracker.permissionDenied,
    'sensorUnavailable': tracker.sensorUnavailable,
  });

  // Đồng bộ theo yêu cầu, được bắc cầu từ các điểm trigger pull-to-refresh /
  // app-paused của UI isolate (StepTracker.pushNow vốn đã tự chạy theo timer
  // 30 giây riêng của nó - cái này chỉ cho phép UI ép một lần đồng bộ ngay
  // lập tức và biết khi nào nó xong).
  service.on('sync').listen((_) async {
    await tracker.pushNow();
    service.invoke('syncComplete');
  });

  service.on('stop').listen((_) {
    tracker.dispose();
    service.stopSelf();
  });
}
