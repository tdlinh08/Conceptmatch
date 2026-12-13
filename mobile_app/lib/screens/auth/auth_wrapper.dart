import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/realtime_client.dart';
import '../../core/push/push_messaging.dart';
import '../../core/app_navigator.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../core/auth/login_gate.dart';
import '../main/main_shell.dart';
import '../owner/owner_shell.dart';
import '../admin/admin_shell.dart';
import '../chat/conversations_screen.dart';
import '../notifications/notifications_screen.dart';
import '../../core/widgets/in_app_banner.dart';
import '../../models/notification_model.dart';
import '../../models/chat_models.dart';
import '../chat/chat_screen.dart';
import '../bookings/booking_detail_screen.dart';
import '../owner/owner_booking_detail_screen.dart';

/// Widget gốc quyết định hiển thị màn hình nào dựa theo trạng thái đăng nhập.
/// Đặt làm `home` của MaterialApp thay vì chỉ định thẳng LoginScreen, để tự
/// động chuyển màn hình khi AuthProvider.status đổi (không cần Navigator thủ
/// công ở LoginScreen sau khi đăng nhập thành công).
///
/// Đồng thời mở / đóng kết nối real-time (chat + thông báo) theo phiên đăng nhập.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> with WidgetsBindingObserver {
  /// id người dùng đang có kết nối real-time (null = chưa đăng nhập / admin).
  String? _realtimeUserId;

  /// Trạng thái lần dựng trước: chuyển từ "chưa đăng nhập" sang "đã đăng nhập" thì
  /// đóng các màn Đăng nhập / Đăng ký đang mở (khách vãng lai đăng nhập giữa chừng).
  AuthStatus? _lastStatus;

  // Banner trong app khi có tin nhắn / thông báo mới lúc app đang mở (13/12/2026)
  StreamSubscription<Map<String, dynamic>>? _messageBannerSub;
  StreamSubscription<Map<String, dynamic>>? _notificationBannerSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Kiểm tra token đã lưu sẵn ngay khi app khởi động (giữ đăng nhập qua
    // các lần mở app, không bắt đăng nhập lại mỗi lần).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().checkAuthStatus();
    });
  }

  @override
  void dispose() {
    _stopBanners();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Mở lại app sau khi để nền: kết nối socket có thể đã đứt -> nối lại.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _realtimeUserId != null &&
        !RealtimeClient().connected.value) {
      RealtimeClient().connect();
    }
  }

  /// Khách và chủ studio có chat + thông báo real-time; admin không cần.
  void _syncRealtime(AuthProvider auth) {
    final user = auth.status == AuthStatus.authenticated ? auth.currentUser : null;
    final id = (user == null || user.role == 'admin') ? null : user.id;
    if (id == _realtimeUserId) return;
    _realtimeUserId = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chat = context.read<ChatProvider>();
      if (id == null) {
        _stopBanners();
        RealtimeClient().disconnect();
        chat.reset();
      } else {
        RealtimeClient().connect();
        chat.start(id);
        _startBanners(isOwner: user!.role == 'studio_owner');
        // Thông báo đẩy: gửi token của máy lên backend (28/11/2026)
        PushMessaging.registerForUser(onOpen: _openFromPush);
      }
    });
  }

  void _stopBanners() {
    _messageBannerSub?.cancel();
    _notificationBannerSub?.cancel();
    _messageBannerSub = null;
    _notificationBannerSub = null;
    InAppBanner.hide();
  }

  void _startBanners({required bool isOwner}) {
    _stopBanners();
    final chat = context.read<ChatProvider>();

    _messageBannerSub = RealtimeClient().messages.listen((m) {
      final conversationId = m['conversation_id'] as String?;
      // Tin của chính mình, hoặc đang mở đúng khung chat đó -> không cần banner
      if (m['sender_id'] == chat.myId || conversationId == chat.activeId) return;
      ConversationSummary? conv;
      for (final c in chat.conversations) {
        if (c.id == conversationId) conv = c;
      }
      final found = conv; // biến final để dùng trong hàm bấm banner
      InAppBanner.show(
        icon: Icons.chat_bubble_outline_rounded,
        title: found?.partnerName ?? 'Tin nhắn mới',
        body: m['content'] as String? ?? '',
        onTap: () => appNavigatorKey.currentState?.push(MaterialPageRoute(
          builder: (_) => found != null ? ChatScreen(conversation: found) : const ConversationsScreen(),
        )),
      );
    });

    _notificationBannerSub = RealtimeClient().notifications.listen((data) {
      final n = AppNotification.fromJson(data);
      InAppBanner.show(
        icon: Icons.notifications_none_rounded,
        title: n.title,
        body: n.body,
        onTap: () {
          final Widget screen = !n.opensBooking
              ? const NotificationsScreen()
              : isOwner
                  ? OwnerBookingDetailScreen(bookingId: n.refId!)
                  : BookingDetailScreen(bookingId: n.refId!);
          appNavigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => screen));
        },
      );
    });
  }

  /// Người dùng bấm vào 1 thông báo đẩy -> mở màn tương ứng.
  /// Tin nhắn -> danh sách hội thoại; còn lại -> màn Thông báo (bấm tiếp để vào đúng đơn).
  static void _openFromPush(Map<String, dynamic> data) {
    final nav = appNavigatorKey.currentState;
    if (nav == null) return;
    final screen = data['kind'] == 'chat'
        ? const ConversationsScreen()
        : const NotificationsScreen();
    nav.push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    _syncRealtime(auth);
    if (_lastStatus != auth.status) {
      final justLoggedIn =
          _lastStatus == AuthStatus.unauthenticated && auth.status == AuthStatus.authenticated;
      _lastStatus = auth.status;
      if (justLoggedIn) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          appNavigatorKey.currentState
              ?.popUntil((route) => route.settings.name != LoginGate.authRoute);
        });
      }
    }

    switch (auth.status) {
      case AuthStatus.unknown:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthStatus.authenticated:
        // Mỗi vai trò một khung app. Key theo vai trò: đổi tài khoản khác vai trò thì dựng lại từ đầu.
        return switch (auth.currentUser?.role) {
          'studio_owner' => const OwnerShell(key: ValueKey('owner')),
          'admin' => const AdminShell(key: ValueKey('admin')), // web (máy tính) hoặc điện thoại
          _ => const MainShell(key: ValueKey('customer')),
        };
      case AuthStatus.unauthenticated:
        // Khách vãng lai (13/12/2026): vào thẳng Trang chủ, chỉ hỏi đăng nhập khi cần
        return const MainShell(key: ValueKey('guest'));
    }
  }
}
