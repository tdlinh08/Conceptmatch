import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/media.dart';
export '../utils/media.dart' show ThumbSize, thumbUrl;

/// ẢNH MẠNG CÓ BỘ NHỚ ĐỆM + ẢNH THU NHỎ (28/11/2026)
///
/// Thay cho `Image.network` ở mọi màn hình:
/// - Lưu ảnh vào bộ nhớ máy (cached_network_image): mở lại màn hình không tải lại ảnh,
///   cuộn danh sách mượt hơn, tốn ít dữ liệu di động hơn.
/// - [thumb]: xin backend bản thu nhỏ đúng cỡ cần hiển thị (xem [ThumbSize]),
///   thay vì tải ảnh gốc vài MB cho một ô ảnh 80 px.
/// - Khi đang tải: khung xám (hoặc [placeholder]); lỗi: [error] (mặc định biểu tượng ảnh hỏng).
class AppImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Alignment alignment;

  /// Độ rộng ảnh thu nhỏ (một trong [ThumbSize]); null = ảnh gốc.
  final int? thumb;
  final Widget? placeholder;
  final Widget? error;

  const AppImage(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.thumb,
    this.placeholder,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final src = thumbUrl(url, thumb);
    final fallback = error ?? const _BrokenImage();
    if (src == null) return SizedBox(width: width, height: height, child: fallback);

    return CachedNetworkImage(
      imageUrl: src,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      fadeInDuration: const Duration(milliseconds: 220),
      fadeOutDuration: const Duration(milliseconds: 120),
      placeholder: (context, _) =>
          placeholder ?? const ColoredBox(color: AppColors.surfaceMuted),
      errorWidget: (context, _, _) => fallback,
    );
  }
}

/// Dùng ở chỗ cần ImageProvider (CircleAvatar.foregroundImage, DecorationImage…).
ImageProvider? appImageProvider(String? url, {int? thumb}) {
  final src = thumbUrl(url, thumb);
  return src == null ? null : CachedNetworkImageProvider(src);
}

class _BrokenImage extends StatelessWidget {
  const _BrokenImage();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceMuted,
      child: Center(
        child: Icon(Icons.image_not_supported_outlined, color: AppColors.textFaint, size: 22),
      ),
    );
  }
}
