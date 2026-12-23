import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_estimator.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'hourly_step_service.dart';
import 'step_service.dart';

const _syncInterval = Duration(seconds: 30);
const _earnedKeyPrefix = 'step_earned_';
const _earnedDateKeyPrefix = 'step_earned_date_';
const _globalCheckpointKey = 'step_global_checkpoint';
const _globalCheckpointTimeKey = 'step_global_checkpoint_time';
const _activeMinutesKeyPrefix = 'active_minutes_earned_';
const _activeMinutesDateKeyPrefix = 'active_minutes_earned_date_';
const _windowSamplesKey = 'active_minute_window_samples';
const _lastActiveEventTimeKey = 'active_minute_last_event_time';
const _activeMillisKey = 'active_minute_millis_accumulator';
const _hourlyDataKeyPrefix = 'hourly_data_';

/// Vượt quá giá trị này, một lump step delta (app bị backgrounded/đóng trong
/// một khoảng thời gian) sẽ không còn được chia tỉ lệ theo từng giờ nữa - xem
/// `_attributeDeltaToHours`.
const _maxHourSplitGap = Duration(hours: 2);

/// Theo dõi số bước chân và số phút hoạt động (active minutes) của ngày hôm
/// nay, dựa trên cảm biến đếm bước (step-counter sensor) của thiết bị.
///
/// Cảm biến `TYPE_STEP_COUNTER` của Android chỉ là một bộ đếm cộng dồn
/// (cumulative) duy nhất cho toàn bộ thiết bị, tính từ lần reboot gần nhất -
/// nó không hề biết tài khoản nào đang đăng nhập. Điều đó có nghĩa là một
/// thiết kế ngây thơ kiểu "trừ đi một baseline cố định theo từng tài khoản"
/// sẽ hỏng ngay khi hai tài khoản cùng dùng chung một thiết bị trong cùng một
/// ngày: tài khoản nào resume kế tiếp sẽ bị cộng gộp toàn bộ số bước của tài
/// khoản *kia* vào tổng của mình, vì cảm biến vẫn tiếp tục tăng bất kể ai
/// đang "active".
///
/// Thay vào đó, tracker này tách trạng thái thành hai phần:
/// - Một "checkpoint" **dùng chung cho cả thiết bị** (`step_global_checkpoint`,
///   không gắn với tài khoản nào) - là giá trị cảm biến tại thời điểm gần
///   nhất mà *bất kỳ* tracker nào, của *bất kỳ* tài khoản nào, xử lý một
///   event.
/// - Một tổng "earned" **theo từng tài khoản** (`step_earned_<email>`) - số
///   bước mà tài khoản này thực sự đã tích lũy được trong ngày hôm nay, chỉ
///   tăng theo delta tính từ checkpoint *trong lúc tracker của chính tài
///   khoản này là bên đang đẩy checkpoint đó lên*.
///
/// Cụ thể: trong lúc tài khoản B đang active, tracker của B là bên di chuyển
/// checkpoint dùng chung về phía trước, nên B được cộng đúng số bước đó còn
/// tổng đã lưu của A không hề bị đụng tới. Khi A quay lại dùng, checkpoint đã
/// ở vị trí mà B để lại, nên delta đầu tiên của A là 0 - A vẫn giữ nguyên
/// tổng của riêng mình cho đến khi thực sự có bước chân mới sau khi A resume.
/// Một ngày bình thường chỉ có một tài khoản (đóng app rồi mở lại, không ai
/// khác dùng điện thoại ở giữa) vẫn hoạt động y hệt như trước, vì không có gì
/// khác đẩy checkpoint trong lúc chỉ có tài khoản này đang dùng nó.
///
/// Active minutes dùng chung đúng cơ chế tách device-wide/per-account y hệt
/// trên, vì cùng một lý do, và được tính theo kiểu **cửa sổ trượt (rolling
/// window)**, không phải các phút cố định canh theo đồng hồ: delta bước của
/// mỗi event được thêm vào một danh sách dùng chung cho cả thiết bị gồm các
/// mẫu (timestamp, số bước) gần đây, được cắt tỉa (pruned) chỉ còn giữ lại
/// trong [kActiveWindowSeconds] gần nhất; nếu tổng các mẫu còn lại trong cửa
/// sổ đó đạt ít nhất [kActiveMinuteStepThreshold], thời gian trôi qua kể từ
/// event trước đó được cộng vào một bộ tích lũy tính bằng mili-giây - trừ
/// đúng event đầu tiên khiến cửa sổ đạt ngưỡng (rising edge), lúc đó cộng bù
/// hồi tố từ mẫu cũ nhất còn sống trong cửa sổ thay vì chỉ từ event trước đó,
/// để không mất thời gian "ngấm" trước khi đạt ngưỡng (xem nhánh rising edge
/// trong [_onActiveMinuteTick]) - và mỗi lần bộ tích lũy đó vượt qua 60.000ms
/// thì một phút active trọn vẹn được ghi nhận (phần dư được giữ lại cho lần
/// sau - nhờ vậy các đợt hoạt động ngắt quãng bởi lúc nghỉ vẫn tự nhiên cộng
/// dồn lại với nhau, thay vì bắt buộc phải liên tục).
///
/// Thiết kế này thay thế cho một thiết kế "bucket theo phút cố định canh
/// theo đồng hồ" trước đây, sau khi test trực tiếp trên thiết bị thật (đi bộ
/// bình thường, theo dõi trực tiếp qua logcat) phát hiện hai vấn đề thực sự:
/// (1) ngưỡng của một bucket phải được đạt trong *toàn bộ* cửa sổ 60 giây,
/// nên chỉ cần một khoảng dừng ngắn trong một phút đồng hồ cũng có thể làm
/// hoạt động vốn đang tốt tụt về 0, và (2) một đợt đi bộ tình cờ vắt ngang
/// ranh giới giữa hai phút đồng hồ (điều mà người đi bộ không kiểm soát
/// được) bị chia thành hai bucket một phần, và một hoặc cả hai bucket đó có
/// thể không đạt ngưỡng dù đợt hoạt động gộp lại rõ ràng là có thật. Cửa sổ
/// trượt tránh được cả hai vấn đề: nó không quan tâm một đợt hoạt động rơi
/// vào đâu so với đồng hồ, và nó ghi nhận đúng thời gian di chuyển thực tế đã
/// trôi qua thay vì một tổng theo từng phút cố định.
///
/// Chỉ tracker nào có step delta thực sự được chấp nhận (tức `delta > 0` -
/// xem [_onStepCount]) mới được đụng vào trạng thái window/accumulator dùng
/// chung, vì cùng lý do như checkpoint bước ở trên: `delta` bằng 0 nghĩa là
/// hoặc đây là lần đọc đầu tiên/sau reboot, hoặc là một tracker cũ đang chạy
/// đua (racing) từ một tài khoản vừa bị chuyển khỏi mà event của nó đã bị
/// tracker khác giành mất - trong cả hai trường hợp không có gì mới để tính
/// vào thời gian hoạt động, và nếu vẫn đụng vào trạng thái dùng chung thì sẽ
/// có nguy cơ tính trùng cùng một khoảng thời gian thực cho hai tài khoản
/// khác nhau.
///
/// Dữ liệu chi tiết theo giờ (số bước và số phút active được chia theo từng
/// giờ trong ngày, đồng bộ lên bảng `hourly_steps` của backend để phục vụ các
/// biểu đồ theo giờ trên dashboard) dùng lại đúng map theo-từng-tài-khoản như
/// mọi thứ khác - không cần thêm trạng thái device-wide mới để quyết định
/// một bước thuộc về *tài khoản nào*, vì ngay khi `_onStepCount` tính ra một
/// `delta` dương thì checkpoint ở trên đã gán quyền sở hữu độc quyền cho nó
/// rồi. Quyết định delta đó thuộc về *(những) giờ nào* lại là một bài toán
/// khác: nếu app bị backgrounded hoặc đóng một thời gian, event kế tiếp của
/// cảm biến có thể trả về một lump delta duy nhất bao trùm cả khoảng gap đó.
/// Lump đó được chia tỉ lệ trên các giờ mà nó trải qua, theo trọng số là thời
/// gian trôi qua ở mỗi giờ (xem `_attributeDeltaToHours`), thay vì dồn hết
/// vào giờ mà nó tình cờ đến - để làm được việc đó, một biến
/// `_globalCheckpointTime` dùng chung cho cả thiết bị ghi lại thời điểm
/// checkpoint ở giá trị trước đó lần gần nhất (đi kèm với chính
/// `_globalCheckpoint`, theo cùng kiểu persist/đọc-lại-mới), vì nó mô tả nhịp
/// độ của cảm biến vật lý, không phải của riêng một tài khoản nào. Active
/// minutes được ghi nhận từ một event được stream trực tiếp, liên tục thì
/// không bao giờ cần đến cơ chế này (cửa sổ trượt chỉ rộng
/// [kActiveWindowSeconds], nên một lượt ghi nhận theo kiểu live không bao giờ
/// vắt qua quá một ranh giới giờ trên thực tế) - nhưng một lượt ghi nhận đến
/// từ một lump khi resume sau khi bị backgrounded (xem nhánh xử lý gap của
/// `_onActiveMinuteTick`) thì thực sự có thể trải dài qua một khoảng gap thực
/// khá lâu. Khác với bước chân, lượt ghi nhận đó *không* được chia tỉ lệ
/// theo các giờ mà nó trải qua - nó được gán toàn bộ vào giờ của event đã
/// ghi nhận nó, đây là một đơn giản hóa được chấp nhận (mô hình bộ tích lũy
/// mili-giây quyết định *bao nhiêu* phút được ghi nhận không giữ đủ thông
/// tin về nhịp thời gian bên trong gap để chia chúng một cách có ý nghĩa,
/// theo kiểu mà step delta ở trên có thể được chia theo tỉ lệ thời gian trôi
/// qua đơn giản).
///
/// Việc đồng bộ lên backend chỉ xảy ra khi app ở foreground (một timer 30
/// giây cộng với vài điểm trigger tường minh) - chưa có background sync ở
/// v1.
///
/// Một `StepTracker` gắn liền với tài khoản nào đang đăng nhập tại thời điểm
/// [start] được gọi: nó chỉ lấy token của session đó đúng một lần và dùng
/// chính xác token ấy cho mọi request nó từng gửi, trong suốt vòng đời của
/// nó. Điều này quan trọng vì widget sở hữu tracker (dashboard, nằm trong
/// một `StatefulShellRoute`) *không* bị dispose chỉ vì chuyển tab - chỉ bị
/// dispose khi điều hướng hẳn ra khỏi shell (ví dụ về màn hình đăng nhập), và
/// Flutter trì hoãn việc dispose đó đến khi hiệu ứng chuyển cảnh (exit
/// transition) kết thúc. Trong khoảng thời gian đó, một tracker của tài
/// khoản trước vẫn có thể còn sống - với sync timer của nó vẫn đang chạy -
/// trong khi một tài khoản mới đã đăng nhập. Nếu các request đọc bất kỳ
/// token nào đang được lưu *tại thời điểm gửi* (như `ApiClient` làm theo mặc
/// định), thì một lượt sync còn treo của tracker cũ có thể vô tình gắn token
/// của tài khoản *mới* vào số bước của tài khoản *cũ*. Việc ghim (pin) vào
/// một token đã chụp sẵn chặn đứng hoàn toàn khả năng đó: các lượt sync của
/// một tracker luôn được ghi nhận cho đúng tài khoản thực sự đã tạo ra dữ
/// liệu, bất kể nó còn tồn tại bao lâu hay session đang đăng nhập hiện tại là
/// gì.
class StepTracker {
  final _controller = StreamController<int>.broadcast();
  final _activeMinutesController = StreamController<int>.broadcast();
  StreamSubscription<StepCount>? _subscription;
  Timer? _syncTimer;
  SharedPreferences? _prefs;

  int _earnedSoFar = 0;
  String? _earnedDate;
  int? _globalCheckpoint;
  DateTime? _globalCheckpointTime;
  int? _lastSyncedSteps;
  String _earnedKey = _earnedKeyPrefix;
  String _earnedDateKey = _earnedDateKeyPrefix;
  String? _authToken;
  String? _refreshToken;

  int _activeMinutesSoFar = 0;
  int? _lastSyncedActiveMinutes;
  String _activeMinutesKey = _activeMinutesKeyPrefix;
  String _activeMinutesDateKey = _activeMinutesDateKeyPrefix;
  DateTime? _lastActiveEventTime;
  int _activeMillisAccumulator = 0;

  Map<int, int> _hourlySteps = {};
  Map<int, int> _hourlyActiveMinutes = {};
  Map<int, int> _lastSyncedHourlySteps = {};
  Map<int, int> _lastSyncedHourlyActiveMinutes = {};
  String _hourlyDataKey = _hourlyDataKeyPrefix;

  bool permissionDenied = false;
  bool sensorUnavailable = false;

  Stream<int> get todaySteps => _controller.stream;
  Stream<int> get todayActiveMinutes => _activeMinutesController.stream;

  /// Token mà tracker này đã chụp lại trong [start] - được expose ra để các
  /// đoạn code khác dùng chung isolate với nó (ví dụ phần goal-check trong
  /// `background_step_service.dart`, vốn cần lấy goals/profile của user đang
  /// đăng nhập) có thể tái sử dụng đúng session đã được ghim này thay vì tự
  /// đọc bất kỳ token nào đang được lưu trữ một cách "ambient", vì cùng lý do
  /// đã nêu trong doc của class ở [start] khi giải thích tại sao phải chụp
  /// lại token ngay từ đầu. Giá trị là null cho đến khi [start] chạy xong.
  String? get authToken => _authToken;

  /// Số bước/số phút active của ngày hôm nay, chia theo giờ trong ngày (0-23;
  /// giờ nào chưa có hoạt động thì đơn giản là không xuất hiện trong map).
  /// Đây không phải là stream - cả hai map chỉ được đọc vào đúng những thời
  /// điểm [todaySteps]/[todayActiveMinutes] đã trigger một rebuild, vì chúng
  /// được cập nhật đồng bộ trong cùng một call chain.
  Map<int, int> get hourlyStepsToday => Map.unmodifiable(_hourlySteps);
  Map<int, int> get hourlyActiveMinutesToday => Map.unmodifiable(_hourlyActiveMinutes);

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static DateTime? _parseTimestamp(String? iso) =>
      iso == null ? null : DateTime.tryParse(iso);

  /// [requestPermission] phải là `false` khi được gọi từ isolate của
  /// background service (xem `background_step_service.dart`) - `.request()`
  /// cần một `Activity` Android đang sống để host permission dialog, điều
  /// không tồn tại ở đó và sẽ ném ra `PlatformException`. Isolate của UI
  /// (dashboard/auth) là nơi duy nhất được phép hiện prompt; isolate nền chỉ
  /// kiểm tra xem quyền đã được cấp hay chưa.
  Future<void> start({bool requestPermission = true}) async {
    if (kIsWeb) {
      sensorUnavailable = true;
      return;
    }

    if (Platform.isAndroid) {
      final status = requestPermission
          ? await Permission.activityRecognition.request()
          : await Permission.activityRecognition.status;
      if (!status.isGranted) {
        permissionDenied = true;
        return;
      }
    }

    // Chụp lại token của session này đúng một lần và dùng nó cho mọi request
    // mà tracker này sẽ gửi - xem class doc để biết lý do. Mọi thứ bên dưới
    // đều bắt nguồn từ chính token đã chụp này, không phải token "ambient"
    // đang đăng nhập, nên một tracker cũ không bao giờ có thể vô tình sync
    // nhầm sang một tài khoản khác.
    _authToken = await ApiClient.instance.getToken();
    // Ghim cùng lúc với _authToken, cùng lý do - xem _refreshTokenIfNeeded để biết tại sao
    // tracker cần tự giữ refresh token của riêng nó thay vì đọc refresh token ambient mỗi
    // lần cần làm mới.
    _refreshToken = await ApiClient.instance.getRefreshToken();
    final userEmail =
        (_authToken != null ? AuthService.instance.emailFromToken(_authToken!) : null) ??
        'anonymous';
    _earnedKey = '$_earnedKeyPrefix$userEmail';
    _earnedDateKey = '$_earnedDateKeyPrefix$userEmail';
    _activeMinutesKey = '$_activeMinutesKeyPrefix$userEmail';
    _activeMinutesDateKey = '$_activeMinutesDateKeyPrefix$userEmail';
    _hourlyDataKey = '$_hourlyDataKeyPrefix$userEmail';

    _prefs = await SharedPreferences.getInstance();
    final today = _formatDate(DateTime.now());

    _earnedDate = _prefs!.getString(_earnedDateKey);
    final earnedWasToday = _earnedDate == today;
    _earnedSoFar = earnedWasToday ? (_prefs!.getInt(_earnedKey) ?? 0) : 0;
    _earnedDate = today;

    final activeMinutesDate = _prefs!.getString(_activeMinutesDateKey);
    _activeMinutesSoFar =
        activeMinutesDate == today ? (_prefs!.getInt(_activeMinutesKey) ?? 0) : 0;

    // Dữ liệu theo giờ reset đúng cùng một ranh giới ngày với _earnedSoFar -
    // cùng một điều kiện kiểm tra trong _onStepCount xóa cả hai - nên nó được
    // seed từ cùng điều kiện earnedWasToday thay vì dùng một date key thứ hai
    // tách biệt, vốn có thể bị lệch khỏi đồng bộ với nó.
    if (earnedWasToday) {
      for (final raw in _prefs!.getStringList(_hourlyDataKey) ?? const []) {
        final parts = raw.split(':');
        final hour = int.parse(parts[0]);
        _hourlySteps[hour] = int.parse(parts[1]);
        _hourlyActiveMinutes[hour] = int.parse(parts[2]);
      }
    }

    // start() chỉ (re)chạy khi service thực sự không còn chạy nữa - việc
    // đóng/mở lại UI thông thường không bao giờ dừng nó, nên việc chạy đến
    // đoạn này nghĩa là tracking đã thực sự trải qua một lần dừng thật sự, dù
    // là chủ động (Close App, đăng xuất) hay không chủ động (OS/OEM battery
    // manager kill foreground service - đã xác nhận qua dumpsys trên thiết
    // bị thật rằng điều này xảy ra định kỳ ngay cả khi đã bật isForegroundMode
    // + service type health). Dù là trường hợp nào, cũng phải xóa sạch mọi
    // trạng thái dẫn xuất từ cảm biến dùng chung cho thiết bị bên dưới
    // *trước khi* đọc lại nó, để event đầu tiên sắp tới tái lập baseline mới
    // (delta=0, giống hệt đường đi khi thiết bị reboot) thay vì ghi nhận bất
    // kỳ thứ gì cảm biến đã tích lũy trong khoảng gap đó như một kiểu backfill.
    // Việc xóa cả _lastActiveEventTimeKey/_windowSamplesKey/_activeMillisKey,
    // chứ không chỉ riêng step checkpoint, cũng quan trọng không kém: nếu để
    // sót một _lastActiveEventTime cũ, event thật *tiếp theo* sau khi resume
    // sẽ tính khoảng thời gian trôi qua kể từ event trước đó trải dài suốt cả
    // khoảng downtime, âm thầm tái tạo lại đúng lượt ghi nhận mà đoạn code
    // này muốn ngăn chặn.
    //
    // Trước đây đoạn này chỉ chạy khi dừng chủ động (được canh bởi một cờ
    // `markExplicitlyPaused` cũ, nay đã bị gỡ bỏ), để một khoảng gap không
    // chủ động rơi xuống nhánh fallback ước lượng gap trong
    // `_onActiveMinuteTick`. Điều đó khiến số bước (được khôi phục chính
    // xác, nhờ bộ đếm cộng dồn của chính cảm biến) và số phút active (chỉ
    // được khôi phục như một *ước lượng* nhịp độ, vốn dễ bị pha loãng về 0
    // khi gap idle dài) hiển thị lệch nhau rõ rệt sau cùng một lần restart -
    // đã xác nhận trên thiết bị thật: một lần restart qua đêm do Samsung kill
    // pin đã backfill đúng số bước thật nhưng ghi nhận 0 phút active/calo cho
    // cùng khoảng gap đó. Việc chọn cách này thay vì giữ lại backfill bước
    // chính xác là có chủ đích: bỏ đi một step delta có thật, biết chính xác,
    // vẫn là dữ liệu tệ hơn so với không có nó, nhưng một metric mà đôi khi
    // đúng một cách hồi tố và đôi khi âm thầm sai tùy theo hình dạng của gap
    // lại là trải nghiệm người dùng tệ hơn so với một metric luôn nhất quán
    // theo kiểu "không tính thời gian mà nó thực sự chưa theo dõi".
    await _prefs!.remove(_globalCheckpointKey);
    await _prefs!.remove(_globalCheckpointTimeKey);
    await _prefs!.remove(_lastActiveEventTimeKey);
    await _prefs!.remove(_windowSamplesKey);
    await _prefs!.remove(_activeMillisKey);
    _globalCheckpoint = null;
    _globalCheckpointTime = null;
    _lastActiveEventTime = null;
    _activeMillisAccumulator = 0;

    // Reseed dữ liệu chi tiết theo giờ từ backend *trước khi* đoạn seed theo
    // ngày bên dưới phát (broadcast) các stream của nó - thứ tự này được cố
    // tình đảo lại so với một phiên bản trước đây của method này, vốn làm
    // ngược lại. Một UI chỉ dựa trên getter đơn thuần (consumer gốc duy nhất
    // của class này) sẽ không quan tâm đến thứ tự này, vì nó đọc lại
    // hourlyStepsToday/hourlyActiveMinutesToday trực tiếp mỗi lần rebuild bất
    // kể stream nào đã trigger. Nhưng một listener nối các stream này thành
    // một payload snapshot tại một thời điểm cụ thể (xem broadcastActivity
    // trong background_step_service.dart, vốn đọc đồng bộ chính các getter
    // đó bên trong các listener của todaySteps/todayActiveMinutes bên dưới)
    // sẽ chụp lại đúng những gì chúng đang giữ *ngay tại thời điểm đó* - nếu
    // đoạn reseed này vẫn chạy sau các broadcast của seed theo ngày, snapshot
    // đầu tiên gửi cho UI sẽ mang đúng số bước/phút active nhưng map theo giờ
    // lại rỗng, và chỉ tự sửa đúng lại ở event cảm biến thật tiếp theo. Đã
    // được xác nhận qua một báo cáo thực tế: số bước/thời gian active hiển
    // thị đúng, nhưng biểu đồ theo giờ vẫn rỗng cho đến khi người dùng đi bộ
    // thêm - đúng là dấu hiệu của lỗi này. Giá trị theo giờ từ server thay
    // thế hoàn toàn, chứ không gộp với, seed cục bộ ở trên - giúp phục hồi
    // sau khi cài lại app/xóa storage.
    final hourlySeeded = await HourlyStepService.instance.fetchHourlyEntries(
      DateTime.now(),
      token: _authToken,
    );
    if (hourlySeeded != null) {
      _hourlySteps = {};
      _hourlyActiveMinutes = {};
      for (final entry in hourlySeeded) {
        _hourlySteps[entry.hour] = entry.stepCount;
        _hourlyActiveMinutes[entry.hour] = entry.activeMinutes;
      }
    }

    final seeded = await StepService.instance.fetchDailyEntry(DateTime.now(), token: _authToken);
    if (seeded != null) {
      _earnedSoFar = seeded.stepCount;
      _activeMinutesSoFar = seeded.activeMinutes;
      if (!_controller.isClosed) _controller.add(_earnedSoFar);
      if (!_activeMinutesController.isClosed) {
        _activeMinutesController.add(_activeMinutesSoFar);
      }
    }

    _subscription = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: (_) {
        sensorUnavailable = true;
      },
    );

    _syncTimer = Timer.periodic(_syncInterval, (_) => pushNow());
  }

  // Việc tính "hôm nay" một lần duy nhất trong start() rồi giữ nguyên giá
  // trị đó (cách làm trước đây của method này, trước khi có background-
  // tracking service) là vô hại khi vòng đời của một StepTracker chỉ gói gọn
  // trong một phiên app - người dùng mở lại app vào ngày hôm sau luôn đồng
  // nghĩa với một lệnh gọi start() hoàn toàn mới với giá trị được tính lại từ
  // đầu. Nhưng khi background service có thể chạy liên tục nhiều ngày mà
  // không hề restart, giá trị cũ đã chụp đó âm thầm không còn là "hôm nay"
  // nữa ngay khi qua nửa đêm, và đoạn reset theo ranh giới ngày bên dưới
  // (`_earnedDate != today`) sẽ không bao giờ còn kích hoạt lại được - đã
  // xác nhận qua một báo cáo thực tế về việc số bước/phút active bị cộng dồn
  // xuyên qua ranh giới ngày thay vì được reset. Thay vào đó, giá trị này
  // được tính lại từ đầu dựa trên timestamp của chính event này ở mỗi lần
  // gọi.
  void _onStepCount(StepCount event) {
    final today = _formatDate(event.timeStamp);
    final cumulative = event.steps;

    if (_earnedDate != today) {
      _earnedSoFar = 0;
      _activeMinutesSoFar = 0;
      _hourlySteps = {};
      _hourlyActiveMinutes = {};
      _lastSyncedHourlySteps = {};
      _lastSyncedHourlyActiveMinutes = {};
      _earnedDate = today;
    }

    // Đọc lại từ đầu thay vì tin vào giá trị trong bộ nhớ: nếu một tracker
    // của tài khoản vừa bị chuyển khỏi vẫn còn sống (xem class doc - việc
    // dispose widget có thể trễ sau route transition vài trăm mili-giây),
    // thì cả tracker đó lẫn tracker mới này đều đang subscribe độc lập vào
    // cùng một sensor stream. Đọc lại checkpoint từ đầu nghĩa là bất kỳ bên
    // nào xử lý một event nhất định sau cùng cũng sẽ thấy được update đã
    // được persist của bên xử lý trước, và ghi nhận đúng là 0 (hoặc một delta
    // nhỏ hơn) thay vì cả hai cùng ghi nhận trùng cùng một lượng bước chân
    // vật lý cho hai tài khoản khác nhau.
    _globalCheckpoint = _prefs?.getInt(_globalCheckpointKey) ?? _globalCheckpoint;
    _globalCheckpointTime =
        _parseTimestamp(_prefs?.getString(_globalCheckpointTimeKey)) ?? _globalCheckpointTime;
    final checkpointTimeBefore = _globalCheckpointTime;

    final isReboot = _globalCheckpoint != null && cumulative < _globalCheckpoint!;
    final int delta;
    if (_globalCheckpoint == null || isReboot) {
      // Lần đọc đầu tiên, hoặc thiết bị đã reboot kể từ checkpoint gần nhất
      // (cảm biến reset về 0 khi reboot) - vòng này không ghi nhận gì cả,
      // chỉ thiết lập lại một điểm tham chiếu mới.
      _globalCheckpoint = cumulative;
      delta = 0;
    } else {
      delta = cumulative - _globalCheckpoint!;
      _earnedSoFar += delta;
      _globalCheckpoint = cumulative;
    }
    _globalCheckpointTime = event.timeStamp;

    _prefs?.setInt(_earnedKey, _earnedSoFar);
    _prefs?.setString(_earnedDateKey, _earnedDate!);
    _prefs?.setInt(_globalCheckpointKey, _globalCheckpoint!);
    _prefs?.setString(_globalCheckpointTimeKey, _globalCheckpointTime!.toIso8601String());

    if (!_controller.isClosed) {
      _controller.add(_earnedSoFar);
    }

    if (delta > 0) {
      _attributeDeltaToHours(checkpointTimeBefore, event.timeStamp, delta);
    }

    _onActiveMinuteTick(event, today, delta);
  }

  /// Chia [delta] ra cho (các) giờ nằm giữa [from] và [to], theo trọng số là
  /// thời gian trôi qua ở mỗi giờ - để một lump delta bao trùm một khoảng gap
  /// trong việc gửi dữ liệu cảm biến (app bị backgrounded/đóng, rồi mở lại
  /// sau đó) được đặt gần đúng vào lúc nó thực sự xảy ra, thay vì dồn hết vào
  /// giờ mà nó tình cờ đến. Cắt [from] về đầu ngày lịch (calendar day) của
  /// [to], để một gap vắt qua nửa đêm không bao giờ bị gán vào bucket map của
  /// một ngày khác (vốn đã bị reset) - một edge case nhỏ được chấp nhận.
  ///
  /// Vượt quá [_maxHourSplitGap] thì dừng chia và ghi nhận toàn bộ delta cho
  /// giờ của [to]. Điều này được phát hiện qua test thực tế trên thiết bị:
  /// mỗi giờ trọn vẹn bên trong một gap có cùng tỉ lệ thời lượng so với tổng
  /// gap, nên một gap dài (điện thoại idle nhiều giờ, rồi có một đợt đi bộ
  /// ngắn ngay trước khi mở lại app) không giảm dần như một phân bố thực -
  /// nó tạo ra một "cao nguyên" phẳng với cùng một tỉ lệ lặp lại ở mọi giờ
  /// trọn vẹn, bịa ra nhiều giờ "hoạt động đều đặn" chưa từng xảy ra. Qua
  /// khỏi giới hạn đó thì cũng không còn cơ sở thực nào để biết các bước
  /// chân đã xảy ra *ở đâu* trong gap, nên một đỉnh (spike) trung thực duy
  /// nhất tại giờ đến còn tốt hơn là một cao nguyên trải dài nhiều giờ gây
  /// hiểu nhầm.
  void _attributeDeltaToHours(DateTime? from, DateTime to, int delta) {
    final startOfToday = DateTime(to.year, to.month, to.day);
    var cursor = (from == null || from.isBefore(startOfToday)) ? startOfToday : from;

    if (!cursor.isBefore(to) || to.difference(cursor) > _maxHourSplitGap) {
      _hourlySteps[to.hour] = (_hourlySteps[to.hour] ?? 0) + delta;
      _persistHourlyData();
      return;
    }

    final totalMs = to.difference(cursor).inMilliseconds;
    var attributed = 0;
    while (cursor.isBefore(to)) {
      final hourEnd = DateTime(
        cursor.year,
        cursor.month,
        cursor.day,
        cursor.hour,
      ).add(const Duration(hours: 1));
      final segmentEnd = hourEnd.isBefore(to) ? hourEnd : to;
      final isLastSegment = segmentEnd.isAtSameMomentAs(to);
      final share = isLastSegment
          ? delta - attributed
          : (delta * segmentEnd.difference(cursor).inMilliseconds / totalMs).round();
      _hourlySteps[cursor.hour] = (_hourlySteps[cursor.hour] ?? 0) + share;
      attributed += share;
      cursor = segmentEnd;
    }

    _persistHourlyData();
  }

  void _persistHourlyData() {
    final hours = <int>{..._hourlySteps.keys, ..._hourlyActiveMinutes.keys};
    final encoded = hours
        .map((h) => '$h:${_hourlySteps[h] ?? 0}:${_hourlyActiveMinutes[h] ?? 0}')
        .toList();
    _prefs?.setStringList(_hourlyDataKey, encoded);
  }

  void _onActiveMinuteTick(StepCount event, String today, int delta) {
    // Chỉ tracker nào có delta thực sự được chấp nhận ở trên mới được đụng
    // vào trạng thái rolling-window dùng chung - xem class doc để biết tại
    // sao delta bằng 0 (lần đọc đầu tiên/sau reboot, hoặc một tracker cũ đang
    // chạy đua mà event của nó đã bị bên khác giành mất) phải là no-op ở
    // đây.
    if (delta <= 0) return;

    // Đọc lại từ đầu, cùng lý do như step checkpoint: một tracker thứ hai
    // đang chạy đua có thể đã đẩy trạng thái dùng chung này lên trước rồi.
    final rawSamples = _prefs?.getStringList(_windowSamplesKey) ?? const [];
    _lastActiveEventTime =
        _parseTimestamp(_prefs?.getString(_lastActiveEventTimeKey)) ?? _lastActiveEventTime;
    _activeMillisAccumulator = _prefs?.getInt(_activeMillisKey) ?? _activeMillisAccumulator;

    final eventTime = event.timeStamp;
    final windowStart = eventTime.subtract(const Duration(seconds: kActiveWindowSeconds));

    // Loại bỏ các mẫu đã hết hạn khỏi cửa sổ trượt, rồi thêm mẫu này vào -
    // danh sách các cặp "millis:steps" thô này *chính là* cửa sổ trượt.
    var stepsInWindow = delta;
    final samples = <String>['${eventTime.millisecondsSinceEpoch}:$delta'];
    for (final raw in rawSamples) {
      final parts = raw.split(':');
      final sampleTime = DateTime.fromMillisecondsSinceEpoch(int.parse(parts[0]));
      if (sampleTime.isAfter(windowStart)) {
        samples.add(raw);
        stepsInWindow += int.parse(parts[1]);
      }
    }

    if (_lastActiveEventTime != null) {
      final elapsedMs = eventTime.difference(_lastActiveEventTime!).inMilliseconds;
      if (elapsedMs <= kActiveWindowSeconds * 1000) {
        // Một event được stream trực tiếp, liên tục (app đang ở foreground) -
        // vẫn gate theo đúng nhịp độ của cửa sổ trượt như mọi khi. Các đợt
        // hoạt động ngắt quãng bởi lúc nghỉ vẫn cộng dồn lại được: bộ tích
        // lũy chỉ được "tiêu" đi khi đủ một phút trọn vẹn được ghi nhận, chứ
        // không bao giờ bị reset chỉ vì có lúc idle ở giữa.
        if (stepsInWindow >= kActiveMinuteStepThreshold) {
          final priorStepsInWindow = stepsInWindow - delta;
          if (priorStepsInWindow < kActiveMinuteStepThreshold) {
            // Rising edge: cửa vừa mở ở đúng event này (trước đó cửa sổ
            // chưa đạt ngưỡng). Cộng bù hồi tố từ mẫu cũ nhất còn sống trong
            // `samples` (luôn là phần tử cuối, vì danh sách này luôn được
            // dựng theo thứ tự mới nhất trước) cho tới event hiện tại, thay
            // vì chỉ `elapsedMs` kể từ event ngay trước - nếu không, toàn bộ
            // thời gian "ngấm" để tổng bước trong cửa sổ đạt ngưỡng (có thể
            // tới gần [kActiveWindowSeconds]) sẽ bị tính là 0 vĩnh viễn, dù
            // chuỗi sự kiện đó chính là bằng chứng của một đợt đi bộ liên
            // tục. Chặn trần tự nhiên ở [kActiveWindowSeconds] vì mẫu cũ hơn
            // đã bị lọc khỏi cửa sổ ở vòng lặp phía trên. Đánh đổi: nếu chuỗi
            // "ngấm" chậm (vài bước thưa thớt rồi dồn dập ngay cuối cửa sổ),
            // cả khoảng đó vẫn được tính trọn là active dù phần đầu không
            // thực sự liên tục - chấp nhận được vì để đạt ngưỡng
            // [kActiveMinuteStepThreshold] trong vòng 30s gần như luôn đồng
            // nghĩa với việc đang đi bộ thật, không phải cử động lẻ tẻ.
            final oldestSampleTime = DateTime.fromMillisecondsSinceEpoch(
                int.parse(samples.last.split(':')[0]));
            _activeMillisAccumulator +=
                eventTime.difference(oldestSampleTime).inMilliseconds;
          } else {
            _activeMillisAccumulator += elapsedMs;
          }
        }
      } else {
        // Event này đến sau một khoảng gap rộng hơn cả cửa sổ - app đã bị
        // backgrounded/đóng và chỉ vừa nhận được một `StepCount` dạng lump
        // khi resume (bản thân cảm biến OS không bao giờ ngừng đếm, chỉ có
        // khả năng *nhìn thấy* từng event riêng lẻ của app này trong lúc nó
        // không chạy là bị mất - xem class doc). Cửa sổ trượt lúc này không
        // còn ý nghĩa gì (nó chỉ còn giữ đúng một mẫu này, vì mọi mẫu cũ hơn
        // đều đã hết hạn), nên điều kiện cũ `stepsInWindow >= threshold`
        // thoái hóa thành "lump này có >= kActiveMinuteStepThreshold bước
        // thô tổng cộng hay không", mà không hề quan tâm gap đó thực sự dài
        // bao lâu - giới hạn thời gian ghi nhận chỉ ở mức [kActiveWindowSeconds]
        // bất kể kích thước delta nghĩa là một đợt đi bộ 20 phút thật sự với
        // app đã đóng chỉ được ghi nhận tối đa ~30 giây (thường còn chưa đủ
        // một phút trọn vẹn). Thay vào đó, gate theo nhịp độ trung bình của
        // chính delta này trên khoảng gap *thực* đã trôi qua, và nếu nó vượt
        // qua cùng ngưỡng tính theo mili-giây, ghi nhận đúng thời gian đã
        // trôi qua thực tế - giới hạn ở [_maxHourSplitGap] vì cùng lý do mà
        // việc gán bước chân theo giờ cũng giới hạn ở đó: qua khỏi mức đó thì
        // không còn cơ sở thực nào để coi cả gap là hoạt động liên tục thay
        // vì chỉ là một đợt ngắn ngay trước khi mở lại app.
        final thresholdPerMs = kActiveMinuteStepThreshold / (kActiveWindowSeconds * 1000);
        if (delta / elapsedMs >= thresholdPerMs) {
          _activeMillisAccumulator += elapsedMs.clamp(0, _maxHourSplitGap.inMilliseconds);
        }
      }
    }
    _lastActiveEventTime = eventTime;

    var creditedMinutes = 0;
    while (_activeMillisAccumulator >= 60000) {
      _activeMinutesSoFar += 1;
      _activeMillisAccumulator -= 60000;
      creditedMinutes += 1;
    }
    if (creditedMinutes > 0) {
      // Tất cả đều được ghi nhận bởi event này, nên tất cả được gán vào giờ
      // của event này - xem class doc để biết tại sao chỗ này không cần chia
      // tỉ lệ theo giờ như step delta ở trên.
      _hourlyActiveMinutes[eventTime.hour] =
          (_hourlyActiveMinutes[eventTime.hour] ?? 0) + creditedMinutes;
      _persistHourlyData();
    }

    _prefs?.setStringList(_windowSamplesKey, samples);
    _prefs?.setString(_lastActiveEventTimeKey, eventTime.toIso8601String());
    _prefs?.setInt(_activeMillisKey, _activeMillisAccumulator);
    _prefs?.setInt(_activeMinutesKey, _activeMinutesSoFar);
    _prefs?.setString(_activeMinutesDateKey, today);

    if (!_activeMinutesController.isClosed) {
      _activeMinutesController.add(_activeMinutesSoFar);
    }
  }

  /// Làm mới token đã ghim nếu nó sắp hết hạn, dùng chính refresh token đã
  /// ghim của tracker này - không bao giờ đọc hay ghi session ambient, cùng
  /// lý do như việc ghim token ban đầu trong [start] (một tracker cũ không
  /// được phép ảnh hưởng tới một session mới hơn, và ngược lại). Access token
  /// giờ sống ngắn hạn (xem `jwt.expiration` phía backend), trong khi tracker
  /// này có thể chạy nền liên tục nhiều giờ, nên không chủ động làm mới thì
  /// mọi lượt đồng bộ sau một khoảng thời gian ngắn sẽ bắt đầu thất bại với
  /// 401. Vô hại nếu chưa ghim được refresh token (phiên cũ trước khi tính
  /// năng này tồn tại) hoặc nếu bản thân việc làm mới thất bại - lượt sync
  /// vẫn tiếp tục dùng token cũ và thất bại y như trước khi có cơ chế này,
  /// không tệ hơn.
  Future<void> _refreshTokenIfNeeded() async {
    final token = _authToken;
    final refreshToken = _refreshToken;
    if (token == null || refreshToken == null) return;
    if (!AuthService.instance.isExpiringSoon(token)) return;
    final newToken = await ApiClient.instance.refreshAccessToken(
      refreshToken: refreshToken,
      persist: false,
    );
    if (newToken != null) {
      _authToken = newToken;
    }
  }

  /// Đẩy các số liệu hiện có trong bộ nhớ lên backend nếu có ít nhất một
  /// trong hai thay đổi kể từ lần sync thành công gần nhất. Được dùng bởi
  /// timer định kỳ, các chuyển trạng thái vòng đời app (app-lifecycle), và
  /// pull-to-refresh.
  Future<void> pushNow() async {
    if (_earnedSoFar == _lastSyncedSteps &&
        _activeMinutesSoFar == _lastSyncedActiveMinutes) {
      // Nếu tổng theo ngày không đổi thì các bucket theo giờ cộng lại thành
      // nó cũng không đổi - nên cũng không cần sync gì ở đó cả.
      return;
    }
    await _refreshTokenIfNeeded();
    final success = await StepService.instance.syncDailyEntry(
      DateTime.now(),
      stepCount: _earnedSoFar,
      activeMinutes: _activeMinutesSoFar,
      token: _authToken,
    );
    if (success) {
      _lastSyncedSteps = _earnedSoFar;
      _lastSyncedActiveMinutes = _activeMinutesSoFar;
    }
    await _syncDirtyHours();
  }

  /// Gửi mọi giờ có số bước hoặc số phút active khác với lần sync gần nhất,
  /// trong một request gộp (batched) duy nhất - không phải một PUT riêng cho
  /// mỗi giờ, để lượng traffic sync tăng thêm do tính năng này chỉ vào
  /// khoảng một lệnh gọi thêm mỗi tick, thay vì một lệnh cho mỗi giờ bị
  /// thay đổi (dirty).
  Future<void> _syncDirtyHours() async {
    final dirty = <HourlyStepEntry>[];
    for (final hour in _hourlySteps.keys) {
      final steps = _hourlySteps[hour]!;
      final activeMin = _hourlyActiveMinutes[hour] ?? 0;
      if (_lastSyncedHourlySteps[hour] != steps ||
          _lastSyncedHourlyActiveMinutes[hour] != activeMin) {
        dirty.add(HourlyStepEntry(hour: hour, stepCount: steps, activeMinutes: activeMin));
      }
    }
    if (dirty.isEmpty) return;

    final success = await HourlyStepService.instance.syncHours(
      DateTime.now(),
      dirty,
      token: _authToken,
    );
    if (success) {
      for (final entry in dirty) {
        _lastSyncedHourlySteps[entry.hour] = entry.stepCount;
        _lastSyncedHourlyActiveMinutes[entry.hour] = entry.activeMinutes;
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
    _syncTimer?.cancel();
    _controller.close();
    _activeMinutesController.close();
  }
}
