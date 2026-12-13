import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../theme/app_theme.dart';

/// KHÁCH VÃNG LAI (13/12/2026): chưa đăng nhập vẫn xem được Trang chủ, tìm kiếm,
/// chi tiết studio / bối cảnh, đánh giá. Chỉ khi bấm Đặt lịch, Lưu, Nhắn tin,
/// Tìm bằng ảnh, Thông báo... mới hỏi đăng nhập.
class LoginGate {
  LoginGate._();

  /// Tên route của các màn Đăng nhập / Đăng ký / Quên mật khẩu.
  /// Đăng nhập xong, AuthWrapper đóng các màn có tên này (người dùng ở lại đúng chỗ đang xem).
  static const String authRoute = 'auth';

  static bool isGuest(BuildContext context) =>
      context.read<AuthProvider>().status != AuthStatus.authenticated;

  /// Đã đăng nhập -> true. Chưa -> hiện bảng mời đăng nhập và trả về false
  /// (người dùng đăng nhập xong thì bấm lại thao tác vừa rồi).
  static Future<bool> require(
    BuildContext context, {
    String message = 'Đăng nhập để tiếp tục',
  }) async {
    if (!isGuest(context)) return true;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 480), // bản web: bảng không trải hết chiều ngang
      builder: (sheetContext) => _LoginPromptSheet(message: message),
    );
    return false;
  }

  static Future<void> openLogin(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute(
          settings: const RouteSettings(name: authRoute),
          builder: (_) => const LoginScreen(),
        ),
      );

  /// Mở Đăng ký NẰM TRÊN màn Đăng nhập: đăng ký xong quay về Đăng nhập (đã điền sẵn).
  static void openRegister(BuildContext context) {
    final nav = Navigator.of(context);
    nav.push(MaterialPageRoute(
      settings: const RouteSettings(name: authRoute),
      builder: (_) => const LoginScreen(),
    ));
    nav.push(MaterialPageRoute(
      settings: const RouteSettings(name: authRoute),
      builder: (_) => const RegisterScreen(),
    ));
  }
}

class _LoginPromptSheet extends StatelessWidget {
  final String message;
  const _LoginPromptSheet({required this.message});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: AppFonts.sheetTitle, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Tài khoản miễn phí giúp bạn đặt lịch, lưu studio yêu thích, nhắn tin với studio '
              'và tìm bối cảnh bằng hình ảnh.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.textBody),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                LoginGate.openLogin(context);
              },
              child: const Text('Đăng nhập'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
                LoginGate.openRegister(context);
              },
              child: const Text('Tạo tài khoản mới'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Khung thay cho các tab cần tài khoản (Đã lưu, Lịch hẹn, Cá nhân) khi chưa đăng nhập.
class GuestTabPlaceholder extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;

  const GuestTabPlaceholder({
    super.key,
    required this.title,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom; // chừa chỗ thanh điều hướng nổi
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 24),
          children: [
            Text(title, style: AppFonts.screenTitle),
            const SizedBox(height: 80),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: AppColors.surfacePink, shape: BoxShape.circle),
                child: Icon(icon, size: 32, color: AppColors.accentText),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textBody),
            ),
            const SizedBox(height: 24),
            // Nút gọn, nằm giữa (bản web không kéo dài hết màn hình)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () => LoginGate.openLogin(context),
                      child: const Text('Đăng nhập'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => LoginGate.openRegister(context),
                      child: const Text('Tạo tài khoản mới'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
