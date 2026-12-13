import 'package:flutter/widgets.dart';

/// Khoá điều hướng toàn app (gắn vào MaterialApp.navigatorKey).
/// Dùng để mở màn hình khi người dùng bấm thông báo đẩy — lúc đó không có
/// BuildContext của màn hình nào cả.
final appNavigatorKey = GlobalKey<NavigatorState>();
