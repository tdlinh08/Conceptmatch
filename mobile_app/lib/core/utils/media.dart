import '../constants/api_constants.dart';

/// Các độ rộng ảnh thu nhỏ mà backend chấp nhận (khớp THUMB_WIDTHS ở
/// backend/src/media/media.util.ts). Gửi độ rộng khác -> backend trả ảnh gốc.
class ThumbSize {
  ThumbSize._();

  static const int tiny = 160; // ảnh đại diện tròn, avatar trong chat
  static const int small = 320; // ô ảnh nhỏ 60–100 px, lưới album
  static const int medium = 480; // thẻ studio, ô lưới 2 cột
  static const int large = 720; // ảnh bìa nửa màn hình
  static const int full = 1080; // ảnh rộng hết màn hình (carousel chi tiết)
}

/// Địa chỉ ảnh thu nhỏ: thêm `?w=<độ rộng>` cho ảnh lưu trên máy chủ (/uploads/...).
///
/// - [path] có thể là "/uploads/..." (tương đối) hoặc địa chỉ đầy đủ.
/// - Ảnh ngoài (ảnh Google, link khác) hoặc [width] = null -> giữ nguyên, không thêm gì.
/// - Ảnh nhỏ do backend tạo bằng sharp (WEBP), xem thumbnail.middleware.ts.
String? thumbUrl(String? path, int? width) {
  final url = ApiConstants.mediaUrl(path);
  if (url == null || width == null) return url;
  if (!url.contains('/uploads/') || url.contains('?')) return url;
  return '$url?w=$width';
}
