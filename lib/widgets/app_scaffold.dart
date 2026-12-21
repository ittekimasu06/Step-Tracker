import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import './app_navigation.dart';

class AppScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const AppScaffold({required this.navigationShell, super.key});

  @override
  Widget build(BuildContext context) {
    // Giới hạn chiều rộng của body giờ nằm ở từng màn hình riêng (sliver
    // header của mỗi màn hình vẫn tràn viền; các sliver nội dung mới là phần
    // bị giới hạn - xem ví dụ ActivityDashboardScreen._buildContentSlivers),
    // nên body ở đây không bị ràng buộc. Thanh nav có giới hạn hẹp hơn của
    // riêng nó - chỉ áp dụng cho web, tự nhiên responsive vì nó không có tác
    // dụng gì khi dưới maxWidth của chính nó.
    final innerNavBar = AppNavigation(navigationShell: navigationShell);
    Widget navBar = innerNavBar;
    if (kIsWeb) {
      // Container riêng của AppNavigation không có chiều rộng tường minh - nó
      // chỉ lấp đầy bất cứ gì được cấp vì Scaffold thường cấp cho
      // bottomNavigationBar các ràng buộc chiều rộng *tight* (đúng bằng
      // chiều rộng màn hình). Một Row/Center đơn thuần ở đây lại cấp ràng
      // buộc *loose*, khiến nó chỉ co lại bằng kích thước nội dung của
      // chính nó. SizedBox này áp lại một chiều rộng tight, giới hạn ở 760,
      // để nó lấp đầy tới giới hạn đó và co lại rõ rệt khi viewport hẹp hơn.
      //
      // Cố ý dùng size của MediaQuery, không dùng constraints của
      // LayoutBuilder ở đây - Scaffold cấp cho slot bottomNavigationBar một
      // chiều rộng tối đa *không giới hạn* (đã xác nhận bằng chính lỗi này:
      // mọi chiều rộng đều bị clamp thẳng về 760 bất kể viewport thực tế hẹp
      // hơn, gây cắt xén), nên constraints.maxWidth của LayoutBuilder không
      // phải chiều rộng viewport thực.
      final viewportWidth = MediaQuery.of(context).size.width;
      final width = viewportWidth > 760 ? 760.0 : viewportWidth;
      navBar = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [SizedBox(width: width, child: innerNavBar)],
      );
    }
    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: navBar,
    );
  }
}
