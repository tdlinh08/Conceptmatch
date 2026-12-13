import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Bảng màu Hanoi Photobooth — hướng "ẢNH LÀ CHÍNH" (chốt 26/11/2026).
///
/// Giao diện dùng màu trung tính (trắng ngà, chữ gần đen) để ảnh concept của studio
/// là thứ nổi bật nhất trên màn hình. Tím mận Night Plum chỉ còn là MÀU NHẤN
/// (nút chính, nút AI, mục đang chọn).
///
/// Giữ nguyên TÊN các hằng số cũ để mọi màn hình tự đổi theo mà không phải sửa.
/// Tỉ lệ tương phản ghi trong comment đo theo WCAG trên nền [background] (#F7F5F2);
/// chuẩn tối thiểu cho chữ thường là 4.5 : 1.
class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // 1. MÀU THƯƠNG HIỆU
  // ---------------------------------------------------------------------------
  static const Color nightPlum = Color(0xFF514254); // màu nhấn duy nhất — 8.6 : 1
  static const Color moonPink = Color(0xFFEDE4EE); // nền tím rất nhạt (thay hồng cũ)
  static const Color dustyMauve = Color(0xFF9C8A9F); // thanh tiến độ, viền nhấn nhẹ

  // ---------------------------------------------------------------------------
  // 2. NỀN VÀ BỀ MẶT
  // ---------------------------------------------------------------------------
  static const Color background = Color(0xFFF7F5F2); // nền toàn app (trắng ngà, gần Cloud Dancer)
  static const Color surface = Color(0xFFFFFFFF); // thẻ, ô nhập, bảng trượt
  static const Color surfaceMuted = Color(0xFFECE8E3); // ảnh chờ tải, track thanh tiến độ
  static const Color surfacePink = Color(0xFFF2ECF3); // nền nhấn nhạt (thông báo chưa đọc, thẻ AI)

  /// Viền thẻ: thẻ trắng trên nền trắng ngà chênh rất ít nên luôn cần viền mảnh này.
  static const Color outline = Color(0x1416131A); // chữ gần đen, alpha 8%
  static const Color outlineStrong = Color(0x2416131A); // alpha 14% — nút viền, chip chưa chọn

  // ---------------------------------------------------------------------------
  // 3. CHỮ
  // ---------------------------------------------------------------------------
  static const Color textTitle = Color(0xFF16131A); // tiêu đề, tên studio, giá — 16.9 : 1
  static const Color textBody = Color(0xFF5C5560); // mô tả, địa chỉ — 6.6 : 1
  static const Color textFaint = Color(0xFF716A74); // nhãn nhỏ, gợi ý — 4.8 : 1
  static const Color textOnImage = Color(0xFFFFFFFF); // chữ đặt trên ảnh (luôn có lớp gradient tối)

  // ---------------------------------------------------------------------------
  // 4. ĐIỂM NHẤN
  // ---------------------------------------------------------------------------
  static const Color primary = textTitle; // nút chính: đen tím (giống bản thiết kế)
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color accentText = Color(0xFF6A4E70); // chữ nhấn: link, nhãn, mục đang chọn — 6.6 : 1

  // ---------------------------------------------------------------------------
  // 5. TRẠNG THÁI
  // ---------------------------------------------------------------------------
  static const Color statusSuccess = Color(0xFF2F7D45); // 4.7 : 1
  static const Color statusError = Color(0xFFA94444); // 5.4 : 1
  static const Color statusWarning = Color(0xFF8A5D0E); // 5.3 : 1
  static const Color ratingGold = Color(0xFFB57D10); // sao trên nền sáng
  static const Color ratingGoldOnImage = Color(0xFFFFC857); // sao trên ảnh tối

  // ---------------------------------------------------------------------------
  // 6. ẢNH: khung chờ ảnh, lớp phủ tối trên ảnh (gom từ các màn về một chỗ —
  //    trước đây mỗi màn tự viết mã màu, còn sót màu hồng của bảng màu cũ).
  // ---------------------------------------------------------------------------
  static const Color placeholderLight = Color(0xFFDDD6CE); // khung chờ ảnh: góc sáng
  static const Color placeholderDark = Color(0xFFB5ABA1); // khung chờ ảnh: góc tối (be xám)
  static const Color placeholderIcon = Color(0xB3FFFFFF); // icon máy ảnh trên khung chờ
  static const Color textOnImageSoft = Color(0xFFE6E0E8); // chữ phụ trên ảnh tối
  static const Color scrimTop = Color(0x73161018); // dải tối 45% đầu ảnh (giờ/pin đọc được)
  static const Color scrimClear = Color(0x00161018); // điểm cuối trong suốt của dải tối
  static const Color scrimBottom = Color(0xEB161018); // đáy thẻ ảnh có chữ (92%)
  static const Color imageChipSoft = Color(0x66161018); // nút tròn trên ảnh (40%)
  static const Color imageChip = Color(0x99161018); // nhãn trên ảnh: "3/12" (60%)
  static const Color imageChipStrong = Color(0xCC161018); // nhãn trên ảnh cần rõ (80%)
  static const Color busyOverlay = Color(0x33000000); // lớp mờ khi đang xử lý
}

/// Hai họ chữ được ĐÓNG GÓI SẴN trong app (thư mục assets/fonts), không tải qua mạng:
/// - Lora   (có chân): tiêu đề, lời chào, tên studio — tạo cảm giác thanh lịch.
/// - Roboto (không chân): nội dung, nút, nhãn, giờ, giá, số liệu — dễ đọc ở cỡ nhỏ.
/// Cả hai đã được cắt gọn chỉ giữ chữ Latin + tiếng Việt để file nhẹ.
class AppFonts {
  AppFonts._();

  static const String serif = 'Lora';
  static const String sans = 'Roboto';

  /// Tiêu đề có chân. Dùng: `Text('Studio', style: AppFonts.title(22))`.
  static TextStyle title(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textTitle,
    bool italic = false,
  }) =>
      TextStyle(
        fontFamily: serif,
        fontSize: size,
        fontWeight: weight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        color: color,
        letterSpacing: -0.2,
        height: 1.2,
      );

  // ---------------------------------------------------------------------------
  // Bậc tiêu đề dùng chung (Lora). Là hằng số `const` nên dùng được trong
  // `const Text(...)`. Số liệu, giá tiền, giờ vẫn dùng Roboto (mặc định).
  // ---------------------------------------------------------------------------

  /// Tên app ở màn Đăng nhập.
  static const TextStyle display = TextStyle(
    fontFamily: serif, fontSize: 32, fontWeight: FontWeight.w500,
    letterSpacing: -0.4, height: 1.15, color: AppColors.textTitle,
  );

  /// Tiêu đề màn chính (tab): "Đã lưu", "Lịch hẹn", "Cá nhân", "Studio của tôi".
  static const TextStyle screenTitle = TextStyle(
    fontFamily: serif, fontSize: 30, fontWeight: FontWeight.w400,
    letterSpacing: -0.3, height: 1.15, color: AppColors.textTitle,
  );

  /// Tên studio / bối cảnh ở đầu màn chi tiết.
  static const TextStyle heroTitle = TextStyle(
    fontFamily: serif, fontSize: 27, fontWeight: FontWeight.w500,
    letterSpacing: -0.3, height: 1.15, color: AppColors.textTitle,
  );

  /// Lời nhắn lớn giữa màn: "Đã gửi yêu cầu đặt lịch", "Có ảnh concept ưng ý?".
  static const TextStyle headline = TextStyle(
    fontFamily: serif, fontSize: 23, fontWeight: FontWeight.w500,
    letterSpacing: -0.2, height: 1.2, color: AppColors.textTitle,
  );

  /// Tiêu đề bảng trượt / hộp thoại: "Bộ lọc", "Đổi mật khẩu", "Từ chối đơn".
  static const TextStyle sheetTitle = TextStyle(
    fontFamily: serif, fontSize: 21, fontWeight: FontWeight.w500,
    letterSpacing: -0.2, height: 1.2, color: AppColors.textTitle,
  );

  /// Tiêu đề mục trong màn: "Bối cảnh", "Gói thuê", "Đánh giá".
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: serif, fontSize: 19, fontWeight: FontWeight.w500,
    letterSpacing: -0.2, height: 1.2, color: AppColors.textTitle,
  );

  /// Tên trên thẻ / tiêu đề khung trống: tên studio trong thẻ, "Chưa lưu studio nào".
  static const TextStyle cardTitle = TextStyle(
    fontFamily: serif, fontSize: 17.5, fontWeight: FontWeight.w500,
    letterSpacing: -0.1, height: 1.25, color: AppColors.textTitle,
  );

  /// Nhãn nhỏ in hoa giãn chữ (eyebrow): "LỊCH HẸN SẮP TỚI".
  static TextStyle eyebrow({Color color = AppColors.textFaint}) => TextStyle(
        fontFamily: sans,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.6,
        color: color,
      );
}

class AppTheme {
  AppTheme._();

  /// Thanh trạng thái Android/iOS: icon TỐI vì nền app sáng.
  static const SystemUiOverlayStyle systemOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// Roboto cho toàn bộ chữ; riêng nhóm display/headline/titleLarge dùng Lora.
  static TextTheme _textTheme(TextTheme base) {
    TextStyle? serif(TextStyle? s, FontWeight w) =>
        s?.copyWith(fontFamily: AppFonts.serif, fontWeight: w, letterSpacing: -0.2);
    final t = base.apply(
      fontFamily: AppFonts.sans,
      bodyColor: AppColors.textTitle,
      displayColor: AppColors.textTitle,
    );
    return t.copyWith(
      displayLarge: serif(t.displayLarge, FontWeight.w400),
      displayMedium: serif(t.displayMedium, FontWeight.w400),
      displaySmall: serif(t.displaySmall, FontWeight.w400),
      headlineLarge: serif(t.headlineLarge, FontWeight.w400),
      headlineMedium: serif(t.headlineMedium, FontWeight.w400),
      headlineSmall: serif(t.headlineSmall, FontWeight.w400),
      titleLarge: serif(t.titleLarge, FontWeight.w500),
    );
  }

  static ThemeData get lightTheme {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _textTheme(base.textTheme);

    const colorScheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.nightPlum,
      onSecondary: AppColors.onPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textTitle,
      onSurfaceVariant: AppColors.textBody,
      surfaceContainerHighest: AppColors.surfaceMuted,
      outline: AppColors.outlineStrong,
      outlineVariant: AppColors.outline,
      error: AppColors.statusError,
      onError: AppColors.onPrimary,
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent, // để AppBackground hiện qua
      textTheme: textTheme,
      iconTheme: const IconThemeData(color: AppColors.textTitle),
      dividerColor: AppColors.outline,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.textTitle,
        systemOverlayStyle: systemOverlay,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.serif,
          color: AppColors.textTitle,
          fontSize: 21,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
        ),
      ),

      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.outline),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.surfaceMuted,
          disabledForegroundColor: AppColors.textFaint,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 26),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppFonts.sans,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textTitle,
          side: const BorderSide(color: AppColors.outlineStrong),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: AppFonts.sans,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentText,
          textStyle: const TextStyle(
            fontFamily: AppFonts.sans,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.surfaceMuted,
        checkmarkColor: AppColors.onPrimary,
        labelStyle: TextStyle(
          fontFamily: AppFonts.sans,
          color: AppColors.textTitle,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: AppFonts.sans,
          color: AppColors.onPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        side: BorderSide(color: AppColors.outlineStrong),
        shape: StadiumBorder(),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        showCheckmark: false,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          color: AppColors.textFaint,
          fontSize: 14,
        ),
        labelStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          color: AppColors.textBody,
          fontSize: 14,
        ),
        prefixIconColor: AppColors.textFaint,
        suffixIconColor: AppColors.textFaint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.nightPlum, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.statusError),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.statusError, width: 1.5),
        ),
      ),

      // Thanh điều hướng của APP CHỦ STUDIO (13/12/2026): nền trắng, mục đang chọn có
      // viên thuốc tím nhạt + icon tím mận, chữ Roboto 11.5 — đồng bộ với app khách.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: AppColors.surfacePink,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected) ? AppColors.nightPlum : AppColors.textFaint,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppFonts.sans,
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
            color: states.contains(WidgetState.selected) ? AppColors.textTitle : AppColors.textFaint,
          ),
        ),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.nightPlum,
        textColor: AppColors.onPrimary,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.textTitle,
        unselectedItemColor: AppColors.textFaint,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.textTitle,
        contentTextStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          color: AppColors.onPrimary,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.nightPlum,
        linearTrackColor: AppColors.surfaceMuted,
      ),
    );
  }
}
