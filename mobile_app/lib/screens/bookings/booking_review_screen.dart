import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/booking_models.dart';
import '../../models/studio_detail_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bookings_provider.dart';

/// Kết quả trả về màn Đặt lịch: đặt thành công (kèm đơn), hoặc giờ vừa bị người khác đặt.
class BookingReviewResult {
  final CreatedBooking? booking;
  final String? slotTakenMessage;

  const BookingReviewResult.created(CreatedBooking this.booking) : slotTakenMessage = null;
  const BookingReviewResult.slotTaken(String this.slotTakenMessage) : booking = null;
}

/// Bước "XEM LẠI ĐƠN" trước khi gửi (13/12/2026):
/// tóm tắt lịch + bảng giá chi tiết + SĐT liên hệ (bắt buộc) + quy định cọc / huỷ.
/// Trước đây bấm "Đặt lịch" là gửi luôn, khách chỉ thấy giá chi tiết SAU khi đã đặt.
class BookingReviewScreen extends StatefulWidget {
  final StudioDetailModel studio;
  final StudioSetModel set;
  final RentalPackageModel package;
  final DateTime date;
  final AvailableSlot slot;
  final int people;
  final List<AddonServiceModel> addons;
  final double addonsAmount;
  final String note;

  const BookingReviewScreen({
    super.key,
    required this.studio,
    required this.set,
    required this.package,
    required this.date,
    required this.slot,
    required this.people,
    required this.addons,
    required this.addonsAmount,
    required this.note,
  });

  @override
  State<BookingReviewScreen> createState() => _BookingReviewScreenState();
}

class _BookingReviewScreenState extends State<BookingReviewScreen> {
  static const double _depositRatio = 0.3; // khớp DEPOSIT_RATIO trong backend
  static final _phoneRegex = RegExp(r'^(\+84|0)\d{9,10}$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phone;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    // Tự điền SĐT đã dùng lần trước (backend lưu vào hồ sơ sau mỗi lần đặt)
    _phone = TextEditingController(text: context.read<AuthProvider>().currentUser?.phone ?? '');
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  static String _clean(String v) => v.replaceAll(RegExp(r'[\s.\-()]'), '');

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final phone = _clean(_phone.text);
    setState(() => _submitting = true);
    try {
      final booking = await context.read<BookingsProvider>().createBooking(
            packageId: widget.package.id,
            date: widget.date,
            startTime: widget.slot.start,
            numPeople: widget.people,
            contactPhone: phone,
            addonIds: [for (final a in widget.addons) a.id],
            note: widget.note,
          );
      if (!mounted) return;
      context.read<AuthProvider>().rememberPhone(phone);
      Navigator.of(context).pop(BookingReviewResult.created(booking));
    } on BookingException catch (e) {
      if (!mounted) return;
      if (e.isSlotTaken) {
        // Giờ vừa có người đặt -> quay lại màn chọn giờ để tải lại lịch trống
        Navigator.of(context).pop(BookingReviewResult.slotTaken(e.message));
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.package;
    final slot = widget.slot;
    // Bảng giá: tổng lấy đúng từ backend (slot.price); các dòng còn lại tính lại để giải thích
    final base = p.price;
    final extraPeople = (widget.people - p.includedPeople).clamp(0, 100);
    final extra = extraPeople * p.extraPersonFee;
    final surcharge = (slot.price - base - extra - widget.addonsAmount).clamp(0, double.infinity);
    final deposit = ((slot.price * _depositRatio) / 1000).round() * 1000.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Xem lại đơn')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(widget.studio.name, style: AppFonts.heroTitle),
            const SizedBox(height: 4),
            Text(
              '${widget.set.name} · ${p.name}',
              style: const TextStyle(fontSize: 14, color: AppColors.textBody),
            ),
            const SizedBox(height: 20),
            _Card(
              children: [
                _Line(icon: Icons.event_outlined, text: _dateLabel(widget.date)),
                _Line(
                  icon: Icons.schedule_rounded,
                  text: '${slot.start} – ${slot.end} (${Formatters.duration(p.durationMinutes)})',
                ),
                _Line(icon: Icons.groups_outlined, text: '${widget.people} người'),
                for (final a in widget.addons)
                  _Line(
                    icon: a.role == 'makeup' ? Icons.brush_outlined : Icons.photo_camera_outlined,
                    text: a.name,
                  ),
                if (widget.note.trim().isNotEmpty)
                  _Line(icon: Icons.sticky_note_2_outlined, text: widget.note.trim()),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Chi tiết giá', style: AppFonts.sectionTitle),
            const SizedBox(height: 10),
            _Card(
              children: [
                _Price(label: 'Giá gói (${p.includedPeople} người)', value: base),
                if (extra > 0) _Price(label: 'Thêm $extraPeople người', value: extra, plus: true),
                if (surcharge >= 1000)
                  _Price(label: 'Phụ thu giờ (+${slot.surchargePct}%)', value: surcharge.toDouble(), plus: true),
                if (widget.addonsAmount > 0)
                  _Price(label: 'Dịch vụ thêm', value: widget.addonsAmount, plus: true),
                const Divider(height: 20),
                _Price(label: 'Tổng tiền', value: slot.price, strong: true),
                _Price(label: 'Đặt cọc 30%', value: deposit),
                _Price(label: 'Trả tại studio', value: slot.price - deposit),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Số điện thoại liên hệ', style: AppFonts.sectionTitle),
            const SizedBox(height: 4),
            const Text(
              'Studio sẽ gọi số này khi cần xác nhận lịch. Lần sau app tự điền sẵn.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textFaint),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Ví dụ: 0901234567',
                prefixIcon: Icon(Icons.call_outlined),
              ),
              validator: (v) {
                final t = _clean(v ?? '');
                if (t.isEmpty) return 'Vui lòng nhập số điện thoại';
                if (!_phoneRegex.hasMatch(t)) return 'Số điện thoại chưa đúng (vd 0901234567)';
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            const _Policy(
              icon: Icons.account_balance_outlined,
              text: 'Sau khi gửi, bạn chuyển khoản cọc 30% theo hướng dẫn trong Chi tiết lịch hẹn. '
                  'Phần còn lại thanh toán tại studio.',
            ),
            const _Policy(
              icon: Icons.hourglass_bottom_rounded,
              text: 'Studio xác nhận trong vòng 24 giờ; quá hạn yêu cầu tự huỷ.',
            ),
            const _Policy(
              icon: Icons.event_busy_outlined,
              text: 'Bạn tự huỷ được khi đơn đang chờ xác nhận, hoặc đã xác nhận nhưng còn ít nhất '
                  '24 giờ trước giờ chụp.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                    )
                  : Text('Gửi yêu cầu đặt lịch · ${Formatters.vnd(slot.price)}'),
            ),
          ),
        ),
      ),
    );
  }

  static String _dateLabel(DateTime d) {
    const weekdays = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];
    return '${weekdays[d.weekday - 1]}, ${d.day}/${d.month}/${d.year}';
  }
}

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Line({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textFaint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.textTitle)),
          ),
        ],
      ),
    );
  }
}

class _Price extends StatelessWidget {
  final String label;
  final double value;
  final bool strong;
  final bool plus;
  const _Price({required this.label, required this.value, this.strong = false, this.plus = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: strong ? 16 : 14,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
      color: strong ? AppColors.textTitle : AppColors.textBody,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text('${plus ? '+' : ''}${Formatters.vnd(value)}', style: style),
        ],
      ),
    );
  }
}

class _Policy extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Policy({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.accentText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.textBody)),
          ),
        ],
      ),
    );
  }
}
