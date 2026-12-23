/// Các mục tiêu mặc định hiển thị cho đến khi người dùng tự đặt mục tiêu
/// riêng, và ngưỡng nhịp độ để tính một phút là "active". Xem
/// [ProfileService]/`UserProfile` để biết mục tiêu riêng của người dùng ghi
/// đè các giá trị này như thế nào.
const int kDefaultStepGoal = 6000;
const int kDefaultActiveMinutesGoal = 90;
const int kDefaultCalorieGoal = 500;

/// Một thời điểm được tính là "active" nếu số bước đi trong
/// [kActiveWindowSeconds] gần nhất vượt qua nhịp độ này - tức là mốc này thể
/// hiện một thanh nhịp độ **60 bước/phút**, được đánh giá theo kiểu cửa sổ
/// trượt (xem [StepTracker]) chứ không phải một phút cố định canh theo đồng
/// hồ. Ban đầu là 100 bước/phút (ngưỡng Tudor-Locke thường được trích dẫn
/// cho mức đi bộ cường độ trung bình), nhưng test trên thiết bị thật cho
/// thấy đó là mức phi thực tế nếu dùng làm gate kiểu được-ăn-cả-ngã-về-không
/// cho cả một cửa sổ: ngay cả một đợt đi bộ nhanh, gần như liên tục (đo được
/// ~104 bước/phút ở đoạn tốt nhất) cũng hiếm khi duy trì được mức đó mà
/// không có một khoảng dừng ngắn (băng qua cửa, nhìn điện thoại) làm cả cửa
/// sổ tụt về 0 - không có khái niệm ghi nhận một phần với các bucket cố
/// định. 60 bước/phút ghi nhận thoải mái cho việc đi bộ bình thường có xen
/// vài khoảng dừng nhỏ, trong khi vẫn lọc bỏ được việc đứng yên/cựa quậy vặt.
///
/// Đây là một ngưỡng **tính theo mỗi [kActiveWindowSeconds]**, không phải
/// một con số tuyệt đối cố định - nếu độ rộng cửa sổ thay đổi thì phải giữ
/// ngưỡng này tỉ lệ theo (ngưỡng = số giây của cửa sổ, vì thanh nhịp độ là
/// đúng 1 bước/giây = 60 bước/phút). Từng có một giai đoạn giá trị này bị để
/// sai thành 15 trong khi cửa sổ đã là 30s (chỉ còn 30 bước/phút, thấp hơn
/// phân nửa so với mức thiết kế) - đã sửa lại thành 30 cho khớp.
const int kActiveMinuteStepThreshold = 30;

/// Độ rộng của cửa sổ trượt mà [StepTracker] dùng để đánh giá nhịp độ.
///
/// Ban đầu là 60s, nghĩa là một đợt đi bộ thực sự liên tục phải duy trì
/// [kActiveMinuteStepThreshold] bước trong trọn 60 giây *trước cả khi cửa sổ
/// kịp đầy lên một lần* - đã xác nhận qua log trên thiết bị thật rằng riêng
/// "cold start" này đã mất khoảng 37 giây đi bộ thật, liên tục trước khi
/// khoảnh khắc đầu tiên được tính là active, ghi nhận 0 cho toàn bộ giai
/// đoạn khởi động đó bất kể sau đó đi bộ tiếp bao lâu. Việc đi bộ thực tế
/// hàng ngày phần lớn là các đợt ngắn (vài bước sang phòng khác, v.v.) không
/// bao giờ duy trì liên tục 37 giây, nên với cửa sổ 60s, hầu hết các lượt đi
/// bộ bình thường được ghi nhận bằng 0 hoàn toàn, chứ không chỉ "ít hơn một
/// chút so với kỳ vọng" - đã xác nhận bằng việc Samsung Health ghi nhận 2
/// phút active cho một ngày mà app này ghi nhận 0. Rút ngắn xuống 20s (với
/// [kActiveMinuteStepThreshold] cũng được thu nhỏ đồng bộ xuống 20, giữ
/// nguyên cùng thanh nhịp độ 60 bước/phút), giúp giảm cold-start xuống còn
/// khoảng 12-13s và đã xác nhận trên thiết bị thật là ghi nhận nhanh hơn rõ
/// rệt với các đợt đi bộ ngắn.
///
/// Sau đó thử ở mức 10s (ngưỡng thu nhỏ còn 10) để kéo cold-start xuống thấp
/// hơn nữa, nhưng việc này phản tác dụng: log thu được trên chính chiếc điện
/// thoại này (trong lúc test cửa sổ 20s) đã cho thấy việc gửi event của bản
/// thân cảm biến có các khoảng gap định kỳ từ 5-17 giây *ngay cả khi đang đi
/// bộ thật liên tục* - nhiều khả năng do batching/tiết kiệm pin ở tầng OS,
/// không phải do người dùng dừng lại. Cửa sổ 20s bắc cầu thoải mái qua một
/// gap 17s (17 < 20), nhưng cửa sổ 10s thì không (17 > 10) - các mẫu cũ hết
/// hạn hoàn toàn trước khi lô event tiếp theo đến, nên tổng số bước trong
/// cửa sổ cứ liên tục bị reset về gần 0 và gần như không bao giờ đạt ngưỡng.
/// Đã xác nhận qua báo cáo của người dùng về việc ghi nhận 0 thời gian active
/// sau 3 phút đi bộ thật liên tục dưới cửa sổ 10s - không phải lỗi logic, chỉ
/// đơn giản là cửa sổ ngắn hơn khoảng gap gửi dữ liệu tự nhiên của chính
/// thiết bị này.
///
/// Chốt lại ở mức 30s - bắc cầu thoải mái, có biên độ dư, qua các gap gửi dữ
/// liệu 5-17s đã quan sát được. [kActiveMinuteStepThreshold] đúng ra phải là
/// 30 (bằng đúng số giây của cửa sổ) để giữ nguyên thanh nhịp độ 60 bước/phút,
/// nhưng có một giai đoạn bị để nhầm thành 15 (= 30 bước/phút) - với giá trị
/// sai đó, cold-start đo được trên thiết bị thật là ~6-7s ở nhịp độ bình
/// thường. Sau khi sửa về đúng 30, cold-start thực tế sẽ dài hơn đáng kể (gần
/// bằng cả độ rộng cửa sổ, ~30s ở nhịp độ liên tục) - tương tự vấn đề từng gặp
/// ở cửa sổ 60s/ngưỡng 60 ban đầu, chỉ nhẹ hơn một nửa. Giá trị 30 chưa được
/// xác nhận lại trên thiết bị thật sau khi sửa - nên kiểm tra bằng đúng kiểu
/// log timestamp đã dùng để chẩn đoán các lần trước, và cân nhắc rút ngắn
/// [kActiveWindowSeconds] (giữ ngưỡng tỉ lệ theo) nếu cold-start 30s bị đánh
/// giá là quá chậm cho việc dùng thực tế.
const int kActiveWindowSeconds = 30;

/// Số ngày gần nhất (tính cả hôm nay) mà backend giữ lại dữ liệu chi tiết
/// bước/phút active theo giờ - các dòng `hourly_steps` cũ hơn bị dọn
/// (purge) hàng ngày (xem `StepService.purgeOldHourlyData` ở backend). Khớp
/// với cửa sổ gần nhất của dải tuần (weekly strip), nên "dữ liệu theo giờ có
/// sẵn xa tới đâu" và "dải tuần hiển thị xa tới đâu" là cùng một con số. Nếu
/// cửa sổ của bên nào thay đổi thì phải đồng bộ lại giá trị này với mốc cắt
/// `LocalDate.now().minusDays(6)` ở backend.
const int kHourlyRetentionDays = 7;

/// Các ước lượng calo/quãng đường thuần túy, không giữ trạng thái (stateless),
/// suy ra từ số bước và (nếu có) cân nặng/chiều cao trong profile người
/// dùng. Đây là các xấp xỉ kiểu fitness-app ở mức độ chuẩn, không đạt chuẩn
/// y khoa - mục đích là để dashboard hiển thị một con số thực tế, hợp lý
/// thay vì một con số giả (mock), chứ không nhằm chính xác về mặt lâm sàng.
class ActivityEstimator {
  static const double _defaultHeightCm = 170;
  static const double _defaultWeightKg = 68;
  static const int _defaultAge = 30;

  /// Độ dài sải chân xấp xỉ ~41.5% chiều cao - một công thức ước lượng
  /// thường được trích dẫn.
  static double strideLengthMeters(double? heightCm) =>
      (heightCm ?? _defaultHeightCm) * 0.415 / 100;

  static double distanceKm(int steps, double? heightCm) =>
      steps * strideLengthMeters(heightCm) / 1000;

  /// MET (metabolic equivalent) cho một tốc độ đi bộ xấp xỉ, dựa trên công
  /// thức chuẩn `calories = MET x weight(kg) x hours` (theo định nghĩa, 1
  /// MET = 1 kcal/kg/giờ). Các khoảng (bands) là quy đổi chính xác sang km/h
  /// từ một bảng mph/MET thường được trích dẫn (2.0/3.0/3.5/4.0 mph ->
  /// 3.0/3.5/4.3/5.0 MET); mức nền 2.8 MET dưới 3.2 km/h khớp với các giá trị
  /// chuẩn trong compendium cho đi bộ chậm/thong thả.
  static double _metForSpeedKmh(double speedKmh) {
    if (speedKmh < 3.2) return 2.8;
    if (speedKmh < 4.8) return 3.0;
    if (speedKmh < 5.6) return 3.5;
    if (speedKmh < 6.4) return 4.3;
    return 5.0;
  }

  /// Calo hoạt động (lượng đốt thêm từ việc đi bộ, cộng thêm vào mức trao đổi
  /// chất khi nghỉ - xem [bmr]) tính qua MET, thay thế cho một hằng số cố
  /// định trên mỗi bước bằng một giá trị thay đổi theo tốc độ đi bộ thực tế -
  /// suy ra hoàn toàn từ dữ liệu đã được theo dõi sẵn (số bước, số phút
  /// active, chiều cao/cân nặng trong profile), không cần GPS hay cảm biến
  /// thêm.
  ///
  /// Tốc độ được ước lượng từ nhịp độ = steps / activeMinutes - số bước trên
  /// mỗi phút đi bộ *đã được ghi nhận, duy trì* (xem ngưỡng nhịp độ active
  /// minute của [StepTracker]), không phải tổng số bước cả ngày - được quy
  /// đổi sang km/h qua [strideLengthMeters]. Gọi hàm này theo từng giờ rồi
  /// cộng lại, không gọi một lần trên tổng cả ngày: trộn lẫn các bước lẻ
  /// tẻ/ngẫu nhiên trong ngày vào nhịp độ của một đợt vận động liên tục không
  /// liên quan có thể suy ra một tốc độ vô lý cho đợt đó. Các bước nằm ngoài
  /// bất kỳ đợt được ghi nhận nào cuối cùng đều đóng góp ~0 calo hoạt động
  /// thêm dù theo cách nào - không phải vì mức trao đổi chất khi nghỉ đã bao
  /// gồm chúng (theo định nghĩa thì không), mà vì không có cách đáng tin cậy
  /// nào để tính giá trị cho các chuyển động lẻ tẻ/ngẫu nhiên khi không có dữ
  /// liệu thời gian theo từng bước mà app này không lưu lại; đóng góp thực
  /// của chúng thường nhỏ, nên việc xấp xỉ về 0 là một quyết định kỹ thuật
  /// thực dụng, không phải một tuyên bố y khoa.
  ///
  /// Trả về 0 nếu [activeMinutes] bằng 0 - không có đợt vận động duy trì nào
  /// để suy ra tốc độ (và tránh được phép chia cho 0). Tốc độ được clamp về
  /// một khoảng đi bộ hợp lý trước khi tra MET, như một lớp chặn phòng khi có
  /// một tốc độ phi lý do edge case làm tròn/ranh giới sync.
  static double activityCalories({
    required int steps,
    required int activeMinutes,
    double? weightKg,
    double? heightCm,
  }) {
    if (activeMinutes <= 0) return 0;
    final cadence = steps / activeMinutes;
    final speedKmh = (cadence * strideLengthMeters(heightCm) * 60 / 1000)
        .clamp(2.0, 8.0);
    final met = _metForSpeedKmh(speedKmh);
    return met * (weightKg ?? _defaultWeightKg) * (activeMinutes / 60);
  }

  /// Lượng calo đốt khi nghỉ/trao đổi chất cơ bản (basal) cho cả ngày (công
  /// thức Mifflin-St Jeor) - lượng cơ thể đốt chỉ để hoạt động sống (nhịp
  /// tim, hô hấp, thân nhiệt) với 0 vận động, suốt 24h. Đây là phần chiếm
  /// phần lớn trong "tổng calo đã đốt" mà hầu hết các fitness app hiển thị -
  /// [calories] ở trên chỉ là lượng đốt *thêm* từ việc đi bộ, thường chỉ
  /// chiếm một phần nhỏ so với con số này.
  ///
  /// `gender` theo đúng các tùy chọn profile riêng của app này
  /// ('Male'/'Female'/'Non-binary'/'Prefer not to say') - chỉ 'Male' và
  /// 'Female' có một độ lệch (offset) khác biệt về mặt sinh học trong công
  /// thức, nên mọi giá trị khác (kể cả khi chưa đặt) dùng giá trị trung bình
  /// của hai offset đó thay vì âm thầm mặc định theo một trong hai.
  static double bmr({double? weightKg, double? heightCm, int? age, String? gender}) {
    final base = 10 * (weightKg ?? _defaultWeightKg) +
        6.25 * (heightCm ?? _defaultHeightCm) -
        5 * (age ?? _defaultAge);
    switch (gender) {
      case 'Male':
        return base + 5;
      case 'Female':
        return base - 161;
      default:
        return base - 78; // trung bình của offset nam (+5) và nữ (-161)
    }
  }

  /// Bao nhiêu phần của [bmr] cả ngày được tính là "đã đốt tới giờ": truyền
  /// 1.0 cho bất kỳ ngày nào đã trôi qua hoàn toàn (toàn bộ 24h đốt khi nghỉ
  /// đã xảy ra, dù đang nhìn lại từ lúc nào), hoặc [elapsedDayFraction] của
  /// [now] cho ngày hiện đang diễn ra, để tổng calo khi nghỉ chỉ phản ánh
  /// đúng phần ngày đã trôi qua thay vì cả những calo chưa kịp đốt.
  static double restingCalories(double fullDayBmr, double elapsedDayFraction) =>
      fullDayBmr * elapsedDayFraction.clamp(0.0, 1.0);

  /// Tỉ lệ thời gian đã trôi qua của ngày lịch mà [now] rơi vào: 0.0 lúc nửa
  /// đêm, tiến gần 1.0 ngay trước nửa đêm kế tiếp. Nhận [now] như một tham
  /// số thay vì tự đọc `DateTime.now()` bên trong, để giữ class này thuần
  /// túy/stateless và có thể test được giống các method khác của nó.
  static double elapsedDayFraction(DateTime now) =>
      (now.hour * 3600 + now.minute * 60 + now.second) / 86400;

  /// Cộng [activityCalories] theo từng giờ trên mọi giờ xuất hiện ở một
  /// trong hai map, thay vì gọi một lần trên tổng cả ngày - trộn lẫn các
  /// bước lẻ tẻ/ngẫu nhiên trong ngày vào nhịp độ của một đợt vận động liên
  /// tục không liên quan có thể suy ra một tốc độ vô lý cho đợt đó (xem doc
  /// của [activityCalories]). Được dùng chung bởi phần hiển thị calo trên
  /// dashboard và các lần kiểm tra ngưỡng mục tiêu của background service
  /// (xem [GoalNotificationsService]), để cả hai luôn thống nhất cùng một
  /// con số "calo tới giờ hôm nay".
  static int sumHourlyActivityCalories(
    Map<int, int> steps,
    Map<int, int> activeMinutes, {
    double? weightKg,
    double? heightCm,
  }) {
    var total = 0.0;
    final hours = <int>{...steps.keys, ...activeMinutes.keys};
    for (final h in hours) {
      total += activityCalories(
        steps: steps[h] ?? 0,
        activeMinutes: activeMinutes[h] ?? 0,
        weightKg: weightKg,
        heightCm: heightCm,
      );
    }
    return total.round();
  }
}
