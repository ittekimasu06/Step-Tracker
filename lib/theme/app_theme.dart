import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Màu metric thương hiệu - cố tình giữ NGUYÊN ở cả light và dark; các màu
  // accent không đảo ngược, chỉ các màu neutral mới đảo.
  static const Color stepsGreen = Color(0xFF4CAF50);
  static const Color stepsGreenDim = Color(0xFF1B5E20);
  static const Color activeBlue = Color(0xFF2196F3);
  static const Color activeBlueDim = Color(0xFF0D47A1);
  static const Color caloriesPurple = Color(0xFF9C27B0);
  static const Color caloriesPurpleDim = Color(0xFF4A148C);
  static const Color totalOrange = Color(0xFFFF9800);

  // Màu hiển thị riêng cho 3 chỉ số vận động (bước/thời gian hoạt động/calo) - trên vòng
  // tròn tiến độ, thẻ chỉ số, biểu đồ theo giờ, thanh mục tiêu và bài đăng chia sẻ. Tách
  // riêng khỏi stepsGreen/activeBlue/caloriesPurple ở trên (vốn đồng thời là màu thương
  // hiệu dùng cho nút bấm, tab đang chọn, màn hình đăng nhập...) để đổi bộ màu hiển thị số
  // liệu mà không ảnh hưởng tới màu thương hiệu chung của app. Cố tình không dùng bộ
  // xanh lá/xanh dương/tím quen thuộc của các app sức khỏe phổ biến khác.
  static const Color stepsStat = Color(0xFFFF6B5B);
  static const Color activeTimeStat = Color(0xFF5C6BC0);
  static const Color caloriesStat = Color(0xFFF2A541);

  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color surfaceDark = Color(0xFF1A1A1A);
  static const Color surfaceVariantDark = Color(0xFF242424);
  static const Color surfaceElevatedDark = Color(0xFF2C2C2C);

  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariantLight = Color(0xFFECECEC);
  static const Color surfaceElevatedLight = Color(0xFFFFFFFF);

  // Danger/error - KHÔNG phải đảo ngược cơ học từ giá trị dark (CF6679 là
  // một màu có hue được tinh chỉnh để tương phản với màu gần đen, không phải
  // màu xám neutral) - đây là quy ước error của light-theme trong Material.
  static const Color _errorDark = Color(0xFFCF6679);
  static const Color _errorLight = Color(0xFFB3261E);

  /// Body text sáng, kém một bậc so với `colorScheme.onSurface`. Không có
  /// role Material nào sẵn có khớp với tông màu này - trước đây là `0xFFCCCCCC`.
  static Color textBright(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFCCCCCC)
          : const Color(0xFF404040);

  /// Text muted/secondary - màu xám "description" phổ biến nhất. Trước đây là `0xFF888888`.
  static Color textSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF888888)
          : const Color(0xFF6B6B6B);

  /// Màu icon/label mờ, kém hơn một bậc so với [textSecondary]. Trước đây là `0xFF666666`.
  static Color textMuted(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF666666)
          : const Color(0xFF9A9A9A);

  /// Màu icon cho trạng thái disabled/empty-state, nhấn mạnh ít nhất. Trước đây là `0xFF444444`.
  static Color textDisabled(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF444444)
          : const Color(0xFFBDBDBD);

  /// Một overlay white-alpha (border/fill tinh tế) hiển thị đúng trên surface
  /// tối nhưng biến mất (white-on-white) trên surface sáng. Chuyển sang
  /// overlay black-alpha ở light mode để cùng một hiệu ứng thị giác vẫn giữ
  /// được khi đổi theme.
  static Color overlay(BuildContext context, int alpha) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withAlpha(alpha)
          : Colors.black.withAlpha(alpha);

  static ThemeData get darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: stepsGreen,
      onPrimary: Colors.white,
      primaryContainer: stepsGreenDim,
      onPrimaryContainer: Color(0xFFE8F5E9),
      secondary: activeBlue,
      onSecondary: Colors.white,
      secondaryContainer: activeBlueDim,
      onSecondaryContainer: Color(0xFFE3F2FD),
      tertiary: caloriesPurple,
      onTertiary: Colors.white,
      tertiaryContainer: caloriesPurpleDim,
      onTertiaryContainer: Color(0xFFF3E5F5),
      surface: surfaceDark,
      onSurface: Color(0xFFE6E6E6),
      surfaceContainerHighest: surfaceVariantDark,
      onSurfaceVariant: Color(0xFFAAAAAA),
      error: _errorDark,
      onError: Colors.white,
      outline: Color(0xFF3A3A3A),
      outlineVariant: Color(0xFF2A2A2A),
    ),
    scaffoldBackgroundColor: backgroundDark,
    textTheme: GoogleFonts.manropeTextTheme(
      const TextTheme(
        displayLarge: TextStyle(color: Color(0xFFE6E6E6)),
        displayMedium: TextStyle(color: Color(0xFFE6E6E6)),
        displaySmall: TextStyle(color: Color(0xFFE6E6E6)),
        headlineLarge: TextStyle(color: Color(0xFFE6E6E6)),
        headlineMedium: TextStyle(color: Color(0xFFE6E6E6)),
        headlineSmall: TextStyle(color: Color(0xFFE6E6E6)),
        titleLarge: TextStyle(color: Color(0xFFE6E6E6)),
        titleMedium: TextStyle(color: Color(0xFFE6E6E6)),
        titleSmall: TextStyle(color: Color(0xFFE6E6E6)),
        bodyLarge: TextStyle(color: Color(0xFFE6E6E6)),
        bodyMedium: TextStyle(color: Color(0xFFCCCCCC)),
        bodySmall: TextStyle(color: Color(0xFFAAAAAA)),
        labelLarge: TextStyle(color: Color(0xFFE6E6E6)),
        labelMedium: TextStyle(color: Color(0xFFCCCCCC)),
        labelSmall: TextStyle(color: Color(0xFFAAAAAA)),
      ),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: Color(0xFFE6E6E6)),
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Color(0xFFE6E6E6),
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceDark,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF2A2A2A),
      thickness: 1,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return stepsGreen;
        return const Color(0xFF666666);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return stepsGreen.withAlpha(77);
        }
        return const Color(0xFF333333);
      }),
    ),
  );

  static ThemeData get lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: stepsGreen,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFC8E6C9),
      onPrimaryContainer: Color(0xFF1B5E20),
      secondary: activeBlue,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFBBDEFB),
      onSecondaryContainer: Color(0xFF0D47A1),
      tertiary: caloriesPurple,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFE1BEE7),
      onTertiaryContainer: Color(0xFF4A148C),
      surface: surfaceLight,
      onSurface: Color(0xFF1A1A1A),
      surfaceContainerHighest: surfaceVariantLight,
      onSurfaceVariant: Color(0xFF616161),
      error: _errorLight,
      onError: Colors.white,
      outline: Color(0xFFBDBDBD),
      outlineVariant: Color(0xFFE0E0E0),
    ),
    scaffoldBackgroundColor: backgroundLight,
    textTheme: GoogleFonts.manropeTextTheme(
      const TextTheme(
        displayLarge: TextStyle(color: Color(0xFF1A1A1A)),
        displayMedium: TextStyle(color: Color(0xFF1A1A1A)),
        displaySmall: TextStyle(color: Color(0xFF1A1A1A)),
        headlineLarge: TextStyle(color: Color(0xFF1A1A1A)),
        headlineMedium: TextStyle(color: Color(0xFF1A1A1A)),
        headlineSmall: TextStyle(color: Color(0xFF1A1A1A)),
        titleLarge: TextStyle(color: Color(0xFF1A1A1A)),
        titleMedium: TextStyle(color: Color(0xFF1A1A1A)),
        titleSmall: TextStyle(color: Color(0xFF1A1A1A)),
        bodyLarge: TextStyle(color: Color(0xFF1A1A1A)),
        bodyMedium: TextStyle(color: Color(0xFF404040)),
        bodySmall: TextStyle(color: Color(0xFF616161)),
        labelLarge: TextStyle(color: Color(0xFF1A1A1A)),
        labelMedium: TextStyle(color: Color(0xFF404040)),
        labelSmall: TextStyle(color: Color(0xFF616161)),
      ),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: Color(0xFF1A1A1A)),
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Color(0xFF1A1A1A),
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE0E0E0),
      thickness: 1,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return stepsGreen;
        return const Color(0xFFBDBDBD);
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return stepsGreen.withAlpha(77);
        }
        return const Color(0xFFE0E0E0);
      }),
    ),
  );
}
