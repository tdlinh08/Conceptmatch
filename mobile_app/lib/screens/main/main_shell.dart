import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../ai/visual_search_screen.dart';
import 'package:provider/provider.dart';
import '../../core/network/realtime_client.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/bookings_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';
import '../home/home_screen.dart';
import '../favorites/favorites_screen.dart';
import '../bookings/my_bookings_screen.dart';
import '../profile/profile_screen.dart';
import '../../core/auth/login_gate.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  /// Màn khác muốn chuyển tab (vd "Xem lịch hẹn" ở màn Đặt lịch thành công):
  /// `MainShell.tabRequest.value = MainShell.tabBookings;`
  static final ValueNotifier<int?> tabRequest = ValueNotifier<int?>(null);
  static const int tabHome = 0;
  static const int tabSaved = 1;
  static const int tabBookings = 2;
  static const int tabProfile = 3;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const _screens = [
    HomeScreen(),
    FavoritesScreen(),
    MyBookingsScreen(),
    ProfileScreen(),
  ];

  // Khách vãng lai: 3 tab cần tài khoản hiện khung mời đăng nhập (13/12/2026)
  static const _guestScreens = [
    HomeScreen(),
    GuestTabPlaceholder(
      title: 'Đã lưu',
      icon: Icons.favorite_border_rounded,
      message: 'Đăng nhập để lưu những studio bạn thích và xem lại nhanh ở đây.',
    ),
    GuestTabPlaceholder(
      title: 'Lịch hẹn',
      icon: Icons.calendar_today_outlined,
      message: 'Đăng nhập để đặt lịch chụp và theo dõi các lịch hẹn của bạn.',
    ),
    GuestTabPlaceholder(
      title: 'Cá nhân',
      icon: Icons.person_outline_rounded,
      message: 'Đăng nhập hoặc tạo tài khoản miễn phí để dùng đầy đủ Hanoi Photobooth.',
    ),
  ];

  bool get _isGuest => LoginGate.isGuest(context);

  StreamSubscription<Map<String, dynamic>>? _bookingSub;

  @override
  void initState() {
    super.initState();
    // Studio xác nhận / từ chối đơn -> danh sách Lịch hẹn tự cập nhật.
    _bookingSub = RealtimeClient().bookingChanged.listen((_) {
      if (mounted) context.read<BookingsProvider>().fetchMyBookings();
    });
    MainShell.tabRequest.addListener(_onTabRequest);
  }

  void _onTabRequest() {
    final index = MainShell.tabRequest.value;
    if (index == null || !mounted) return;
    MainShell.tabRequest.value = null;
    _onTabSelected(index);
  }

  @override
  void dispose() {
    MainShell.tabRequest.removeListener(_onTabRequest);
    _bookingSub?.cancel();
    super.dispose();
  }

  /// IndexedStack giữ nguyên các tab (không dựng lại) -> chủ động tải lại dữ liệu
  /// khi người dùng chuyển sang, để thấy ngay trạng thái mới (vd studio vừa xác nhận đơn).
  void _onTabSelected(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    if (_isGuest) return; // chưa đăng nhập: không gọi API cần tài khoản
    switch (index) {
      case 0:
        context.read<NotificationsProvider>().fetchUnreadCount();
      case 1:
        context.read<FavoritesProvider>().fetchFavorites();
      case 2:
        context.read<BookingsProvider>().fetchMyBookings();
    }
  }

  Future<void> _openAiSearch() async {
    if (!await LoginGate.require(context, message: 'Đăng nhập để tìm studio bằng hình ảnh')) return;
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VisualSearchScreen()));
  }

  @override
  Widget build(BuildContext context) {
    // Nút Back của Android: đang ở tab khác -> về tab Khám phá trước, chưa thoát app.
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onTabSelected(0);
      },
      child: Scaffold(
        // extendBody: nội dung cuộn chạy ra SAU thanh điều hướng nổi, không bị
        // cắt ngang thành một dải nền trống. Scaffold tự cộng chiều cao thanh vào
        // MediaQuery.padding.bottom, nên danh sách trong từng màn phải cộng
        // khoảng này vào padding đáy (xem bottomInset ở home_screen.dart).
        extendBody: true,
        body: IndexedStack(
          index: _currentIndex,
          children: _isGuest ? _guestScreens : _screens,
        ),
        bottomNavigationBar: _FloatingNavBar(
          currentIndex: _currentIndex,
          onTabSelected: _onTabSelected,
          onAiPressed: _openAiSearch,
        ),
      ),
    );
  }
}

/// Thanh điều hướng nổi kiểu kính mờ (Liquid Glass) — thiết kế 26/11/2026.
///
/// - Nền trong suốt + làm mờ phần nội dung cuộn phía sau (BackdropFilter).
/// - 4 mục có nhãn chữ; mục đang chọn có nền sáng dạng viên thuốc.
/// - Nút AI tròn màu tím mận nằm NGAY GIỮA thanh, không nhô lên.
class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAiPressed;

  const _FloatingNavBar({
    required this.currentIndex,
    required this.onTabSelected,
    required this.onAiPressed,
  });

  static const double _barHeight = 58; // thấp hơn bản đầu (68) cho gọn
  static const double _bottomGap = 12;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_barHeight / 2);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, _bottomGap),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), blurRadius: 30, offset: Offset(0, 12)),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                height: _barHeight,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  // Trong suốt: chỉ phủ 45% màu nền để thấy ảnh chạy phía sau
                  color: AppColors.surface.withValues(alpha: 0.45),
                  borderRadius: radius,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
                ),
                child: Row(
                  children: [
                    _NavItem(
                      label: 'Khám phá',
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                      selected: currentIndex == 0,
                      onTap: () => onTabSelected(0),
                    ),
                    _NavItem(
                      label: 'Đã lưu',
                      icon: Icons.favorite_border_rounded,
                      selectedIcon: Icons.favorite_rounded,
                      selected: currentIndex == 1,
                      onTap: () => onTabSelected(1),
                    ),
                    _AiButton(onPressed: onAiPressed),
                    _NavItem(
                      label: 'Lịch hẹn',
                      icon: Icons.calendar_today_outlined,
                      selectedIcon: Icons.calendar_today_rounded,
                      selected: currentIndex == 2,
                      onTap: () => onTabSelected(2),
                    ),
                    _NavItem(
                      label: 'Cá nhân',
                      icon: Icons.person_outline_rounded,
                      selectedIcon: Icons.person_rounded,
                      selected: currentIndex == 3,
                      onTap: () => onTabSelected(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textTitle : AppColors.textFaint;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 30,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: 42,
                height: 24,
                decoration: BoxDecoration(
                  color: selected ? Colors.white.withValues(alpha: 0.85) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(selected ? selectedIcon : icon, size: 20, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11, // 10px quá nhỏ trên máy thật
                  height: 1.15,
                  color: color,
                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nút AI tròn màu tím mận nằm giữa thanh (tìm studio bằng hình ảnh).
class _AiButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AiButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        button: true,
        label: 'Tìm studio bằng hình ảnh',
        excludeSemantics: true,
        child: Material(
          color: AppColors.nightPlum,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(Icons.auto_awesome, size: 20, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}