import 'package:flutter/foundation.dart';

/// Phần Save toàn cục của Settings (Goals/Units/Notifications - không gồm
/// Profile, vốn tự quản lý với nút Save riêng của nó, và không gồm
/// Appearance, vốn đã lưu ngay lập tức qua [ThemeProvider] thay vì chờ Save)
/// có thay đổi chưa được lưu hay không.
///
/// Dùng singleton thay vì một instance phạm vi [ChangeNotifierProvider] vì
/// bên tiêu thụ (tab-tap handler của [AppNavigation]) và bên sở hữu
/// ([SettingsScreen]) là anh em ngang hàng trong widget tree, không phải
/// quan hệ cha/con - không có ancestor chung nào để cả hai chia sẻ một
/// `Provider` qua đó mà không phải thêm riêng một cái chỉ vì việc này.
class SettingsDirtyState extends ChangeNotifier {
  static SettingsDirtyState? _instance;
  static SettingsDirtyState get instance => _instance ??= SettingsDirtyState._();
  SettingsDirtyState._();

  bool _value = false;
  bool get value => _value;

  set value(bool v) {
    if (_value == v) return;
    _value = v;
    notifyListeners();
  }

  VoidCallback? _onDiscard;

  /// [SettingsScreen] đăng ký hàm này một lần (trong `initState`) để đưa
  /// trạng thái local của chính nó về lại snapshot đã load/lưu gần nhất khi
  /// người dùng xác nhận hủy bỏ thay đổi - class này chỉ theo dõi cờ boolean,
  /// không có quyền truy cập vào các giá trị field thực sự của Settings để
  /// tự reset chúng.
  void registerDiscardHandler(VoidCallback handler) => _onDiscard = handler;

  void unregisterDiscardHandler() => _onDiscard = null;

  /// Được [AppNavigation] gọi sau khi người dùng xác nhận hủy các thay đổi
  /// Settings chưa lưu trong hộp thoại cảnh báo rời tab.
  void discard() {
    _onDiscard?.call();
    value = false;
  }
}
