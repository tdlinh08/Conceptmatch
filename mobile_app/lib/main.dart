import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/studios_provider.dart';
import 'providers/favorites_provider.dart';
import 'screens/auth/auth_wrapper.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_background.dart';
import 'providers/bookings_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/owner_studios_provider.dart';
import 'providers/owner_bookings_provider.dart';
import 'providers/admin_provider.dart';
import 'providers/chat_provider.dart';
import 'core/app_navigator.dart';
import 'core/push/push_messaging.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushMessaging.init(); // Firebase chưa cấu hình -> tự tắt, app vẫn chạy
  runApp(const HanoiPhotoboothApp());
}

class HanoiPhotoboothApp extends StatelessWidget {
  const HanoiPhotoboothApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => StudiosProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => BookingsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
        ChangeNotifierProvider(create: (_) => OwnerStudiosProvider()),
        ChangeNotifierProvider(create: (_) => OwnerBookingsProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
      ],
      child: MaterialApp(
        title: 'Hanoi Photobooth',
        navigatorKey: appNavigatorKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        // Giao diện tiếng Việt cho các thành phần có sẵn (trước đây hiện tiếng Anh)
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          // Cỡ chữ hệ thống: vẫn tôn trọng người dùng phóng to chữ, nhưng giới hạn
          // tối đa 130% để các nút, thẻ, thanh điều hướng không bị tràn chữ.
          final mq = MediaQuery.of(context);
          final scaled = MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.3)),
            child: child ?? const SizedBox.shrink(),
          );
          // AnnotatedRegion: icon thanh trạng thái màu tối (vì nền app sáng),
          // áp dụng cho MỌI màn, kể cả màn không có AppBar như Home.
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemOverlay,
            child: Stack(
              children: [
                const AppBackground(),
                scaled,
              ],
            ),
          );
        },
        home: const AuthWrapper(),
      ),
    );
  }
}