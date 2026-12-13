import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../network/api_client.dart';

/// Chạy khi có thông báo lúc app ở NỀN / ĐÃ ĐÓNG. Thông báo có phần "notification"
/// nên Android/iOS tự hiện lên thanh trạng thái -> ở đây không cần làm gì thêm.
/// Phải là hàm cấp cao nhất + có @pragma để không bị trình biên dịch lược bỏ.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

/// THÔNG BÁO ĐẨY (Firebase Cloud Messaging) — 28/11/2026
///
/// Luồng:
///  1. main(): [init] khởi động Firebase (lỗi/chưa cấu hình -> tắt, app vẫn chạy).
///  2. Đăng nhập xong: [registerForUser] xin quyền thông báo, lấy token của máy,
///     gửi lên backend (POST /users/me/devices). Token đổi -> tự gửi lại.
///  3. Bấm vào thông báo (app nền hoặc đã đóng): gọi [onOpen] để mở đúng màn.
///  4. Đăng xuất: [unregister] xoá token trên backend + trên máy -> máy này thôi nhận.
///
/// Web (trang quản trị) không dùng thông báo đẩy.
class PushMessaging {
  PushMessaging._();

  static bool _ready = false;
  static String? _token;
  static StreamSubscription<String>? _refreshSub;
  static StreamSubscription<RemoteMessage>? _openSub;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      _ready = true;
    } catch (e) {
      debugPrint('[Push] Chưa cấu hình Firebase -> tắt thông báo đẩy: $e');
    }
  }

  /// Gọi khi người dùng (khách / chủ studio) đã đăng nhập.
  /// [onOpen]: xử lý khi người dùng bấm vào 1 thông báo (nhận phần data từ backend).
  static Future<void> registerForUser({
    required void Function(Map<String, dynamic> data) onOpen,
  }) async {
    if (!_ready) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(); // Android 13+ / iOS hỏi quyền
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('[Push] Người dùng từ chối quyền thông báo');
        return;
      }

      _token = await messaging.getToken();
      if (_token != null) await _sendToken(_token!);

      await _refreshSub?.cancel();
      _refreshSub = messaging.onTokenRefresh.listen((t) {
        _token = t;
        _sendToken(t);
      });

      // Bấm thông báo khi app đang chạy nền
      await _openSub?.cancel();
      _openSub = FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpen(m.data));

      // Bấm thông báo khi app ĐÃ ĐÓNG -> app mở lên với thông báo đó
      final initial = await messaging.getInitialMessage();
      if (initial != null) onOpen(initial.data);
    } catch (e) {
      debugPrint('[Push] Không đăng ký được thông báo đẩy: $e');
    }
  }

  /// Gọi TRƯỚC khi xoá token đăng nhập (còn quyền gọi API).
  static Future<void> unregister() async {
    if (!_ready) return;
    await _refreshSub?.cancel();
    await _openSub?.cancel();
    _refreshSub = null;
    _openSub = null;
    final token = _token;
    _token = null;
    try {
      if (token != null) {
        await ApiClient().dio.delete('/users/me/devices', data: {'token': token});
      }
    } on DioException catch (_) {
      // Mất mạng: vẫn xoá token trên máy ở dưới -> Firebase huỷ token, backend tự dọn sau
    }
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }

  static Future<void> _sendToken(String token) async {
    try {
      await ApiClient().dio.post('/users/me/devices', data: {
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
      });
    } on DioException catch (e) {
      debugPrint('[Push] Gửi token lên máy chủ lỗi: ${e.message}');
    }
  }
}
