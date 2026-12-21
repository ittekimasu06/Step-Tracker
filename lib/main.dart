import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';
import 'package:provider/provider.dart';

import '../core/app_export.dart';
import '../services/background_step_service.dart';
import '../widgets/custom_error_widget.dart';
import './providers/auth_provider.dart';
import './providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Chỉ là cấu hình - không đụng tới permission hay khởi chạy gì cả
  // (xem doc của background_step_service.dart), nên an toàn khi gọi sớm.
  await initializeStepTrackingService();

  final authProvider = AuthProvider();
  final themeProvider = ThemeProvider();
  // Khôi phục session/theme đã lưu trước đó trước frame đầu tiên, để redirect
  // ban đầu của router và theme đang dùng đã đúng ngay từ đầu. Đây là hai
  // I/O độc lập (secure storage vs. SharedPreferences), nên chạy song song
  // thay vì tuần tự.
  await Future.wait([authProvider.initialize(), themeProvider.initialize()]);
  final router = buildAppRouter(authProvider);

  bool hasShownError = false;

  // Xử lý lỗi tùy chỉnh - KHÔNG XÓA
  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (!hasShownError) {
      hasShownError = true;

      // Reset flag sau vài giây để cho phép hiện error widget ở các screen mới
      Future.delayed(Duration(seconds: 5), () {
        hasShownError = false;
      });

      return CustomErrorWidget(errorDetails: details);
    }
    return SizedBox.shrink();
  };

  // Khóa hướng màn hình - KHÔNG XÓA
  Future.wait([
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  ]).then((value) {
    GoRouter.optionURLReflectsImperativeAPIs = true;
    runApp(
      MyApp(
        authProvider: authProvider,
        themeProvider: themeProvider,
        router: router,
      ),
    );
  });
}

class MyApp extends StatelessWidget {
  const MyApp({
    required this.authProvider,
    required this.themeProvider,
    required this.router,
    super.key,
  });

  final AuthProvider authProvider;
  final ThemeProvider themeProvider;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider.value(value: themeProvider),
        ],
        child: Sizer(
          builder: (context, orientation, screenType) {
            // `context` này là descendant của MultiProvider ở trên -
            // còn tham số `context` của MyApp.build bên ngoài thì KHÔNG phải,
            // nếu dùng context đó để đọc ThemeProvider sẽ ném
            // ProviderNotFoundException lúc runtime.
            final themeMode = context.watch<ThemeProvider>().themeMode;
            return MaterialApp.router(
              title: 'steptrack',
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeMode,

              builder: (context, child) {
                return MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(1.0)),
                  child: child!,
                );
              },

              debugShowCheckedModeBanner: false,
              routerConfig: router,
            );
          },
        ),
    );
  }
}
