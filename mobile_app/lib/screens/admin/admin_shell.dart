import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/owner_studios_provider.dart' show OwnerActionException;
import 'admin_audit_page.dart';
import 'admin_bookings_page.dart';
import 'admin_dashboard_page.dart';
import 'admin_reports_page.dart';
import 'admin_stats_page.dart';
import 'admin_studios_page.dart';
import 'admin_users_page.dart';

/// Khung trang QUẢN TRỊ. Màn hình rộng (trình duyệt máy tính) -> thanh điều hướng bên trái;
/// màn hình hẹp (điện thoại) -> thanh điều hướng dưới. Cùng một mã nguồn cho web và app.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  final _dashboardKey = GlobalKey<AdminDashboardPageState>();
  final _statsKey = GlobalKey<AdminStatsPageState>();
  final _studiosKey = GlobalKey<AdminStudiosPageState>();
  final _bookingsKey = GlobalKey<AdminBookingsPageState>();
  final _usersKey = GlobalKey<AdminUsersPageState>();
  final _reportsKey = GlobalKey<AdminReportsPageState>();
  final _auditKey = GlobalKey<AdminAuditPageState>();
  late final List<Widget> _pages = [
    AdminDashboardPage(
      key: _dashboardKey,
      onOpenPending: () => _select(2),
      onOpenReports: () => _select(5),
    ),
    AdminStatsPage(key: _statsKey),
    AdminStudiosPage(key: _studiosKey),
    AdminBookingsPage(key: _bookingsKey),
    AdminUsersPage(key: _usersKey),
    AdminReportsPage(key: _reportsKey),
    AdminAuditPage(key: _auditKey),
  ];

  /// IndexedStack giữ các trang -> chủ động tải lại khi chuyển sang.
  void _select(int i) {
    setState(() => _index = i);
    switch (i) {
      case 0:
        _dashboardKey.currentState?.load();
      case 1:
        _statsKey.currentState?.load();
      case 2:
        _studiosKey.currentState?.load();
      case 3:
        _bookingsKey.currentState?.load();
      case 4:
        _usersKey.currentState?.load();
      case 5:
        _reportsKey.currentState?.load();
      case 6:
        _auditKey.currentState?.load();
    }
  }

  /// Mã hoá lại ảnh mọi bối cảnh đang hoạt động bằng CLIP (cần AI service đang chạy).
  Future<void> _reindexAi() async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<AdminProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dựng lại chỉ mục AI?'),
        content: const Text(
          'Mã hoá lại ảnh của mọi bối cảnh đang hoạt động để tìm kiếm bằng ảnh. '
          'Cần AI service đang chạy; có thể mất vài phút nếu nhiều ảnh.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Huỷ')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Bắt đầu')),
        ],
      ),
    );
    if (ok != true) return;
    messenger.showSnackBar(const SnackBar(content: Text('Đang mã hoá ảnh, vui lòng chờ…')));
    try {
      final r = await provider.reindexAi();
      messenger.showSnackBar(SnackBar(
        content: Text(r.warnings.isEmpty
            ? 'Xong: ${r.sets} bối cảnh đã có dữ liệu AI'
            : 'Xong ${r.sets} bối cảnh, ${r.warnings.length} cảnh báo: ${r.warnings.first}'),
        duration: const Duration(seconds: 6),
      ));
    } on OwnerActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Ở lại')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.statusError),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final admin = context.read<AdminProvider>();
    await context.read<AuthProvider>().logout();
    admin.reset();
  }

  @override
  Widget build(BuildContext context) {
    final pending = context.watch<AdminProvider>().pendingStudios;
    final reports = context.watch<AdminProvider>().pendingReports;
    final user = context.watch<AuthProvider>().currentUser;

    Widget studioIcon(IconData icon) => Badge(
          isLabelVisible: pending > 0,
          label: Text('$pending'),
          child: Icon(icon),
        );

    final items = [
      (const Icon(Icons.dashboard_outlined), const Icon(Icons.dashboard), 'Tổng quan'),
      (const Icon(Icons.insights_outlined), const Icon(Icons.insights), 'Thống kê'),
      (studioIcon(Icons.storefront_outlined), studioIcon(Icons.storefront), 'Studio'),
      (const Icon(Icons.receipt_long_outlined), const Icon(Icons.receipt_long), 'Đơn đặt'),
      (const Icon(Icons.people_alt_outlined), const Icon(Icons.people_alt), 'Người dùng'),
      (
        Badge(isLabelVisible: reports > 0, label: Text('$reports'), child: const Icon(Icons.flag_outlined)),
        Badge(isLabelVisible: reports > 0, label: Text('$reports'), child: const Icon(Icons.flag)),
        'Báo cáo',
      ),
      (const Icon(Icons.history_outlined), const Icon(Icons.history), 'Nhật ký'),
    ];
    final body = IndexedStack(index: _index, children: _pages);

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 800) {
          // ---- Máy tính: thanh bên trái DÀI HẾT TRANG theo thiết kế 26/11/2026 ----
          return Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Sidebar(
                  index: _index,
                  pendingStudios: pending,
                  pendingReports: reports,
                  userName: user?.fullName ?? 'Quản trị viên',
                  userEmail: user?.email ?? '',
                  onSelect: _select,
                  onReindex: _reindexAi,
                  onLogout: _logout,
                ),
                Expanded(child: body),
              ],
            ),
          );
        }
        // ---- Điện thoại: 7 mục nên dùng menu trượt (Drawer) thay cho thanh dưới ----
        final title = items[_index].$3;
        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(tooltip: 'Đăng xuất', onPressed: _logout, icon: const Icon(Icons.logout_rounded)),
            ],
          ),
          drawer: NavigationDrawer(
            selectedIndex: _index,
            onDestinationSelected: (i) {
              Navigator.of(context).pop(); // đóng menu
              _select(i);
            },
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 16, 12),
                child: Row(
                  children: [
                    Image.asset('assets/images/logo.png', width: 32, height: 32),
                    const SizedBox(width: 10),
                    const Text(
                      'Quản trị Hanoi Photobooth',
                      style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textTitle),
                    ),
                  ],
                ),
              ),
              for (final (icon, selected, label) in items)
                NavigationDrawerDestination(icon: icon, selectedIcon: selected, label: Text(label)),
            ],
          ),
          body: body,
        );
      },
    );
  }
}


/// Thanh bên trái của web quản trị: logo, 7 mục có số chờ xử lý, thẻ Chỉ mục AI, tài khoản.
class _Sidebar extends StatelessWidget {
  final int index;
  final int pendingStudios;
  final int pendingReports;
  final String userName;
  final String userEmail;
  final ValueChanged<int> onSelect;
  final VoidCallback onReindex;
  final VoidCallback onLogout;

  const _Sidebar({
    required this.index,
    required this.pendingStudios,
    required this.pendingReports,
    required this.userName,
    required this.userEmail,
    required this.onSelect,
    required this.onReindex,
    required this.onLogout,
  });

  static const _bg = Color(0xFFF1EEEA); // đậm hơn nền trang một chút

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.dashboard_outlined, 'Tổng quan', 0, false),
      (Icons.insights_outlined, 'Thống kê', 0, false),
      (Icons.storefront_outlined, 'Studio', pendingStudios, false),
      (Icons.receipt_long_outlined, 'Đơn đặt', 0, false),
      (Icons.people_alt_outlined, 'Người dùng', 0, false),
      (Icons.flag_outlined, 'Báo cáo vi phạm', pendingReports, true),
      (Icons.history_rounded, 'Nhật ký', 0, false),
    ];
    final initials = userName.trim().isEmpty
        ? 'QT'
        : userName.trim().split(RegExp(r'\s+')).map((w) => w[0]).take(2).join().toUpperCase();

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: _bg,
        border: Border(right: BorderSide(color: AppColors.outline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 18),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset('assets/images/logo.png', width: 38, height: 38),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Hanoi '),
                            TextSpan(text: 'Photobooth', style: TextStyle(fontStyle: FontStyle.italic)),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.title(17),
                      ),
                      const Text(
                        'Trang quản trị',
                        style: TextStyle(fontSize: 11.5, color: AppColors.textFaint),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text('QUẢN LÝ', style: AppFonts.eyebrow()),
          ),
          for (var i = 0; i < items.length; i++)
            _SideItem(
              icon: items[i].$1,
              label: items[i].$2,
              badge: items[i].$3,
              warn: items[i].$4,
              selected: index == i,
              onTap: () => onSelect(i),
            ),
          const Spacer(),
          // Thẻ Chỉ mục AI
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, size: 17, color: AppColors.nightPlum),
                    const SizedBox(width: 7),
                    Text('Chỉ mục AI', style: AppFonts.title(15)),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mã hoá ảnh bối cảnh bằng CLIP để khách tìm studio bằng hình ảnh.',
                  style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textBody),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onReindex,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Dựng lại chỉ mục'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Tài khoản + đăng xuất
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.textTitle,
                child: Text(
                  initials,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      userEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.textFaint),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Đăng xuất',
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded, size: 19, color: AppColors.textBody),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final bool warn; // số màu đỏ gạch (báo cáo vi phạm)
  final bool selected;
  final VoidCallback onTap;

  const _SideItem({
    required this.icon,
    required this.label,
    required this.badge,
    required this.warn,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textTitle : AppColors.textBody;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        label: badge > 0 ? '$label, $badge chờ xử lý' : label,
        excludeSemantics: true,
        child: Material(
          color: selected ? AppColors.surface : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: selected ? const BorderSide(color: AppColors.outline) : BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: SizedBox(
              height: 42,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(icon, size: 19, color: color),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          color: color,
                          fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (badge > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: warn ? const Color(0xFFB4533E) : AppColors.nightPlum,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$badge',
                          style: const TextStyle(fontSize: 11, color: Colors.white, height: 1),
                        ),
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
