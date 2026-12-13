import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/skeleton.dart';
import '../../models/owner_booking_model.dart';
import '../../providers/owner_bookings_provider.dart';
import '../../providers/owner_studios_provider.dart' show OwnerActionException;
import '../bookings/widgets/booking_status_badge.dart';
import 'owner_booking_detail_screen.dart';

/// LỊCH THEO NGÀY của chủ studio (13/12/2026): chọn 1 ngày -> mọi đơn trong ngày xếp theo
/// giờ (gộp các studio, hoặc theo studio đang lọc ở màn Lịch đặt). Đơn đã huỷ / từ chối
/// hiện mờ ở cuối để chủ studio vẫn biết khung giờ nào vừa được trả lại.
class OwnerScheduleScreen extends StatefulWidget {
  const OwnerScheduleScreen({super.key});

  @override
  State<OwnerScheduleScreen> createState() => _OwnerScheduleScreenState();
}

class _OwnerScheduleScreenState extends State<OwnerScheduleScreen> {
  static const _daysBefore = 7; // xem lại 1 tuần trước
  static const _daysAfter = 60; // khách đặt trước tối đa 60 ngày
  static const _dayWidth = 52.0;
  static const _dayGap = 8.0;
  static const _inactive = ['cancelled', 'rejected', 'expired'];

  late final DateTime _today;
  late DateTime _day;
  final _strip = ScrollController();
  List<OwnerBookingItem>? _items;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _day = _today;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Dải ngày bắt đầu ở "hôm nay" (không phải 7 ngày trước)
      if (_strip.hasClients) _strip.jumpTo(_daysBefore * (_dayWidth + _dayGap));
      _load();
    });
  }

  @override
  void dispose() {
    _strip.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await context.read<OwnerBookingsProvider>().fetchDay(_day);
      if (!mounted || id != _requestId) return;
      // Đơn còn hiệu lực trước, đơn đã huỷ xuống cuối
      items.sort((a, b) {
        final ia = _inactive.contains(a.status) ? 1 : 0;
        final ib = _inactive.contains(b.status) ? 1 : 0;
        return ia != ib ? ia - ib : a.startTime.compareTo(b.startTime);
      });
      setState(() => _items = items);
    } on OwnerActionException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e.message);
    }
  }

  void _select(DateTime day) {
    if (DateUtils.isSameDay(day, _day)) return;
    setState(() => _day = day);
    _load();
  }

  Future<void> _open(OwnerBookingItem b) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OwnerBookingDetailScreen(bookingId: b.id)),
    );
    if (mounted) _load(); // có thể vừa xác nhận / check-in
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final active = items?.where((b) => !_inactive.contains(b.status)).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch theo ngày')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 72, child: _buildStrip()),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                Expanded(child: Text(Formatters.dateLabel(_day), style: AppFonts.sectionTitle)),
                if (items != null)
                  Text(
                    active == 0 ? 'Trống lịch' : '$active lịch chụp',
                    style: const TextStyle(fontSize: 13, color: AppColors.textBody),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildStrip() {
    const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    return ListView.separated(
      controller: _strip,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _daysBefore + _daysAfter,
      separatorBuilder: (_, _) => const SizedBox(width: _dayGap),
      itemBuilder: (context, i) {
        final day = _today.add(Duration(days: i - _daysBefore));
        final selected = DateUtils.isSameDay(day, _day);
        final isToday = DateUtils.isSameDay(day, _today);
        return Semantics(
          button: true,
          selected: selected,
          label: 'Ngày ${day.day} tháng ${day.month}',
          excludeSemantics: true,
          child: Material(
            color: selected ? AppColors.primary : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: selected ? BorderSide.none : const BorderSide(color: AppColors.outline),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => _select(day),
              child: SizedBox(
                width: _dayWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isToday ? 'Nay' : (day.day == 1 ? 'Th${day.month}' : weekdays[day.weekday - 1]),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: selected ? AppColors.onPrimary : AppColors.textFaint,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.onPrimary : AppColors.textTitle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildList() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: AppColors.textBody)),
            TextButton(onPressed: _load, child: const Text('Thử lại')),
          ],
        ),
      );
    }
    final items = _items;
    if (items == null) return const SkeletonList(count: 4, thumbSize: 48);
    return RefreshIndicator(
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(36, 60, 36, 40),
              children: const [
                Icon(Icons.event_available_outlined, size: 40, color: AppColors.textFaint),
                SizedBox(height: 12),
                Text(
                  'Không có lịch chụp nào trong ngày này.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: AppColors.textBody),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _TimelineRow(
                booking: items[i],
                inactive: _inactive.contains(items[i].status),
                onTap: () => _open(items[i]),
              ),
            ),
    );
  }
}

/// Một dòng trên dòng thời gian: cột giờ bên trái + thẻ đơn bên phải.
class _TimelineRow extends StatelessWidget {
  final OwnerBookingItem booking;
  final bool inactive;
  final VoidCallback onTap;

  const _TimelineRow({required this.booking, required this.inactive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Opacity(
      opacity: inactive ? 0.5 : 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Formatters.hm(b.startTime),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textTitle,
                    ),
                  ),
                  Text(
                    Formatters.hm(b.endTime),
                    style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: b.status == 'pending' ? AppColors.accentText : AppColors.outline,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              b.customerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textTitle,
                              ),
                            ),
                          ),
                          BookingStatusBadge(status: b.displayStatus),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [b.setName, if (b.packageName != null) b.packageName!, '${b.numPeople} người']
                            .join(' · '),
                        style: const TextStyle(fontSize: 13, color: AppColors.textBody),
                      ),
                      Text(
                        b.studioName,
                        style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                      ),
                      if (b.depositNeedsCheck || b.needsDepositRefund) ...[
                        const SizedBox(height: 4),
                        Text(
                          b.depositLabel,
                          style: const TextStyle(fontSize: 12, color: AppColors.statusWarning),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
