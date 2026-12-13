import 'dart:async';

import 'package:flutter/material.dart';
import '../app_navigator.dart';
import '../theme/app_theme.dart';

/// Banner nhỏ trượt xuống ở đầu màn hình khi có tin nhắn / thông báo mới lúc app ĐANG MỞ
/// (13/12/2026). Khi app mở, Android không hiện thông báo đẩy trên thanh trạng thái, nên
/// trước đây người dùng không biết có tin mới nếu không ở đúng màn đó.
///
/// - Tự ẩn sau 4 giây; vuốt lên hoặc bấm X để ẩn ngay; bấm vào banner -> [onTap].
/// - Chỉ hiện 1 banner một lúc: banner mới thay banner cũ.
class InAppBanner {
  InAppBanner._();

  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show({
    required IconData icon,
    required String title,
    required String body,
    VoidCallback? onTap,
  }) {
    final overlay = appNavigatorKey.currentState?.overlay;
    if (overlay == null) return;
    hide();
    _entry = OverlayEntry(
      builder: (context) => _BannerView(
        icon: icon,
        title: title,
        body: body,
        onTap: () {
          hide();
          onTap?.call();
        },
        onClose: hide,
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(const Duration(seconds: 4), hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _BannerView extends StatefulWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;
  final VoidCallback onClose;

  const _BannerView({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    required this.onClose,
  });

  @override
  State<_BannerView> createState() => _BannerViewState();
}

class _BannerViewState extends State<_BannerView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: top + 8,
      left: 12,
      right: 12,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, -1.4), end: Offset.zero)
            .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic)),
        child: Dismissible(
          key: const ValueKey('in_app_banner'),
          direction: DismissDirection.up,
          onDismissed: (_) => widget.onClose(),
          child: Semantics(
            liveRegion: true,
            button: true,
            label: '${widget.title}. ${widget.body}',
            child: Material(
              color: AppColors.surface,
              elevation: 6,
              shadowColor: const Color(0x33000000),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: AppColors.surfacePink,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(widget.icon, size: 20, color: AppColors.accentText),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textTitle,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.textBody),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ẩn',
                        visualDensity: VisualDensity.compact,
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textFaint),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
