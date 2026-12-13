import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking_models.dart';
import '../main/main_shell.dart';
import 'booking_detail_screen.dart';

/// Màn báo đặt lịch thành công. Đơn mới luôn ở trạng thái "Chờ xác nhận"
/// (pending) cho tới khi chủ studio duyệt.
class BookingSuccessScreen extends StatelessWidget {
  final CreatedBooking booking;
  final String studioName;
  final String setName;

  const BookingSuccessScreen({
    super.key,
    required this.booking,
    required this.studioName,
    required this.setName,
  });

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    const weekdays = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
    // Giờ lấy từ đơn backend trả về (giờ kết thúc = giờ bắt đầu + thời lượng gói)
    final start = booking.startTime;
    final end = booking.endTime;
    final dateText =
        '${weekdays[start.weekday - 1]}, ${_two(start.day)}/${_two(start.month)}/${start.year}';
    final timeText = '${_two(start.hour)}:${_two(start.minute)} – ${_two(end.hour)}:${_two(end.minute)}'
        ' (${Formatters.duration(end.difference(start).inMinutes)})';
    final extra = booking.extraPeopleAmount ?? 0;
    final surcharge = booking.surchargeAmount ?? 0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, size: 40, color: AppColors.statusSuccess),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Đã gửi yêu cầu đặt lịch',
              textAlign: TextAlign.center,
              style: AppFonts.headline,
            ),
            const SizedBox(height: 8),
            const Text(
              'Studio sẽ xem và xác nhận lịch của bạn. Nếu studio chưa phản hồi trong 24 giờ '
              '(hoặc đã tới giờ chụp), yêu cầu sẽ tự huỷ và bạn sẽ nhận được thông báo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.textBody),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          studioName,
                          style: AppFonts.cardTitle,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.statusWarning.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Chờ xác nhận',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusWarning,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Row(label: 'Bối cảnh', value: setName),
                  if (booking.packageName != null) _Row(label: 'Gói', value: booking.packageName!),
                  _Row(label: 'Số người', value: '${booking.numPeople} người'),
                  _Row(label: 'Ngày', value: dateText),
                  _Row(label: 'Giờ', value: timeText),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1, color: AppColors.outline),
                  ),
                  // Chi tiết giá chỉ hiện khi có phụ thu / dịch vụ, để khách thấy vì sao giá khác giá gói
                  if (booking.baseAmount != null &&
                      (extra > 0 || surcharge > 0 || booking.addons.isNotEmpty)) ...[
                    _Row(label: 'Giá gói', value: Formatters.vnd(booking.baseAmount!)),
                    if (extra > 0) _Row(label: 'Người thêm', value: '+${Formatters.vnd(extra)}'),
                    if (surcharge > 0)
                      _Row(label: 'Phụ thu giờ', value: '+${Formatters.vnd(surcharge)}'),
                    for (final a in booking.addons)
                      _Row(label: a.name, value: '+${Formatters.vnd(a.amount)}'),
                  ],
                  _Row(label: 'Tổng tiền', value: Formatters.vnd(booking.totalAmount), strong: true),
                  _Row(label: 'Tiền cọc (30%)', value: Formatters.vnd(booking.depositAmount)),
                ],
              ),
            ),
            if (booking.addons.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Studio sẽ phân công thợ cụ thể khi xác nhận đơn. Bạn xem tên thợ trong mục Lịch hẹn.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
              ),
            ],
            const SizedBox(height: 28),
            // Bước tiếp theo: chuyển cọc (mô phỏng) trong Chi tiết lịch hẹn
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfacePink,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Bước tiếp theo: chuyển khoản cọc ${Formatters.vnd(booking.depositAmount)} cho studio '
                'theo hướng dẫn trong Chi tiết lịch hẹn.',
                style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.textTitle),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingId: booking.id)),
              ),
              child: const Text('Xem hướng dẫn chuyển cọc'),
            ),
            const SizedBox(height: 10),
            // Về khung chính rồi mở thẳng tab Lịch hẹn để theo dõi đơn vừa đặt
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                MainShell.tabRequest.value = MainShell.tabBookings;
              },
              child: const Text('Xem lịch hẹn của tôi'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
                MainShell.tabRequest.value = MainShell.tabHome;
              },
              child: const Text('Về trang chủ'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _Row({required this.label, required this.value, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textFaint)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: strong ? 16 : 14,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.textTitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}