import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/skeleton.dart';
import '../../models/booking_models.dart';
import '../../models/studio_model.dart';
import '../../providers/auth_provider.dart';
import '../../core/auth/login_gate.dart';
import '../../providers/bookings_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/studios_provider.dart';
import '../ai/visual_search_screen.dart';
import '../bookings/booking_detail_screen.dart';
import '../chat/conversations_screen.dart';
import '../notifications/notifications_screen.dart';
import '../studios/all_studios_screen.dart';
import '../studios/studio_detail_screen.dart';

/// TRANG CHỦ KHÁCH HÀNG — thiết kế "ảnh là chính" (chốt 26/11/2026, code 28/11/2026).
///
/// Thứ tự từ trên xuống:
///  1. Ngày + lời chào (Lora) · nút Tin nhắn, Thông báo có số chưa đọc
///  2. Ô tìm kiếm (bấm mở màn Tất cả studio) + nút máy ảnh (tìm bằng ảnh)
///  3. Thẻ "Lịch hẹn sắp tới" ảnh lớn — hoặc thẻ "Tải ảnh moodboard" khi chưa có lịch
///  4. Hai nút viền mảnh: Tìm bằng ảnh · Gần tôi
///  5. Concept đang được đặt nhiều: thẻ lọc + lưới ảnh 2×2 (bấm thẻ lọc -> lọc ngay)
///  6. Nổi bật · 7. Dành cho bạn: dải thẻ studio cuộn ngang
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedTag; // concept đang lọc (null = "Tất cả")

  /// Số concept hiện trong lưới khi chọn "Tất cả" (mỗi concept 1 ô ảnh).
  static const _conceptTiles = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHomeData());
  }

  Future<void> _loadHomeData() async {
    final studios = context.read<StudiosProvider>();
    final bookings = context.read<BookingsProvider>();
    final notifications = context.read<NotificationsProvider>();
    final guest = LoginGate.isGuest(context); // khách vãng lai: chỉ tải dữ liệu công khai
    await Future.wait([
      studios.fetchFeatured(),
      if (!guest) studios.fetchForYou(),
      if (!guest) bookings.fetchMyBookings(), // để hiện thẻ "Lịch hẹn sắp tới"
      if (!guest) notifications.fetchUnreadCount(),
      studios.fetchStyleTags(),
    ]);
    // Ảnh đại diện cho từng concept ở lưới "Tất cả": lấy studio đầu tiên của mỗi concept
    await Future.wait([
      for (final tag in studios.styleTags.take(_conceptTiles))
        studios.fetchConceptPreview(tag, limit: 6),
      if (_selectedTag != null) studios.fetchConceptPreview(_selectedTag!, force: true),
    ]);
  }

  void _onSelectTag(String? tag) {
    setState(() => _selectedTag = tag == _selectedTag ? null : tag);
    if (_selectedTag != null) {
      context.read<StudiosProvider>().fetchConceptPreview(_selectedTag!);
    }
  }

  // ---------------------------------------------------------------------------
  // Điều hướng
  // ---------------------------------------------------------------------------

  void _push(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  void _goToAllStudios({String? styleTag, bool nearMe = false}) =>
      _push(AllStudiosScreen(initialStyleTag: styleTag, nearMeOnStart: nearMe));

  void _goToStudioDetail(String studioId) => _push(StudioDetailScreen(studioId: studioId));

  Future<void> _openAiSearch() async {
    if (!await LoginGate.require(context, message: 'Đăng nhập để tìm studio bằng hình ảnh')) return;
    if (mounted) _push(const VisualSearchScreen());
  }

  Future<void> _openChats() async {
    if (!await LoginGate.require(context, message: 'Đăng nhập để nhắn tin với studio')) return;
    if (!mounted) return;
    final chat = context.read<ChatProvider>();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ConversationsScreen()),
    );
    chat.fetchUnreadCount();
  }

  Future<void> _openNotifications() async {
    if (!await LoginGate.require(context, message: 'Đăng nhập để xem thông báo')) return;
    if (!mounted) return;
    final notifications = context.read<NotificationsProvider>();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    notifications.fetchUnreadCount(); // quay lại Home: cập nhật số chưa đọc
  }

  Future<void> _openBooking(BookingSummary b) async {
    final bookings = context.read<BookingsProvider>();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingId: b.id)),
    );
    bookings.fetchMyBookings();
  }

  /// Lịch gần nhất còn hiệu lực (chờ xác nhận / đã xác nhận / đang chụp), chưa qua giờ.
  static BookingSummary? _nextBooking(List<BookingSummary> all) {
    final upcoming = all.where((b) => b.isUpcoming).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final studios = context.watch<StudiosProvider>();
    final bookings = context.watch<BookingsProvider>();
    final fullName = context.watch<AuthProvider>().currentUser?.fullName ?? '';
    final firstName = fullName.trim().isEmpty ? '' : fullName.trim().split(' ').last;
    final next = _nextBooking(bookings.myBookings);

    // Thanh điều hướng nổi (main_shell.dart, extendBody: true) che lên đáy màn:
    // cộng chiều cao của nó vào padding đáy để thẻ cuối không bị che khi cuộn hết.
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadHomeData,
          child: ListView(
            padding: EdgeInsets.only(bottom: bottomInset + 24),
            children: [
              _buildHeader(firstName),
              _buildSearch(),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: next != null
                    ? _UpcomingCard(booking: next, onTap: () => _openBooking(next))
                    : _MoodboardCard(
                        images: studios.featuredStudios
                            .map((s) => s.coverImage)
                            .whereType<String>()
                            .take(3)
                            .toList(),
                        onUpload: _openAiSearch,
                      ),
              ),
              _buildQuickActions(),
              _SectionTitle(
                'Concept đang được đặt nhiều',
                onSeeAll: _selectedTag == null ? () => _goToAllStudios() : null,
              ),
              _buildStyleChips(studios.styleTags),
              _buildConceptGrid(studios),
              _SectionTitle('Nổi bật', onSeeAll: () => _goToAllStudios()),
              _buildCarousel(
                studios: studios.featuredStudios,
                isLoading: studios.isLoadingFeatured,
                emptyText: 'Chưa có studio nổi bật',
                cardWidth: 230,
                imageHeight: 150,
                showPrice: true,
              ),
              // Gợi ý theo lịch sử xem -> chỉ có khi đã đăng nhập
              if (!LoginGate.isGuest(context)) ...[
                const _SectionTitle(
                  'Dành cho bạn',
                  subtitle: 'Gợi ý theo các studio bạn đã xem',
                ),
                _buildCarousel(
                  studios: studios.forYouStudios,
                  isLoading: studios.isLoadingForYou,
                  emptyText: 'Xem thêm vài studio để nhận gợi ý hợp gu bạn',
                  cardWidth: 150,
                  imageHeight: 170,
                  showPrice: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ---- 1. Ngày + lời chào + Tin nhắn + Thông báo ----
  Widget _buildHeader(String firstName) {
    final now = DateTime.now();
    final greeting = switch (now.hour) {
      < 11 => 'Chào buổi sáng',
      < 13 => 'Chào buổi trưa',
      < 18 => 'Chào buổi chiều',
      _ => 'Chào buổi tối',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_dateEyebrow(now), style: AppFonts.eyebrow()),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: firstName.isEmpty ? greeting : '$greeting, '),
                      if (firstName.isNotEmpty)
                        TextSpan(
                          text: firstName,
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: AppColors.accentText,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  style: AppFonts.title(26).copyWith(height: 1.15),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _CircleIconButton(
            icon: Icons.chat_bubble_outline_rounded,
            tooltip: 'Tin nhắn',
            badge: context.watch<ChatProvider>().unreadTotal,
            onPressed: _openChats,
          ),
          const SizedBox(width: 8),
          _CircleIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Thông báo',
            badge: context.watch<NotificationsProvider>().unread,
            onPressed: _openNotifications,
          ),
        ],
      ),
    );
  }

  /// "THỨ NĂM · 26/11"
  static String _dateEyebrow(DateTime d) {
    const days = ['THỨ HAI', 'THỨ BA', 'THỨ TƯ', 'THỨ NĂM', 'THỨ SÁU', 'THỨ BẢY', 'CHỦ NHẬT'];
    String two(int n) => n.toString().padLeft(2, '0');
    return '${days[d.weekday - 1]} · ${two(d.day)}/${two(d.month)}';
  }

  // ---- 2. Ô tìm kiếm + nút máy ảnh ----
  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: AppColors.outline),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, 8)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: 'Tìm kiếm studio',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(25)),
                  onTap: () => _goToAllStudios(),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 16),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, size: 20, color: AppColors.textFaint),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tìm concept, studio, quận…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14, color: AppColors.textFaint),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(5),
              child: Tooltip(
                message: 'Tìm bằng ảnh',
                child: Material(
                  color: AppColors.textTitle,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _openAiSearch,
                    child: const SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(Icons.photo_camera_outlined, size: 19, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- 4. Tìm bằng ảnh · Gần tôi ----
  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: Row(
        children: [
          Expanded(
            child: _OutlineAction(
              icon: Icons.photo_camera_outlined,
              title: 'Tìm bằng ảnh',
              subtitle: 'AI tìm bối cảnh giống',
              onTap: _openAiSearch,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _OutlineAction(
              icon: Icons.location_on_outlined,
              title: 'Gần tôi',
              subtitle: 'Studio quanh đây',
              onTap: () => _goToAllStudios(nearMe: true),
            ),
          ),
        ],
      ),
    );
  }

  // ---- 5a. Thẻ lọc concept ----
  Widget _buildStyleChips(List<String> tags) {
    if (tags.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: tags.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == 0) {
            return _Chip(
              label: 'Tất cả',
              selected: _selectedTag == null,
              onTap: () => _onSelectTag(null),
            );
          }
          final tag = tags[i - 1];
          return _Chip(
            label: _capitalize(tag),
            selected: _selectedTag == tag,
            onTap: () => _onSelectTag(tag),
          );
        },
      ),
    );
  }

  // ---- 5b. Lưới ảnh concept 2×2 (các ô bằng nhau) ----
  Widget _buildConceptGrid(StudiosProvider p) {
    final tiles = <Widget>[];
    Widget? header;

    if (_selectedTag == null) {
      // "Tất cả": mỗi concept 1 ô, ảnh = studio đầu tiên của concept đó
      for (final tag in p.styleTags.take(_conceptTiles)) {
        final list = p.conceptPreviews[tag];
        if (list == null || list.isEmpty) {
          if (p.isLoadingConcept(tag) || list == null) tiles.add(const _TileSkeleton());
          continue;
        }
        final s = list.first;
        tiles.add(_ConceptTile(
          imageUrl: s.coverImage,
          title: _capitalize(tag),
          subtitle: '${p.conceptTotals[tag] ?? list.length} studio',
          onTap: () => _onSelectTag(tag),
        ));
      }
    } else {
      final tag = _selectedTag!;
      final list = p.conceptPreviews[tag] ?? const <StudioModel>[];
      final total = p.conceptTotals[tag] ?? list.length;
      header = Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 6, 2),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$total studio',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        color: AppColors.textTitle,
                      ),
                    ),
                    TextSpan(text: ' có concept ${_capitalize(tag)}'),
                  ],
                ),
                style: const TextStyle(fontSize: 13, color: AppColors.textBody),
              ),
            ),
            TextButton(
              onPressed: () => _goToAllStudios(styleTag: tag),
              child: const Text('Xem tất cả ›'),
            ),
          ],
        ),
      );
      if (p.isLoadingConcept(tag) && list.isEmpty) {
        tiles.addAll(List.generate(4, (_) => const _TileSkeleton()));
      } else {
        for (final s in list.take(4)) {
          tiles.add(_ConceptTile(
            imageUrl: s.coverImage,
            title: s.name,
            subtitle: s.district,
            onTap: () => _goToStudioDetail(s.id),
          ));
        }
      }
    }

    if (tiles.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
        child: Text(
          _selectedTag == null
              ? 'Chưa có concept nào.'
              : 'Chưa có studio nào thuộc concept này.',
          style: const TextStyle(color: AppColors.textBody, fontSize: 14),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?header,
        Padding(
          padding: EdgeInsets.fromLTRB(18, header == null ? 14 : 6, 18, 0),
          child: GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.82, // các ô CÙNG kích thước
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: tiles,
          ),
        ),
      ],
    );
  }

  // ---- 6, 7. Dải thẻ studio cuộn ngang ----
  Widget _buildCarousel({
    required List<StudioModel> studios,
    required bool isLoading,
    required String emptyText,
    required double cardWidth,
    required double imageHeight,
    required bool showPrice,
  }) {
    final height = imageHeight + 58; // ảnh + 2 dòng chữ bên dưới
    if (isLoading && studios.isEmpty) {
      return Shimmer(
        child: SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: cardWidth, height: imageHeight, radius: 16),
                const SizedBox(height: 10),
                SkeletonBox(width: cardWidth * 0.7, height: 14, radius: 7),
                const SizedBox(height: 8),
                SkeletonBox(width: cardWidth * 0.5, height: 11, radius: 6),
              ],
            ),
          ),
        ),
      );
    }
    if (studios.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Text(emptyText, style: const TextStyle(color: AppColors.textBody, fontSize: 14)),
      );
    }
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        itemCount: studios.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final s = studios[i];
          return _StudioTile(
            studio: s,
            width: cardWidth,
            imageHeight: imageHeight,
            showPrice: showPrice,
            onTap: () => _goToStudioDetail(s.id),
          );
        },
      ),
    );
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

// =============================================================================
// Widget riêng của Home
// =============================================================================

/// Tiêu đề mục (Lora) + "Xem tất cả" + dòng phụ (tuỳ chọn).
class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  const _SectionTitle(this.title, {this.subtitle, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 26, onSeeAll == null ? 18 : 6, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppFonts.title(19)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                  ),
                ],
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(foregroundColor: AppColors.textFaint),
              child: const Text('Xem tất cả'),
            ),
        ],
      ),
    );
  }
}

/// Nút tròn viền mảnh (Tin nhắn / Thông báo) + số chưa đọc màu tím mận.
class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badge; // 0 = không hiện

  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: badge > 0 ? '$tooltip, $badge chưa đọc' : tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(side: BorderSide(color: AppColors.outlineStrong)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 20, color: AppColors.textTitle),
                if (badge > 0)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.nightPlum,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: AppColors.background, width: 2),
                      ),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lớp kính mờ (Liquid Glass) đặt trên ảnh: làm mờ nền + phủ màu trong suốt + viền sáng.
class _Glass extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;
  final Color tint;

  const _Glass({
    required this.child,
    required this.borderRadius,
    this.padding = EdgeInsets.zero,
    this.tint = const Color(0x40FFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: borderRadius,
            border: Border.all(color: const Color(0x59FFFFFF)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Thẻ "Lịch hẹn sắp tới": ảnh studio lớn, thông tin nằm trong ô kính mờ.
class _UpcomingCard extends StatelessWidget {
  final BookingSummary booking;
  final VoidCallback onTap;

  const _UpcomingCard({required this.booking, required this.onTap});

  /// "CÒN 2 NGÀY" / "NGÀY MAI" / "HÔM NAY" — hoặc "CHỜ XÁC NHẬN" nếu studio chưa duyệt.
  String get _badge {
    if (booking.status == 'pending') return 'Lịch hẹn · chờ xác nhận';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final s = booking.startTime;
    final days = DateTime(s.year, s.month, s.day).difference(today).inDays;
    return switch (days) {
      <= 0 => 'Lịch hẹn · hôm nay',
      1 => 'Lịch hẹn · ngày mai',
      _ => 'Lịch hẹn · còn $days ngày',
    };
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final when =
        '${Formatters.dateLabel(b.startTime).split(',').first} ${b.startTime.day.toString().padLeft(2, '0')}/${b.startTime.month.toString().padLeft(2, '0')}'
        ' · ${Formatters.hm(b.startTime)} – ${Formatters.hm(b.endTime)}';

    return Semantics(
      button: true,
      label: '${_badge.replaceAll('·', ',')}. ${b.setName} tại ${b.studioName}, $when',
      excludeSemantics: true,
      child: SizedBox(
        height: 204,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppImage(
                b.coverImage,
                thumb: ThumbSize.full,
                alignment: const Alignment(0, -0.3),
                error: const ColoredBox(color: AppColors.nightPlum),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x26000000), Color(0x00000000), Color(0x66000000)],
                    stops: [0, 0.4, 1],
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: _Glass(
                  borderRadius: BorderRadius.circular(12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Text(
                    _badge.toUpperCase(),
                    style: AppFonts.eyebrow(color: Colors.white).copyWith(letterSpacing: 1.2),
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: _Glass(
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  tint: const Color(0x4D1E1622), // kính hơi tối để chữ trắng luôn đọc rõ
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${b.setName} · ${b.studioName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.title(17, color: Colors.white),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              when,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: Color(0xE6FFFFFF)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.textTitle),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ khi CHƯA có lịch hẹn: mời tải ảnh moodboard để AI tìm bối cảnh giống.
class _MoodboardCard extends StatelessWidget {
  final List<String> images; // tối đa 3 ảnh studio nổi bật để trang trí
  final VoidCallback onUpload;

  const _MoodboardCard({required this.images, required this.onUpload});

  /// Vị trí (trái, trên, góc xoay) của 3 ảnh trang trí.
  static const _spots = [(6.0, 30.0, -0.16), (56.0, 10.0, 0.10), (66.0, 84.0, -0.07)];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      // Chiều cao do phần chữ quyết định (không cố định) -> chữ dài / font to không bị tràn.
      child: Stack(
        children: [
          // 3 ảnh xếp nghiêng ở bên phải (chỉ trang trí), chiếm 1 cột rộng 140
          Positioned(
            right: -4,
            top: 0,
            bottom: 0,
            width: 140,
            child: ExcludeSemantics(
              child: Stack(
                children: [
                  for (var i = 0; i < images.length && i < _spots.length; i++)
                    Positioned(
                      left: _spots[i].$1,
                      top: _spots[i].$2,
                      child: Transform.rotate(
                        angle: _spots[i].$3,
                        child: Container(
                          width: 62,
                          height: 82,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AppColors.surface, width: 3),
                            boxShadow: const [
                              BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 6)),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AppImage(images[i], thumb: ThumbSize.small),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Phần chữ: chừa 140 px bên phải cho cột ảnh -> chữ không bao giờ đè lên ảnh
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 140, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('CHƯA CÓ LỊCH HẸN', style: AppFonts.eyebrow()),
                const SizedBox(height: 6),
                Text('Có ảnh mẫu bạn thích?', style: AppFonts.title(19)),
                const SizedBox(height: 6),
                const Text(
                  'Tải ảnh moodboard, AI tìm bối cảnh giống ở các studio Hà Nội.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textBody),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onUpload,
                  icon: const Icon(Icons.photo_camera_outlined, size: 16),
                  // Chữ ngắn để vừa cột chữ hẹp trên điện thoại màn nhỏ (~166 px)
                  label: const Text('Tải ảnh lên'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: const TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút viền mảnh có biểu tượng + 2 dòng chữ (Tìm bằng ảnh / Gần tôi).
class _OutlineAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _OutlineAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.outlineStrong),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.nightPlum),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.title(15),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.textFaint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.textTitle : AppColors.surface,
      shape: StadiumBorder(
        side: selected ? BorderSide.none : const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                color: selected ? Colors.white : AppColors.textTitle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô ảnh concept: ảnh phủ kín, chữ trắng trên lớp tối ở đáy.
class _ConceptTile extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ConceptTile({
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title, $subtitle',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(imageUrl, thumb: ThumbSize.medium, alignment: const Alignment(0, -0.4)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x8C000000)],
                  stops: [0.5, 1],
                ),
              ),
            ),
            Positioned(
              left: 11,
              right: 11,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.title(15, color: Colors.white),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xD9FFFFFF)),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(color: Colors.transparent, child: InkWell(onTap: onTap)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TileSkeleton extends StatelessWidget {
  const _TileSkeleton();

  @override
  Widget build(BuildContext context) => const Shimmer(child: SkeletonBox(radius: 18));
}

/// Thẻ studio: ảnh bo góc ở trên, tên (Lora) + quận · sao · giá ở dưới. Có nút lưu.
class _StudioTile extends StatelessWidget {
  final StudioModel studio;
  final double width;
  final double imageHeight;
  final bool showPrice;
  final VoidCallback onTap;

  const _StudioTile({
    required this.studio,
    required this.width,
    required this.imageHeight,
    required this.showPrice,
    required this.onTap,
  });

  String get _meta {
    final parts = <String>[
      studio.distanceKm == null
          ? studio.district
          : '${studio.district} · ${Formatters.km(studio.distanceKm!)}',
      studio.avgRating > 0
          ? '★ ${studio.avgRating.toStringAsFixed(1).replaceAll('.', ',')}'
          : 'Mới',
      if (showPrice && studio.minPrice != null) 'từ ${Formatters.vnd(studio.minPrice!)}',
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();
    final saved = favorites.isFavorited(studio.id);

    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: '${studio.name}, $_meta',
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: imageHeight,
                width: width,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(
                        studio.coverImage,
                        thumb: ThumbSize.medium,
                        alignment: const Alignment(0, -0.3),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _Glass(
                          borderRadius: BorderRadius.circular(16),
                          tint: const Color(0x38FFFFFF),
                          child: SizedBox(
                            width: 32,
                            height: 32,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              tooltip: saved ? 'Bỏ lưu' : 'Lưu studio',
                              iconSize: 17,
                              onPressed: () async {
                                if (await LoginGate.require(context, message: 'Đăng nhập để lưu studio')) {
                                  favorites.toggleFavorite(studio);
                                }
                              },
                              icon: Icon(
                                saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                studio.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.title(15.5),
              ),
              const SizedBox(height: 2),
              Text(
                _meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.textFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}