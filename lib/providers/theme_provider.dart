import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _themeModeKey = 'theme_mode';

/// Lưu lại lựa chọn theme Light/Dark/System của user. Gắn với thiết bị, không
/// gắn với tài khoản - key được cố tình để không scope, khác với các key
/// theo từng tài khoản của `StepTracker`.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Khôi phục lựa chọn đã lưu. Gọi một lần lúc app khởi động, trước frame
  /// đầu tiên phụ thuộc vào [themeMode] - cùng thời điểm với
  /// `AuthProvider.initialize()`.
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_themeModeKey);
    _themeMode = _parse(stored) ?? ThemeMode.system;
    notifyListeners();
  }

  /// Cập nhật và notify ngay lập tức để việc toggle có cảm giác tức thời -
  /// việc ghi persistence diễn ra sau đó mà không cần caller await. Cố tình
  /// không theo shape loading-flag-rồi-notify của `AuthProvider` (vốn dành
  /// cho network call); một thao tác ghi preference cục bộ không nên chặn UI.
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
    _persist(mode);
  }

  Future<void> _persist(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, _encode(mode));
  }

  static String _encode(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };

  static ThemeMode? _parse(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => null,
  };
}
