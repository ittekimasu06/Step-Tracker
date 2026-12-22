import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../services/activity_estimator.dart';
import '../../services/api_client.dart';
import '../../services/hourly_step_service.dart';
import '../../services/post_service.dart';
import '../../services/profile_service.dart';
import '../../services/step_service.dart';
import '../../theme/app_theme.dart';
import '../friends_screen/widgets/post_card_widget.dart';
import './widgets/activity_ring_widget.dart';
import './widgets/date_navigation_widget.dart';
import './widgets/hourly_chart_section_widget.dart';
import './widgets/metric_cards_row_widget.dart';
import './widgets/total_stats_widget.dart';
import './widgets/weekly_mini_strip_widget.dart';

class ActivityDashboardScreen extends StatefulWidget {
  const ActivityDashboardScreen({super.key});

  @override
  State<ActivityDashboardScreen> createState() =>
      _ActivityDashboardScreenState();
}

class _ActivityDashboardScreenState extends State<ActivityDashboardScreen>
    with WidgetsBindingObserver {
  DateTime _selectedDate = DateTime.now();

  StreamSubscription? _activitySubscription;
  StreamSubscription? _statusSubscription;
  StreamSubscription<UserProfile>? _profileSubscription;
  int? _todaySteps;
  int? _todayActiveMinutes;
  // Số bước/số phút hoạt động theo giờ của hôm nay, được truyền live từ broadcast
  // 'activityUpdate' của background tracking service (xem
  // background_step_service.dart) - thay thế cho các getter
  // StepTracker.hourlyStepsToday/.hourlyActiveMinutesToday trực tiếp trước đây vì
  // màn hình này không còn tự giữ một instance StepTracker nữa.
  Map<int, int> _hourlySteps = {};
  Map<int, int> _hourlyActiveMinutes = {};
  bool _permissionDenied = false;
  // Chặn không cho lần fetch seed một lần từ backend bên dưới ghi đè lên một
  // giá trị live đã có, trong trường hợp response mạng về chậm.
  bool _hasLiveUpdate = false;
  UserProfile? _profile;

  // Các entry thực tế theo ngày cho những ngày khác hôm nay, được fetch theo yêu cầu từ
  // backend và cache theo khóa "yyyy-MM-dd" - xem _ensureDateFetched. Riêng hôm nay
  // không bao giờ được lưu ở đây; dữ liệu của hôm nay luôn lấy từ broadcast live của
  // background tracking service, như trước đây.
  final Map<String, Map<String, dynamic>> _fetchedDayData = {};

  // Các entry theo giờ thực tế cho những ngày khác hôm nay, được fetch theo yêu cầu từ
  // backend và cache theo khóa "yyyy-MM-dd" - xem _ensureHourlyFetched. Riêng hôm nay
  // không bao giờ được lưu ở đây; dữ liệu của hôm nay luôn lấy từ hai field live
  // _hourlySteps/_hourlyActiveMinutes. Chỉ được điền cho các ngày nằm trong
  // kHourlyRetentionDays - backend sẽ xóa dữ liệu theo giờ cũ hơn khoảng đó.
  final Map<String, List<Map<String, dynamic>>> _fetchedHourlyData = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Background tracking service chỉ tồn tại trên Android (xem doc của
    // background_step_service.dart) - trên web/iOS không có gì để subscribe hay start,
    // và FlutterBackgroundService() sẽ throw trên web nếu đụng vào dù chỉ một lần. Các lần
    // fetch seed một lần bên dưới (StepService/HourlyStepService, dùng HTTP thuần) vẫn là
    // nguồn dữ liệu duy nhất cho hôm nay trên các nền tảng đó - chỉ đọc, phù hợp với giới
    // hạn đã chấp nhận của bản web.
    if (!kIsWeb && Platform.isAndroid) {
      _activitySubscription =
          FlutterBackgroundService().on('activityUpdate').listen((event) {
        if (!mounted || event == null) return;
        _hasLiveUpdate = true;
        setState(() {
          _todaySteps = event['steps'] as int;
          _todayActiveMinutes = event['activeMinutes'] as int;
          _hourlySteps = (event['hourlySteps'] as Map).map(
            (k, v) => MapEntry(int.parse(k as String), v as int),
          );
          _hourlyActiveMinutes = (event['hourlyActiveMinutes'] as Map).map(
            (k, v) => MapEntry(int.parse(k as String), v as int),
          );
        });
      });
      _statusSubscription =
          FlutterBackgroundService().on('trackerStatus').listen((event) {
        if (!mounted || event == null) return;
        setState(() => _permissionDenied = event['permissionDenied'] as bool);
      });
      _requestPermissionsAndStartTracking();
    }

    // Seed một lần cho lần vẽ đầu tiên, trước khi có broadcast nào từ background service
    // tới - _hasLiveUpdate ngăn response chậm ở đây ghi đè lên một giá trị đã live. Việc
    // này còn cần thiết ngay cả sau lần vẽ đầu: nếu background service *đã* đang chạy từ
    // phiên trước (trường hợp phổ biến - đóng app không làm nó dừng), lệnh gọi
    // startService() trong _requestPermissionsAndStartTracking ở trên sẽ là no-op
    // (isRunning() đã true), nên StepTracker.start không chạy lại và không broadcast lại
    // gì cả - nếu không có seed này, dashboard sẽ không hiển thị gì cho đến sự kiện bước
    // chân thực tế tiếp theo, có thể phải chờ khá lâu. Seed này giúp việc mở lại app hiển
    // thị đúng dữ liệu ngay lập tức bất kể service có cần (re)start hay không.
    StepService.instance.fetchDailyEntry(DateTime.now()).then((entry) {
      if (!mounted || _hasLiveUpdate || entry == null) return;
      setState(() {
        _todaySteps = entry.stepCount;
        _todayActiveMinutes = entry.activeMinutes;
      });
    });

    // Lý do tương tự, áp dụng cho các map theo giờ dùng để vẽ biểu đồ/weekly
    // strip/ước tính calo - trước đây các map này hoàn toàn không có seed riêng, chỉ
    // được set từ broadcast của background service, mà (theo lý do ở trên) có thể không
    // đến lại cho tới sự kiện bước chân thực tế tiếp theo kể cả khi mở lại app bình thường.
    HourlyStepService.instance.fetchHourlyEntries(DateTime.now()).then((entries) {
      if (!mounted || _hasLiveUpdate || entries == null) return;
      final steps = <int, int>{};
      final activeMinutes = <int, int>{};
      for (final e in entries) {
        steps[e.hour] = e.stepCount;
        activeMinutes[e.hour] = e.activeMinutes;
      }
      setState(() {
        _hourlySteps = steps;
        _hourlyActiveMinutes = activeMinutes;
      });
    });

    ProfileService.instance.fetchProfile().then((profile) {
      if (mounted) setState(() => _profile = profile);
    });
    // Settings nằm ở một tab anh em của cùng StatefulShellRoute, mà State (kể cả
    // State này) được giữ nguyên khi chuyển tab thay vì bị tạo lại - nên nếu không có
    // đoạn này, một goal được đổi trong Settings sẽ chỉ hiện ở đây sau khi restart cả
    // app, chứ không phải khi quay lại tab này. Xem ProfileService.profileUpdates.
    _profileSubscription = ProfileService.instance.profileUpdates.listen((
      profile,
    ) {
      if (mounted) setState(() => _profile = profile);
    });

    // Prefetch 6 ngày trước đó (không tính hôm nay vì luôn live) để weekly strip
    // hiển thị progress ring thật ngay khi vừa hiện ra, thay vì chỉ khi từng ngày được
    // bấm vào.
    final today = DateTime.now();
    for (var i = 1; i <= 6; i++) {
      _ensureDateFetched(
        DateTime(today.year, today.month, today.day).subtract(Duration(days: i)),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _activitySubscription?.cancel();
    _statusSubscription?.cancel();
    _profileSubscription?.cancel();
    // Không còn gọi pushNow()/tracker.dispose() ở đây nữa - tracker giờ sống trong
    // background service và theo thiết kế sẽ tồn tại lâu hơn widget này; nó vẫn tiếp tục
    // chạy (và sync theo timer 30s riêng) sau khi màn hình này bị hủy.
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Fire-and-forget để kích sync ngay khi app vào background - dù sao timer
      // định kỳ của service vẫn là lớp bảo đảm chính.
      if (!kIsWeb && Platform.isAndroid) {
        FlutterBackgroundService().invoke('sync');
      }
    }
  }

  /// Yêu cầu các quyền mà background tracking service cần (khớp với UX hiện tại là
  /// hỏi quyền khi user đến dashboard, chứ không hỏi sớm hơn trong quá trình khởi động),
  /// sau đó start service nếu chưa chạy. Chỉ áp dụng cho Android - xem doc của
  /// background_step_service.dart để biết lý do iOS nằm ngoài phạm vi.
  Future<void> _requestPermissionsAndStartTracking() async {
    if (kIsWeb || !Platform.isAndroid) return;

    final activityStatus = await Permission.activityRecognition.request();
    if (!mounted) return;
    if (!activityStatus.isGranted) {
      setState(() => _permissionDenied = true);
      return;
    }
    // Chỉ áp dụng cho Android 13+ - permission_handler coi đây là đã cấp sẵn trên
    // các phiên bản cũ hơn, nơi notification chưa phải runtime permission.
    await Permission.notification.request();

    if (!(await FlutterBackgroundService().isRunning())) {
      await FlutterBackgroundService().startService();
    }
  }

  /// Kết nối contract dạng awaitable của RefreshIndicator với cơ chế nhắn tin
  /// fire-and-forget invoke()/on() của background service: kích một lần sync ngay lập tức
  /// và chờ phản hồi 'syncComplete', có timeout ngắn dự phòng trong trường hợp service
  /// không chạy.
  Future<void> _handleRefresh() {
    if (kIsWeb || !Platform.isAndroid) return Future.value();
    final completer = Completer<void>();
    late final StreamSubscription sub;
    sub = FlutterBackgroundService().on('syncComplete').listen((_) {
      if (!completer.isCompleted) completer.complete();
      sub.cancel();
    });
    FlutterBackgroundService().invoke('sync');
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => sub.cancel(),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  static String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  /// Dựng map hiển thị mà mọi ngày (hôm nay hay ngày khác) đều được render từ đó.
  /// Calories/distance luôn được tính phía client từ số bước cộng với
  /// weight/height/age/gender của [_profile] (xem [ActivityEstimator]), và goal luôn
  /// lấy từ profile hiện tại - không có goal lịch sử theo từng ngày, nên một ngày trong
  /// quá khứ được hiển thị so với goal của hôm nay, giống như chính "hôm nay".
  ///
  /// `totalCalories` = calo hoạt động (lượng đốt thêm do đi bộ) + calo nghỉ ngơi
  /// (BMR - lượng cơ thể đốt chỉ để duy trì sự sống, chiếm phần lớn tổng calo thực tế
  /// trong ngày). [isToday] quyết định tính bao nhiêu phần BMR của ngày: một ngày đã
  /// hoàn tất trong quá khứ được tính đủ 24h calo nghỉ ngơi, còn hôm nay chỉ tính phần
  /// thời gian đã trôi qua, để con số không bao gồm calo chưa thực sự được đốt.
  ///
  /// Calo hoạt động được tính qua [ActivityEstimator.activityCalories] (dựa trên MET,
  /// thay đổi theo tốc độ đi bộ suy ra được) thay vì một hằng số cố định trên mỗi bước.
  /// Khi cả [hourlySteps] và [hourlyActiveMinutes] đều được cung cấp (chỉ xảy ra với
  /// hôm nay - xem nơi gọi), tổng cả ngày là *tổng* của công thức đó áp dụng theo từng
  /// giờ, thay vì gọi một lần trên tổng cả ngày - gọi một lần trên cả ngày sẽ trộn lẫn
  /// các bước đi rải rác/ngẫu nhiên vào nhịp độ của một đợt đi bền bỉ không liên quan,
  /// và có thể gây ước tính cao hơn thực tế đáng kể (xem doc của
  /// [ActivityEstimator.activityCalories]). Các ngày trong quá khứ dùng lại cách gọi một
  /// lần trên cả ngày vì dữ liệu theo giờ của chúng được fetch riêng và có thể chưa sẵn
  /// sàng - đây là một xấp xỉ nhỏ đã được chấp nhận cho các ngày đó, không áp dụng cho
  /// hôm nay.
  Map<String, dynamic> _buildDayData({
    required String dateKey,
    required int steps,
    required int activeMinutes,
    required bool isToday,
    Map<int, int>? hourlySteps,
    Map<int, int>? hourlyActiveMinutes,
  }) {
    final activityCalories = (hourlySteps != null && hourlyActiveMinutes != null)
        ? _sumHourlyActivityCalories(hourlySteps, hourlyActiveMinutes)
        : ActivityEstimator.activityCalories(
            steps: steps,
            activeMinutes: activeMinutes,
            weightKg: _profile?.weightKg,
            heightCm: _profile?.heightCm,
          ).round();
    final fullDayBmr = ActivityEstimator.bmr(
      weightKg: _profile?.weightKg,
      heightCm: _profile?.heightCm,
      age: _profile?.age,
      gender: _profile?.gender,
    );
    final elapsedFraction =
        isToday ? ActivityEstimator.elapsedDayFraction(DateTime.now()) : 1.0;
    final restingCalories =
        ActivityEstimator.restingCalories(fullDayBmr, elapsedFraction).round();
    return {
      'date': dateKey,
      'steps': steps,
      'stepGoal': _profile?.stepGoal ?? kDefaultStepGoal,
      'activeMinutes': activeMinutes,
      'activeGoal': _profile?.activeMinutesGoal ?? kDefaultActiveMinutesGoal,
      'activityCalories': activityCalories,
      'calorieGoal': _profile?.calorieGoal ?? kDefaultCalorieGoal,
      'totalCalories': activityCalories + restingCalories,
      'distanceKm': ActivityEstimator.distanceKm(steps, _profile?.heightCm),
    };
  }

  /// Xem doc của [_buildDayData] để biết lý do hàm này tính tổng theo từng giờ thay vì
  /// gọi [ActivityEstimator.activityCalories] một lần trên tổng cả ngày.
  int _sumHourlyActivityCalories(
    Map<int, int> steps,
    Map<int, int> activeMinutes,
  ) {
    return ActivityEstimator.sumHourlyActivityCalories(
      steps,
      activeMinutes,
      weightKg: _profile?.weightKg,
      heightCm: _profile?.heightCm,
    );
  }

  /// Fetch và cache entry thực tế của một ngày không phải hôm nay từ backend, nếu
  /// chưa có sẵn. Hôm nay chủ ý không bao giờ được cache ở đây - dữ liệu của hôm nay
  /// luôn lấy từ broadcast live của background tracking service (xem
  /// [_activitySubscription]).
  Future<void> _ensureDateFetched(DateTime date) async {
    if (_isToday(date)) return;
    final dateStr = _formatDate(date);
    if (_fetchedDayData.containsKey(dateStr)) return;

    final entry = await StepService.instance.fetchDailyEntry(date);
    if (!mounted) return;
    setState(() {
      _fetchedDayData[dateStr] = _buildDayData(
        dateKey: dateStr,
        steps: entry?.stepCount ?? 0,
        activeMinutes: entry?.activeMinutes ?? 0,
        isToday: false,
      );
    });
  }

  /// Số bước và số phút hoạt động của hôm nay đến live từ background tracking service;
  /// mọi ngày khác được fetch theo yêu cầu từ backend thật (xem [_ensureDateFetched])
  /// và cache trong [_fetchedDayData] - null ở đây nghĩa là "chưa có kết quả" (sắp được
  /// fetch, hoặc đang fetch dở), không phải "đã xác nhận không có dữ liệu". Biểu đồ phân
  /// tích theo giờ vẫn dùng dữ liệu mock, được theo dõi như một việc cần làm riêng, lớn
  /// hơn.
  Map<String, dynamic>? get _todayData {
    if (_isToday(_selectedDate)) {
      return _buildDayData(
        dateKey: 'today',
        steps: _todaySteps ?? 0,
        activeMinutes: _todayActiveMinutes ?? 0,
        isToday: true,
        hourlySteps: _hourlySteps,
        hourlyActiveMinutes: _hourlyActiveMinutes,
      );
    }

    final dateStr = _formatDate(_selectedDate);
    final cached = _fetchedDayData[dateStr];
    if (cached == null) {
      _ensureDateFetched(_selectedDate);
    }
    return cached;
  }

  /// Dữ liệu của 7 ngày gần nhất cho [WeeklyMiniStripWidget], bao gồm cả entry live
  /// của hôm nay nhưng gắn với ngày thật (không dùng sentinel `'today'` mà
  /// [_todayData] dùng nội bộ) để cơ chế tra cứu theo chuỗi ngày của strip tìm thấy nó.
  List<Map<String, dynamic>> get _weeklyStripData {
    final now = DateTime.now();
    final todayEntry = _buildDayData(
      dateKey: _formatDate(now),
      isToday: true,
      steps: _todaySteps ?? 0,
      activeMinutes: _todayActiveMinutes ?? 0,
      hourlySteps: _hourlySteps,
      hourlyActiveMinutes: _hourlyActiveMinutes,
    );
    return [todayEntry, ..._fetchedDayData.values];
  }

  int _daysAgo(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    return today.difference(d).inDays;
  }

  /// Backend xóa dữ liệu theo giờ cũ hơn [kHourlyRetentionDays] - nên không cần
  /// fetch (hay hiển thị các cột toàn số 0 trông như rỗng) cho một ngày ngoài khoảng
  /// đó; UI sẽ hiển thị một thông báo rõ ràng thay vào đó.
  bool get _hourlyDataAvailableForSelectedDate =>
      _isToday(_selectedDate) || _daysAgo(_selectedDate) < kHourlyRetentionDays;

  List<Map<String, dynamic>> _buildHourlyChartData(
    Map<int, int> steps,
    Map<int, int> activeMinutes,
  ) {
    return List.generate(24, (h) {
      final s = steps[h] ?? 0;
      final a = activeMinutes[h] ?? 0;
      return {
        'hour': h,
        'steps': s,
        'activeMin': a,
        'calories': ActivityEstimator.activityCalories(
          steps: s,
          activeMinutes: a,
          weightKg: _profile?.weightKg,
          heightCm: _profile?.heightCm,
        ).round(),
      };
    });
  }

  /// Fetch và cache các entry theo giờ của một ngày không phải hôm nay, nếu nằm
  /// trong cửa sổ lưu trữ và chưa có sẵn. Hôm nay luôn lấy live từ background tracking
  /// service; các ngày ngoài cửa sổ lưu trữ không bao giờ được fetch.
  Future<void> _ensureHourlyFetched(DateTime date) async {
    if (_isToday(date)) return;
    if (_daysAgo(date) >= kHourlyRetentionDays) return;
    final dateStr = _formatDate(date);
    if (_fetchedHourlyData.containsKey(dateStr)) return;

    final entries = await HourlyStepService.instance.fetchHourlyEntries(date);
    if (!mounted) return;
    final steps = <int, int>{};
    final activeMinutes = <int, int>{};
    for (final e in entries ?? const <HourlyStepEntry>[]) {
      steps[e.hour] = e.stepCount;
      activeMinutes[e.hour] = e.activeMinutes;
    }
    setState(() {
      _fetchedHourlyData[dateStr] = _buildHourlyChartData(steps, activeMinutes);
    });
  }

  /// Dữ liệu biểu đồ theo giờ cho [_selectedDate] - null nghĩa là "vẫn đang tải"
  /// (chỉ xảy ra khi [_hourlyDataAvailableForSelectedDate] là true; nơi gọi nên kiểm tra
  /// điều đó trước đối với các ngày ngoài cửa sổ lưu trữ).
  List<Map<String, dynamic>>? get _selectedHourlyData {
    if (_isToday(_selectedDate)) {
      return _buildHourlyChartData(
        _hourlySteps,
        _hourlyActiveMinutes,
      );
    }
    final dateStr = _formatDate(_selectedDate);
    final cached = _fetchedHourlyData[dateStr];
    if (cached == null) {
      _ensureHourlyFetched(_selectedDate);
    }
    return cached;
  }

  /// Giờ có giá trị cao nhất cho [dataKey], định dạng thành nhãn - mỗi biểu đồ
  /// (steps/active time/calories) có đỉnh thực tế riêng, không dùng chung một đỉnh.
  /// Trả về '--' nếu mọi giờ đều là 0.
  String _peakTimeLabel(List<Map<String, dynamic>> hourlyData, String dataKey) {
    var peakHour = 0;
    var peakValue = 0;
    for (final entry in hourlyData) {
      final value = (entry[dataKey] as num).toInt();
      if (value > peakValue) {
        peakValue = value;
        peakHour = entry['hour'] as int;
      }
    }
    if (peakValue == 0) return '--';
    final nextHour = (peakHour + 1) % 24;
    return '${peakHour.toString().padLeft(2, '0')}:00 - '
        '${nextHour.toString().padLeft(2, '0')}:00';
  }

  void _navigateDay(int delta) {
    final newDate = _selectedDate.add(Duration(days: delta));
    setState(() => _selectedDate = newDate);
    _ensureDateFetched(newDate);
    _ensureHourlyFetched(newDate);
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      // Làm đậm header "Select date" và các nút Cancel/OK, vốn được theme date
      // picker mặc định của Material render với độ đậm bình thường.
      builder: (context, child) {
        final base = Theme.of(context);
        return Theme(
          data: base.copyWith(
            datePickerTheme: base.datePickerTheme.copyWith(
              headerHelpStyle: const TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.bold,
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                textStyle: const TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
      _ensureDateFetched(picked);
      _ensureHourlyFetched(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width >= 600;
    final data = _todayData;
    final hourlyAvailable = _hourlyDataAvailableForSelectedDate;
    final hourlyData = hourlyAvailable ? _selectedHourlyData : null;
    final showPermissionDeniedState =
        _isToday(_selectedDate) && _permissionDenied;

    final contentSlivers = _buildContentSlivers(
      context: context,
      data: data,
      hourlyAvailable: hourlyAvailable,
      hourlyData: hourlyData,
      showPermissionDeniedState: showPermissionDeniedState,
      isTablet: isTablet,
    );
    // Chỉ áp dụng cho web - header vẫn là một row full-bleed nằm ngoài scroll view
    // (SliverConstrainedCrossAxis chỉ giới hạn chiều rộng của sliver, không tự căn giữa
    // nó - một Column riêng mới thực sự căn giữa phần nội dung đã bị giới hạn), trong khi
    // mobile vẫn giữ nguyên layout CustomScrollView đơn ban đầu với header là sliver đầu
    // tiên, không đổi.
    final scrollArea = kIsWeb
        ? Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1040),
                    child: CustomScrollView(slivers: contentSlivers),
                  ),
                ),
              ),
            ],
          )
        : CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              ...contentSlivers,
            ],
          );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _handleRefresh,
          child: scrollArea,
        ),
      ),
    );
  }

  List<Widget> _buildContentSlivers({
    required BuildContext context,
    required Map<String, dynamic>? data,
    required bool hourlyAvailable,
    required List<Map<String, dynamic>>? hourlyData,
    required bool showPermissionDeniedState,
    required bool isTablet,
  }) {
    return [
              SliverToBoxAdapter(
                child: DateNavigationWidget(
                  selectedDate: _selectedDate,
                  onPrevious: () => _navigateDay(-1),
                  onNext: () => _navigateDay(1),
                ),
              ),
              SliverToBoxAdapter(
                child: WeeklyMiniStripWidget(
                  selectedDate: _selectedDate,
                  dailyData: _weeklyStripData,
                  onDayTap: (date) {
                    setState(() => _selectedDate = date);
                    _ensureDateFetched(date);
                    _ensureHourlyFetched(date);
                  },
                ),
              ),
              if (showPermissionDeniedState) ...[
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.pan_tool_outlined,
                          size: 64,
                          color: AppTheme.textDisabled(context),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Step tracking permission needed',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 16,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Allow activity access in Settings to count your steps',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 13,
                            color: AppTheme.textSecondary(context).withAlpha(179),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: openAppSettings,
                          child: Text(
                            'Open Settings',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.stepsGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (data != null) ...[
                SliverToBoxAdapter(
                  child: isTablet
                      ? _buildTabletLayout(data)
                      : _buildPhoneLayout(data),
                ),
                SliverToBoxAdapter(
                  child: TotalStatsWidget(
                    totalCalories: (data['totalCalories'] as num).toDouble(),
                    distanceKm: (data['distanceKm'] as num).toDouble(),
                  ),
                ),
                if (!hourlyAvailable) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.overlay(context, 15),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Hourly breakdown is only available for the last '
                          '$kHourlyRetentionDays days',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else if (hourlyData == null) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 24, 16, 96),
                      child: Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.stepsGreen,
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: HourlyChartSectionWidget(
                        hourlyData: hourlyData,
                        label: 'Steps',
                        color: AppTheme.stepsStat,
                        dataKey: 'steps',
                        peakTimeLabel: _peakTimeLabel(hourlyData, 'steps'),
                        unit: '',
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: HourlyChartSectionWidget(
                        hourlyData: hourlyData,
                        label: 'Active Time',
                        color: AppTheme.activeTimeStat,
                        dataKey: 'activeMin',
                        peakTimeLabel: _peakTimeLabel(hourlyData, 'activeMin'),
                        unit: 'min',
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      child: HourlyChartSectionWidget(
                        hourlyData: hourlyData,
                        label: 'Activity Calories',
                        color: AppTheme.caloriesStat,
                        dataKey: 'calories',
                        peakTimeLabel: _peakTimeLabel(hourlyData, 'calories'),
                        unit: 'kcal',
                      ),
                    ),
                  ),
                ],
              ] else ...[
                // Một ngày không phải hôm nay chỉ rơi vào nhánh này khi lần fetch của
                // nó vẫn đang dở - _buildDayData luôn trả về một entry thật (có thể toàn
                // giá trị 0) khi đã có kết quả, nên null ở đây không bao giờ có nghĩa là
                // "đã xác nhận không có hoạt động", mà chỉ là "chưa biết".
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.stepsGreen,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Loading activity...',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
    ];
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Row(
        children: [
          Text(
            'Daily Activity',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          // Chỉ hiển thị cho hôm nay - số liệu của một ngày trong quá khứ đã cố định và
          // mang tính lịch sử, nên "chia sẻ tiến độ hiện tại" không áp dụng cho chúng
          // (xem doc của _shareProgress).
          if (_isToday(_selectedDate))
            IconButton(
              icon: Icon(
                Icons.ios_share,
                size: 20,
                color: AppTheme.textBright(context),
              ),
              onPressed: () => _shareProgress(context),
            ),
          IconButton(
            icon: Icon(
              Icons.calendar_month_outlined,
              size: 22,
              color: AppTheme.textBright(context),
            ),
            onPressed: () => _pickDate(context),
          ),
        ],
      ),
    );
  }

  /// Đăng số bước/số phút hoạt động/calo (và goal) hiện tại của hôm nay dưới dạng một
  /// snapshot đóng băng lên Connect feed - xem doc backend của `Post` để biết lý do nó là
  /// snapshot đóng băng thay vì một tham chiếu live. Xem trước đúng [PostCardWidget] sẽ
  /// hiển thị trong feed của bạn bè trước khi thực sự chia sẻ, được dựng từ cùng
  /// [_todayData] mà dashboard đang hiển thị, nên bản xem trước và bài đăng thật không
  /// bao giờ có thể khác nhau về mặt hiển thị.
  Future<void> _shareProgress(BuildContext context) async {
    final data = _todayData;
    if (data == null) return;

    final previewPost = <String, dynamic>{
      'fullName': _profile?.fullName ?? 'You',
      'avatarId': _profile?.avatarId,
      'postDate': _formatDate(_selectedDate),
      'stepCount': data['steps'],
      'stepGoal': data['stepGoal'],
      'activeMinutes': data['activeMinutes'],
      'activeMinutesGoal': data['activeGoal'],
      'calorieCount': data['activityCalories'],
      'calorieGoal': data['calorieGoal'],
      'likeCount': 0,
      'likedByMe': false,
    };

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 20, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share your progress?',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Theme.of(ctx).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Your friends will see today's stats exactly as they are right now - "
              "it won't update if you walk more later.",
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 12,
                color: AppTheme.textSecondary(ctx),
              ),
            ),
            const SizedBox(height: 16),
            PostCardWidget(post: previewPost, showLikeAction: false),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel', style: TextStyle(fontFamily: 'Manrope')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Share', style: TextStyle(fontFamily: 'Manrope')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await PostService.instance.createPost(calorieCount: data['activityCalories'] as int);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shared to your friends!')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _buildPhoneLayout(Map<String, dynamic> data) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: ActivityRingWidget(
            stepsProgress: ((data['steps'] as num) / (data['stepGoal'] as num))
                .toDouble()
                .clamp(0.0, 1.0),
            activeProgress:
                ((data['activeMinutes'] as num) / (data['activeGoal'] as num))
                    .toDouble()
                    .clamp(0.0, 1.0),
            caloriesProgress:
                ((data['activityCalories'] as num) /
                        (data['calorieGoal'] as num))
                    .toDouble()
                    .clamp(0.0, 1.0),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: MetricCardsRowWidget(
            steps: (data['steps'] as num).toInt(),
            stepGoal: (data['stepGoal'] as num).toInt(),
            activeMinutes: (data['activeMinutes'] as num).toInt(),
            activeGoal: (data['activeGoal'] as num).toInt(),
            activityCalories: (data['activityCalories'] as num).toInt(),
            calorieGoal: (data['calorieGoal'] as num).toInt(),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletLayout(Map<String, dynamic> data) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: ActivityRingWidget(
              stepsProgress:
                  ((data['steps'] as num) / (data['stepGoal'] as num))
                      .toDouble()
                      .clamp(0.0, 1.0),
              activeProgress:
                  ((data['activeMinutes'] as num) / (data['activeGoal'] as num))
                      .toDouble()
                      .clamp(0.0, 1.0),
              caloriesProgress:
                  ((data['activityCalories'] as num) /
                          (data['calorieGoal'] as num))
                      .toDouble()
                      .clamp(0.0, 1.0),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 5,
            child: MetricCardsRowWidget(
              steps: (data['steps'] as num).toInt(),
              stepGoal: (data['stepGoal'] as num).toInt(),
              activeMinutes: (data['activeMinutes'] as num).toInt(),
              activeGoal: (data['activeGoal'] as num).toInt(),
              activityCalories: (data['activityCalories'] as num).toInt(),
              calorieGoal: (data['calorieGoal'] as num).toInt(),
              vertical: true,
            ),
          ),
        ],
      ),
    );
  }
}
