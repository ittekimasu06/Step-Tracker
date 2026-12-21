import 'dart:async';

import 'api_client.dart';

class UserProfile {
  final String id;
  final String email;
  final String? username;
  final String fullName;
  final String? description;
  // Null hoặc 'default' đều có nghĩa là avatar dạng gradient-chữ cái đầu -
  // xem doc của UserProfile.avatarId ở backend để biết lý do 'default' tồn
  // tại như một sentinel tường minh, khác với null.
  final String? avatarId;
  final int? age;
  final double? weightKg;
  final double? heightCm;
  final String? gender;
  final bool profileCompleted;
  final int? stepGoal;
  final int? activeMinutesGoal;
  final int? calorieGoal;

  UserProfile({
    required this.id,
    required this.email,
    this.username,
    required this.fullName,
    this.description,
    this.avatarId,
    this.age,
    this.weightKg,
    this.heightCm,
    this.gender,
    required this.profileCompleted,
    this.stepGoal,
    this.activeMinutesGoal,
    this.calorieGoal,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String?,
      fullName: json['fullName'] as String? ?? '',
      description: json['description'] as String?,
      avatarId: json['avatarId'] as String?,
      age: json['age'] as int?,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      heightCm: (json['heightCm'] as num?)?.toDouble(),
      gender: json['gender'] as String?,
      profileCompleted: json['profileCompleted'] as bool? ?? false,
      stepGoal: json['stepGoal'] as int?,
      activeMinutesGoal: json['activeMinutesGoal'] as int?,
      calorieGoal: json['calorieGoal'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'fullName': fullName,
      'description': description,
      'avatarId': avatarId,
      'age': age,
      'weightKg': weightKg,
      'heightCm': heightCm,
      'gender': gender,
      'profileCompleted': profileCompleted,
      'stepGoal': stepGoal,
      'activeMinutesGoal': activeMinutesGoal,
      'calorieGoal': calorieGoal,
    };
  }

  UserProfile copyWith({
    String? username,
    String? fullName,
    String? description,
    String? avatarId,
    int? age,
    double? weightKg,
    double? heightCm,
    String? gender,
    bool? profileCompleted,
    int? stepGoal,
    int? activeMinutesGoal,
    int? calorieGoal,
  }) {
    return UserProfile(
      id: id,
      email: email,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      description: description ?? this.description,
      avatarId: avatarId ?? this.avatarId,
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      gender: gender ?? this.gender,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      stepGoal: stepGoal ?? this.stepGoal,
      activeMinutesGoal: activeMinutesGoal ?? this.activeMinutesGoal,
      calorieGoal: calorieGoal ?? this.calorieGoal,
    );
  }
}

class ProfileService {
  static ProfileService? _instance;
  static ProfileService get instance => _instance ??= ProfileService._();
  ProfileService._();

  final _api = ApiClient.instance;
  final _updatesController = StreamController<UserProfile>.broadcast();

  /// Phát sự kiện mỗi khi [saveProfile] thành công, để các screen cache
  /// profile (ví dụ dashboard, cho goals) có thể đồng bộ với screen chỉnh sửa
  /// nó (ví dụ Settings) mà không cần fetch lại mỗi lần vào. Cần thiết vì
  /// `StatefulShellRoute.indexedStack` giữ State của mọi tab sống xuyên suốt
  /// khi chuyển tab - một lần fetch trong `initState` sẽ không bao giờ chạy
  /// lại chỉ vì quay lại tab đó, nên nếu không có cơ chế này sẽ hiển thị
  /// profile cũ cho đến khi app được khởi động lại hoàn toàn.
  Stream<UserProfile> get profileUpdates => _updatesController.stream;

  /// [token], nếu được truyền, sẽ ghim request này vào đúng tài khoản đó
  /// thay vì tài khoản đang đăng nhập hiện tại - xem [StepTracker].
  Future<UserProfile?> fetchProfile({String? token}) async {
    try {
      final data = await _api.get('/profile', token: token);
      return UserProfile.fromJson(data);
    } on ApiException {
      return null;
    }
  }

  /// Lưu hoặc cập nhật profile của user. Rethrow [ApiException] (khác với
  /// hầu hết service ở đây) thay vì gộp thành bool - việc trùng username
  /// mang một message thực sự hữu ích cho user (xem body `message` khi 400
  /// của [ProfileController]), đáng hiển thị nguyên văn thay vì lỗi chung chung.
  Future<void> saveProfile(UserProfile profile) async {
    await _api.put('/profile', data: profile.toJson());
    if (!_updatesController.isClosed) {
      _updatesController.add(profile);
    }
  }

  Future<bool> isProfileCompleted() async {
    final profile = await fetchProfile();
    return profile?.profileCompleted ?? false;
  }

  /// Xác định user vừa đăng nhập có nên được điều hướng thẳng tới dashboard
  /// thay vì profile-setup hay không. Fail open (trả về true, tức bỏ qua
  /// profile-setup) nếu không fetch được profile - một trục trặc mạng ngay
  /// sau khi đăng nhập ít gây khó chịu hơn nhiều so với việc bắt nhầm một
  /// user cũ đã hoàn tất profile quay lại màn hình profile-setup.
  Future<bool> shouldSkipProfileSetup() async {
    try {
      final data = await _api.get('/profile');
      return UserProfile.fromJson(data).profileCompleted;
    } on ApiException {
      return true;
    }
  }
}
