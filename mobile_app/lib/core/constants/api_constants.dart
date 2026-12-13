/// Địa chỉ Backend NestJS.
///
/// Mặc định dùng `localhost` để KHÔNG phải đổi IP mỗi lần đổi mạng:
/// - Flutter Web (trang quản trị) chạy trên chính máy tính -> localhost là đúng.
/// - Điện thoại / máy ảo Android: chạy `adb reverse tcp:3000 tcp:3000` (script run_app.ps1
///   làm sẵn) để "localhost:3000" trên điện thoại được chuyển qua USB về máy tính.
///
/// Khi cần chạy qua Wi-Fi (không cắm cáp) hoặc trỏ tới máy chủ thật, truyền địa chỉ lúc chạy:
///   flutter run --dart-define=API_URL=http://192.168.1.10:3000/api/v1
class ApiConstants {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:3000/api/v1',
  );

  /// Ảnh lưu trên máy chủ dạng "/uploads/avatars/abc.jpg" -> ghép thành địa chỉ đầy đủ
  /// theo đúng máy chủ trong baseUrl. Link đầy đủ sẵn (ảnh Google) thì giữ nguyên.
  static String? mediaUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    return '${Uri.parse(baseUrl).origin}$path';
  }
}