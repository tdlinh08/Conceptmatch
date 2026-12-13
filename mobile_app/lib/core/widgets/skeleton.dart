import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// KHUNG XƯƠNG CHỜ TẢI (28/11/2026)
///
/// Thay cho vòng xoay: hiện sẵn các khối xám đúng hình dạng nội dung sắp tới,
/// sáng/tối nhịp nhàng để người dùng biết app đang tải.
/// Tự viết, không cần thư viện ngoài.

/// Bọc một nhóm khối [SkeletonBox] để chúng "thở" (sáng lên rồi tối lại) cùng nhịp.
/// Chỉ các khối xám đổi màu; nền thẻ trắng xung quanh giữ nguyên.
class Shimmer extends StatefulWidget {
  final Widget child;

  const Shimmer({super.key, required this.child});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ShimmerScope(
      animation: CurvedAnimation(parent: _c, curve: Curves.easeInOut),
      child: widget.child,
    );
  }
}

class _ShimmerScope extends InheritedWidget {
  final Animation<double> animation;

  const _ShimmerScope({required this.animation, required super.child});

  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShimmerScope>()?.animation;

  @override
  bool updateShouldNotify(_ShimmerScope oldWidget) => oldWidget.animation != animation;
}

/// Một khối xám bo góc. Đặt bên trong [Shimmer] thì có hiệu ứng sáng/tối nhịp nhàng.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;

  const SkeletonBox({super.key, this.width, this.height, this.radius = 12});

  static const _light = Color(0xFFF4F1ED);

  @override
  Widget build(BuildContext context) {
    final animation = _ShimmerScope.of(context);
    Widget box(Color color) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
    if (animation == null) return box(AppColors.surfaceMuted);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) =>
          box(Color.lerp(AppColors.surfaceMuted, _light, animation.value)!),
    );
  }
}

/// Danh sách khung xương dạng "ảnh vuông + 2–3 dòng chữ": dùng cho danh sách studio,
/// lịch hẹn, thông báo, tin nhắn… khi tải lần đầu.
class SkeletonList extends StatelessWidget {
  final int count;
  final double thumbSize;
  final bool circleThumb;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.thumbSize = 72,
    this.circleThumb = false,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
  });

  @override
  Widget build(BuildContext context) {
    // Không dùng ListView: danh sách khung xương còn được đặt trong
    // SliverFillRemaining(hasScrollBody: false) — chỗ đó cần đo chiều cao nội tại
    // (intrinsic), mà ListView không hỗ trợ. Column + OverflowBox thì đo được,
    // phần dư bị cắt gọn thay vì báo lỗi tràn.
    return Shimmer(
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _tile(i),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(int i) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          SkeletonBox(
            width: thumbSize,
            height: thumbSize,
            radius: circleThumb ? thumbSize / 2 : 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Độ dài dòng thay đổi theo vị trí để trông tự nhiên hơn
                FractionallySizedBox(
                  widthFactor: i.isEven ? 0.7 : 0.55,
                  child: const SkeletonBox(height: 14, radius: 7),
                ),
                const SizedBox(height: 10),
                const FractionallySizedBox(
                  widthFactor: 0.9,
                  child: SkeletonBox(height: 11, radius: 6),
                ),
                const SizedBox(height: 8),
                const FractionallySizedBox(
                  widthFactor: 0.4,
                  child: SkeletonBox(height: 11, radius: 6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Khung xương cho màn CHI TIẾT (studio, lịch hẹn, studio của chủ):
/// ảnh lớn đầu trang (tuỳ chọn) + tiêu đề + vài dòng chữ + 2 khối nội dung.
class SkeletonDetail extends StatelessWidget {
  /// Chiều cao ảnh đầu trang; null = không có ảnh (vd chi tiết lịch hẹn).
  final double? heroHeight;

  const SkeletonDetail({super.key, this.heroHeight = 340});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (heroHeight != null)
                SkeletonBox(width: double.infinity, height: heroHeight, radius: 0)
              else
                const SizedBox(height: 4), // màn có AppBar riêng
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SkeletonBox(width: 90, height: 24, radius: 12),
                    const SizedBox(height: 14),
                    const FractionallySizedBox(
                      widthFactor: 0.75,
                      child: SkeletonBox(height: 28, radius: 8),
                    ),
                    const SizedBox(height: 12),
                    const FractionallySizedBox(
                      widthFactor: 0.9,
                      child: SkeletonBox(height: 14, radius: 6),
                    ),
                    const SizedBox(height: 8),
                    const FractionallySizedBox(
                      widthFactor: 0.5,
                      child: SkeletonBox(height: 14, radius: 6),
                    ),
                    const SizedBox(height: 28),
                    const SkeletonBox(width: 120, height: 20, radius: 8),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          const Expanded(child: SkeletonBox(height: 110, radius: 18)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 28),
                    const SkeletonBox(width: double.infinity, height: 84, radius: 20),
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

/// Khung xương lưới GIỜ TRỐNG ở màn Đặt lịch (2 cột, giống ô giờ thật).
class SkeletonSlots extends StatelessWidget {
  final int count;

  const SkeletonSlots({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.5,
        children: [for (var i = 0; i < count; i++) const SkeletonBox(radius: 16)],
      ),
    );
  }
}
