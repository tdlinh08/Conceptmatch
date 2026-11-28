import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Nền chung của toàn app: một màu trắng ngà phẳng (28/11/2026).
///
/// Bản cũ có 2 quầng sáng hồng/tím. Hướng thiết kế mới để ẢNH là thứ nổi bật nhất,
/// nên nền giữ trung tính, không thêm hoạ tiết.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(color: AppColors.background, child: SizedBox.expand());
  }
}
