import 'package:url_launcher/url_launcher.dart';

/// Mở trình gọi điện của máy với số [phone] (người dùng vẫn phải tự bấm gọi).
/// Trả về false nếu máy không mở được (vd máy ảo không có ứng dụng Điện thoại).
Future<bool> callPhone(String phone) async {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return false;
  try {
    return await launchUrl(Uri(scheme: 'tel', path: digits));
  } catch (_) {
    return false;
  }
}
