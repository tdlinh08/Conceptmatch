import '../core/constants/api_constants.dart';
import '../core/utils/formatters.dart';
import 'booking_models.dart';

/// Tab quản lý đơn của chủ studio (khớp tham số group của GET /bookings/studio).
enum OwnerBookingTab {
  pending('pending', 'Chờ xác nhận'),
  upcoming('upcoming', 'Sắp tới'),
  past('past', 'Đã xong');

  const OwnerBookingTab(this.group, this.label);
  final String group;
  final String label;
}

/// 1 đơn trong danh sách của chủ studio (GET /bookings/studio).
class OwnerBookingItem {
  final String id;
  final String studioId;
  final String studioName;
  final String setName;
  final String? packageName;
  final int numPeople;
  final String customerName;
  final String? customerAvatar;
  final DateTime startTime;
  final DateTime endTime;
  final double totalAmount;
  final String status;
  final String? specialNote;
  final String? cancelReason;
  final List<BookingAddonLine> addons;

  /// 13/12/2026: SĐT khách + trạng thái cọc (unpaid | claimed | received)
  final String? contactPhone;
  final String depositStatus;

  OwnerBookingItem({
    required this.id,
    required this.studioId,
    required this.studioName,
    required this.setName,
    this.packageName,
    required this.numPeople,
    required this.customerName,
    this.customerAvatar,
    required this.startTime,
    required this.endTime,
    required this.totalAmount,
    required this.status,
    this.specialNote,
    this.cancelReason,
    required this.addons,
    this.contactPhone,
    this.depositStatus = 'unpaid',
  });

  bool get _isCancelled => const ['cancelled', 'rejected', 'expired'].contains(status);

  /// Khách báo đã chuyển cọc, studio chưa xác nhận -> nhắc chủ studio kiểm tra tài khoản
  bool get depositNeedsCheck => depositStatus == 'claimed';

  /// Đơn đã huỷ nhưng studio đã nhận cọc -> cần liên hệ khách để hoàn cọc
  bool get needsDepositRefund => _isCancelled && depositStatus == 'received';

  /// Nhãn cọc trên thẻ đơn (đơn đã huỷ thì nhắc hoàn cọc / kiểm tra để hoàn)
  String get depositLabel {
    if (depositStatus == 'received') {
      return _isCancelled ? 'Đã nhận cọc · cần hoàn cọc' : 'Đã nhận cọc';
    }
    if (depositStatus == 'claimed') {
      return _isCancelled
          ? 'Khách báo đã chuyển cọc · kiểm tra để hoàn'
          : 'Khách báo đã chuyển cọc — kiểm tra';
    }
    return 'Chưa chuyển cọc';
  }

  /// Đơn còn hiệu lực nhưng đã qua giờ (studio chưa xử lý).
  bool get isOverdue {
    final now = DateTime.now();
    if (status == 'pending') return !startTime.isAfter(now); // quá giờ bắt đầu: không xác nhận được nữa
    if (status == 'confirmed' || status == 'checked_in') return endTime.isBefore(now);
    return false;
  }

  /// Nhãn hiển thị (dùng chung BookingStatusBadge): đơn chờ quá giờ -> "Quá hạn",
  /// đơn đã xác nhận quá giờ kết thúc -> "Chờ cập nhật".
  String get displayStatus {
    if (!isOverdue) return status;
    return status == 'pending' ? 'expired' : 'awaiting_update';
  }

  /// Đơn có dịch vụ chưa phân công người.
  bool get needsStaff => addons.any((a) => a.staffName == null);

  factory OwnerBookingItem.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] as Map<String, dynamic>? ?? const {};
    return OwnerBookingItem(
      id: json['id'] as String,
      studioId: json['studio_id'] as String,
      studioName: json['studio_name'] as String,
      setName: json['set_name'] as String,
      packageName: json['package_name'] as String?,
      numPeople: json['num_people'] as int? ?? 1,
      customerName: customer['full_name'] as String? ?? 'Khách',
      customerAvatar: ApiConstants.mediaUrl(customer['avatar_url'] as String?),
      startTime: DateTime.parse(json['start_time'] as String).toLocal(),
      endTime: DateTime.parse(json['end_time'] as String).toLocal(),
      totalAmount: Formatters.money(json['total_amount']),
      status: json['status'] as String,
      specialNote: json['special_note'] as String?,
      cancelReason: json['cancel_reason'] as String?,
      addons: BookingAddonLine.listFrom(json['addons']),
      contactPhone: json['contact_phone'] as String?,
      depositStatus: json['deposit_status'] as String? ?? 'unpaid',
    );
  }
}

/// Người rảnh cho 1 dịch vụ của đơn (GET /bookings/:id/available-staff).
class StaffChoice {
  final String id;
  final String fullName;
  final String? phone;
  StaffChoice({required this.id, required this.fullName, this.phone});
}

class AvailableStaffLine {
  final String name; // tên dịch vụ, vd "Thợ ảnh chụp"
  final String role; // photographer | makeup
  final List<StaffChoice> staff;

  AvailableStaffLine({required this.name, required this.role, required this.staff});

  factory AvailableStaffLine.fromJson(Map<String, dynamic> json) => AvailableStaffLine(
        name: json['name'] as String,
        role: json['role'] as String,
        staff: (json['staff'] as List? ?? const [])
            .map((e) => e as Map<String, dynamic>)
            .map((e) => StaffChoice(
                  id: e['id'] as String,
                  fullName: e['full_name'] as String,
                  phone: e['phone'] as String?,
                ))
            .toList(),
      );
}
