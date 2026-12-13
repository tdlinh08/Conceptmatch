import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_image.dart';
import '../../models/admin_models.dart';
import '../../models/stats_models.dart';
import '../../providers/admin_provider.dart';
import '../../providers/owner_studios_provider.dart' show OwnerActionException;
import 'admin_studio_detail_screen.dart';
import 'admin_ui.dart';

/// Trang TỔNG QUAN của web quản trị — theo bản thiết kế 26/11/2026 (khung 1440×840).
///
///  Hàng 1: 4 ô số liệu (số nét mảnh).
///  Hàng 2: Hồ sơ studio chờ duyệt (có ảnh bìa)  |  Biểu đồ đơn đặt 30 ngày.
///  Hàng 3: Báo cáo vi phạm cần xử lý             |  Concept được đặt nhiều.
///  Hàng 4: Đơn tháng này theo trạng thái          |  Studio được đặt nhiều nhất.
/// Màn hẹp (điện thoại) -> các khối xếp chồng.
class AdminDashboardPage extends StatefulWidget {
  final VoidCallback onOpenPending; // -> trang Studio (tab chờ duyệt)
  final VoidCallback? onOpenReports; // -> trang Báo cáo

  const AdminDashboardPage({super.key, required this.onOpenPending, this.onOpenReports});

  @override
  State<AdminDashboardPage> createState() => AdminDashboardPageState();
}

class AdminDashboardPageState extends State<AdminDashboardPage> {
  AdminDashboard? _d;
  String? _error;
  List<AdminStudioRow> _pending = const [];
  List<ReportRow> _reports = const [];
  StatsReport? _stats;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final admin = context.read<AdminProvider>();
    try {
      final d = await admin.dashboard();
      if (mounted) {
        setState(() {
          _d = d;
          _error = null;
        });
      }
    } on OwnerActionException catch (e) {
      if (mounted) setState(() => _error = e.message);
      return;
    }
    // Các khối phụ: lỗi khối nào thì khối đó trống, không chặn cả trang
    await Future.wait([
      admin
          .studios(status: 'pending', limit: 3)
          .then((r) => _pending = r.page.items)
          .catchError((_) => _pending),
      admin
          .reports(status: 'pending', limit: 3)
          .then((r) => _reports = r.items)
          .catchError((_) => _reports),
      admin.stats('30d').then<StatsReport?>((r) => _stats = r).catchError((_) => _stats),
    ]);
    if (mounted) setState(() {});
  }

  Future<void> _openStudio(AdminStudioRow s) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AdminStudioDetailScreen(studioId: s.id)),
    );
    if (changed == true && mounted) load();
  }

  static const _statusLabels = {
    'pending': 'Chờ xác nhận',
    'confirmed': 'Đã xác nhận',
    'checked_in': 'Đang chụp',
    'completed': 'Hoàn thành',
    'rejected': 'Studio từ chối',
    'cancelled': 'Khách huỷ',
    'no_show': 'Khách không đến',
    'expired': 'Hết hạn xác nhận',
  };

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: load, child: const Text('Thử lại')),
                ],
              ),
      );
    }
    final monthTotal = d.bookingsThisMonth.values.fold(0, (a, b) => a + b);
    final now = DateTime.now();
    final greeting = now.hour < 11
        ? 'Chào buổi sáng'
        : now.hour < 13
            ? 'Chào buổi trưa'
            : now.hour < 18
                ? 'Chào buổi chiều'
                : 'Chào buổi tối';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(30, 26, 30, 40),
          children: [
            // ---- Đầu trang ----
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_dateEyebrow(now), style: AppFonts.eyebrow()),
                      const SizedBox(height: 6),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$greeting, '),
                            const TextSpan(
                              text: 'Quản trị viên',
                              style: TextStyle(
                                fontStyle: FontStyle.italic,
                                color: AppColors.accentText,
                              ),
                            ),
                          ],
                        ),
                        style: AppFonts.title(28),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tải lại',
                  onPressed: load,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ---- Hàng 1: 4 ô số liệu ----
            _KpiRow(
              children: [
                _Kpi(
                  label: 'Đơn đặt hôm nay',
                  value: '${d.bookingsToday}',
                  hint: '$monthTotal đơn trong tháng',
                ),
                _Kpi(
                  label: 'Giá trị đơn hoàn thành tháng này',
                  value: _compactMoney(d.revenueThisMonth),
                  hint: Formatters.vnd(d.revenueThisMonth),
                ),
                _Kpi(
                  label: 'Studio hoạt động',
                  value: '${d.activeStudios}',
                  hint: d.pendingStudios > 0
                      ? '${d.pendingStudios} hồ sơ chờ duyệt'
                      : 'Không có hồ sơ chờ',
                  emphasize: d.pendingStudios > 0,
                  onTap: widget.onOpenPending,
                ),
                _Kpi(
                  label: 'Tài khoản',
                  value: '${d.totalUsers}',
                  hint: '+${d.newUsersThisMonth} tháng này · '
                      '${d.usersByRole['studio_owner'] ?? 0} chủ studio',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ---- Hàng 2 ----
            _TwoCols(
              left: _PendingStudios(
                rows: _pending,
                total: d.pendingStudios,
                overdue: d.pendingOverdue,
                onOpen: _openStudio,
                onSeeAll: widget.onOpenPending,
              ),
              right: _BookingsChart(stats: _stats),
            ),
            // ---- Hàng 3 ----
            _TwoCols(
              left: _Reports(rows: _reports, total: d.pendingReports, onOpen: widget.onOpenReports),
              right: _RankBars(
                title: 'Concept được đặt nhiều',
                subtitle: '30 ngày qua',
                rows: _stats?.topConcepts.take(5).toList() ?? const [],
              ),
            ),
            // ---- Hàng 4 ----
            _TwoCols(
              left: _BookingsByStatus(counts: d.bookingsThisMonth, labels: _statusLabels),
              right: _TopStudios(rows: d.topStudios),
            ),
          ],
        ),
      ),
    );
  }

  static String _dateEyebrow(DateTime d) {
    const days = ['THỨ HAI', 'THỨ BA', 'THỨ TƯ', 'THỨ NĂM', 'THỨ SÁU', 'THỨ BẢY', 'CHỦ NHẬT'];
    return '${days[d.weekday - 1]} · ${fmtDate(d)}';
  }

  /// 96 200 000 -> "96,2 tr";  1 250 000 000 -> "1,25 tỷ";  dưới 1 triệu -> "850.000đ".
  static String _compactMoney(double v) {
    String dec(double x, int digits) =>
        x.toStringAsFixed(digits).replaceAll(RegExp(r'\.?0+$'), '').replaceAll('.', ',');
    if (v >= 1e9) return '${dec(v / 1e9, 2)} tỷ';
    if (v >= 1e6) return '${dec(v / 1e6, 1)} tr';
    return Formatters.vnd(v);
  }
}

// =============================================================================
// Khối giao diện
// =============================================================================

/// Hàng ô số liệu: rộng >= 900 -> 4 ô bằng nhau dàn hết chiều ngang; hẹp hơn -> 2 cột;
/// rất hẹp (< 480) -> 1 cột. Các ô trong 1 hàng cao bằng nhau, khe 16 như các khung dưới.
class _KpiRow extends StatelessWidget {
  final List<Widget> children;
  const _KpiRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 480 ? 2 : 1);
        final rows = <Widget>[];
        for (var start = 0; start < children.length; start += cols) {
          if (rows.isNotEmpty) rows.add(const SizedBox(height: 16));
          rows.add(IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cols; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  Expanded(
                    child: start + i < children.length ? children[start + i] : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ));
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
      },
    );
  }
}

/// 2 khối cạnh nhau (rộng) hoặc chồng lên nhau (hẹp). Hai khối cao bằng nhau.
class _TwoCols extends StatelessWidget {
  final Widget left;
  final Widget right;

  const _TwoCols({required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 900) return Column(children: [left, right]);
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 2 cột BẰNG NHAU, khe 16 = khe giữa các ô số liệu -> mép khung thẳng hàng
              // với mép ô số liệu thứ 2 / thứ 3 ở hàng trên.
              Expanded(child: left),
              const SizedBox(width: 16),
              Expanded(child: right),
            ],
          ),
        );
      },
    );
  }
}

/// Khung trắng viền mảnh + tiêu đề Lora (dùng riêng cho trang tổng quan).
class _Panel extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  const _Panel({required this.title, this.subtitle, this.trailing, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.title(19)),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final bool emphasize;
  final VoidCallback? onTap;

  const _Kpi({
    required this.label,
    required this.value,
    required this.hint,
    this.emphasize = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.eyebrow()),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    fontFamily: AppFonts.sans,
                    fontSize: 38,
                    height: 1,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -1,
                    color: AppColors.textTitle,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: emphasize ? AppColors.accentText : AppColors.textFaint,
                  fontWeight: emphasize ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "gửi 3 giờ trước", "gửi 2 ngày trước"
String _ago(DateTime t) {
  final m = DateTime.now().difference(t).inMinutes;
  if (m < 60) return '${m < 1 ? 1 : m} phút trước';
  if (m < 60 * 24) return '${m ~/ 60} giờ trước';
  return '${m ~/ (60 * 24)} ngày trước';
}

class _PendingStudios extends StatelessWidget {
  final List<AdminStudioRow> rows;
  final int total;
  final int overdue;
  final void Function(AdminStudioRow) onOpen;
  final VoidCallback onSeeAll;

  const _PendingStudios({
    required this.rows,
    required this.total,
    required this.overdue,
    required this.onOpen,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Hồ sơ studio chờ duyệt',
      subtitle: overdue > 0 ? '$overdue hồ sơ đã chờ quá 24 giờ' : null,
      trailing: total > 0
          ? TextButton(onPressed: onSeeAll, child: Text('Xem tất cả $total ›'))
          : null,
      children: [
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('Không có hồ sơ nào chờ duyệt.', style: TextStyle(color: AppColors.textBody)),
          )
        else
          for (final s in rows)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.outline)),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AppImage(s.coverImage, width: 60, height: 60, thumb: ThumbSize.small),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.title(16)),
                        const SizedBox(height: 2),
                        Text(
                          '${s.district} · ${s.setCount} bối cảnh · gửi ${_ago(s.waitingSince ?? s.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.textFaint),
                        ),
                      ],
                    ),
                  ),
                  if (s.overdue)
                    Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0x1AB4533E),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Quá 24 giờ',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF9A4532)),
                      ),
                    ),
                  FilledButton(
                    onPressed: () => onOpen(s),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                        fontFamily: AppFonts.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: const Text('Xem & duyệt'),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Biểu đồ vùng: số đơn mỗi ngày trong 30 ngày (GET /stats/admin?range=30d).
class _BookingsChart extends StatelessWidget {
  final StatsReport? stats;

  const _BookingsChart({required this.stats});

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final series = s?.series ?? const <StatBucket>[];
    return _Panel(
      title: 'Đơn đặt 30 ngày',
      subtitle: s == null ? 'Đang tải…' : '${s.bookings} đơn · số đơn mỗi ngày trên toàn sàn',
      children: [
        SizedBox(
          height: 190,
          child: series.isEmpty
              ? const Center(
                  child: Text('Chưa có dữ liệu', style: TextStyle(color: AppColors.textFaint)),
                )
              : Semantics(
                  label: 'Biểu đồ số đơn mỗi ngày trong 30 ngày, tổng ${s!.bookings} đơn',
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _AreaPainter(series.map((b) => b.bookings.toDouble()).toList()),
                  ),
                ),
        ),
        if (series.length >= 3)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final b in [series.first, series[series.length ~/ 2], series.last])
                  Text(b.label, style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
              ],
            ),
          ),
      ],
    );
  }
}

class _AreaPainter extends CustomPainter {
  final List<double> values;

  _AreaPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.15 + i * 0.35);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.length < 2) return;

    final maxV = values.reduce((a, b) => a > b ? a : b);
    final top = maxV <= 0 ? 1.0 : maxV * 1.15;
    Offset pt(int i) => Offset(
          size.width * i / (values.length - 1),
          size.height - size.height * (values[i] / top),
        );

    // Đường cong mượt kiểu MONOTONE (Fritsch–Carlson): không vọt xuống dưới 0 hay
    // vượt quá đỉnh giữa 2 ngày (bản Catmull-Rom cũ bị lõm dưới đường đáy sau mỗi đỉnh).
    final n = values.length;
    final pts = [for (var i = 0; i < n; i++) pt(i)];
    final dx = n > 1 ? pts[1].dx - pts[0].dx : 0.0;
    final slopes = [for (var i = 0; i < n - 1; i++) (pts[i + 1].dy - pts[i].dy) / dx];
    final tangents = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      if (i == 0) {
        tangents[i] = slopes.isEmpty ? 0 : slopes[0];
      } else if (i == n - 1) {
        tangents[i] = slopes[n - 2];
      } else if (slopes[i - 1] * slopes[i] <= 0) {
        tangents[i] = 0; // đỉnh / đáy / đoạn phẳng -> tiếp tuyến nằm ngang
      } else {
        tangents[i] = (slopes[i - 1] + slopes[i]) / 2;
      }
    }
    for (var i = 0; i < n - 1; i++) {
      if (slopes[i] == 0) {
        tangents[i] = 0;
        tangents[i + 1] = 0;
        continue;
      }
      final a = tangents[i] / slopes[i], b = tangents[i + 1] / slopes[i];
      final h = a * a + b * b;
      if (h > 9) {
        final t = 3 / math.sqrt(h);
        tangents[i] = t * a * slopes[i];
        tangents[i + 1] = t * b * slopes[i];
      }
    }
    final line = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 0; i < n - 1; i++) {
      final p1 = pts[i], p2 = pts[i + 1];
      line.cubicTo(
        p1.dx + dx / 3, p1.dy + tangents[i] * dx / 3,
        p2.dx - dx / 3, p2.dy - tangents[i + 1] * dx / 3,
        p2.dx, p2.dy,
      );
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x38514254), Color(0x00514254)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.nightPlum
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    final last = pt(values.length - 1);
    canvas.drawCircle(last, 5, Paint()..color = Colors.white);
    canvas.drawCircle(last, 3.5, Paint()..color = AppColors.nightPlum);
  }

  @override
  bool shouldRepaint(_AreaPainter old) => old.values != values;
}

class _Reports extends StatelessWidget {
  final List<ReportRow> rows;
  final int total;
  final VoidCallback? onOpen;

  const _Reports({required this.rows, required this.total, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Báo cáo vi phạm cần xử lý',
      trailing: total > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x1AB4533E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$total mới',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF9A4532)),
              ),
            )
          : null,
      children: [
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('Không có báo cáo nào chờ xử lý.', style: TextStyle(color: AppColors.textBody)),
          )
        else
          for (final r in rows)
            InkWell(
              onTap: onOpen,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfacePink,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        r.targetType == 'review' ? Icons.rate_review_outlined : Icons.storefront_outlined,
                        size: 19,
                        color: AppColors.accentText,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.reason,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${r.studioName ?? r.reviewStudioName ?? (r.targetType == 'review' ? 'Đánh giá' : 'Studio')}'
                            ' · ${_ago(r.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textFaint),
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      'Xử lý ›',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.accentText),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// Thanh ngang xếp hạng (concept / quận…): thanh dài nhất màu đậm, còn lại màu nhạt.
class _RankBars extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<RankRow> rows;

  const _RankBars({required this.title, required this.subtitle, required this.rows});

  @override
  Widget build(BuildContext context) {
    final maxV = rows.isEmpty ? 1 : rows.map((r) => r.bookings).reduce((a, b) => a > b ? a : b);
    return _Panel(
      title: title,
      subtitle: subtitle,
      children: [
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text('Chưa có dữ liệu.', style: TextStyle(color: AppColors.textBody)),
          )
        else
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      rows[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.textBody),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: maxV == 0 ? 0 : rows[i].bookings / maxV,
                        minHeight: 10,
                        backgroundColor: const Color(0x0F16131A),
                        color: i == 0 ? AppColors.textTitle : AppColors.dustyMauve,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${rows[i].bookings}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Đơn tháng này theo trạng thái — thanh ngang tỉ lệ.
class _BookingsByStatus extends StatelessWidget {
  final Map<String, int> counts;
  final Map<String, String> labels;

  const _BookingsByStatus({required this.counts, required this.labels});

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold(0, (a, b) => a + b);
    return _Panel(
      title: 'Đơn đặt tháng này',
      subtitle: '$total đơn theo trạng thái',
      children: [
        if (total == 0)
          const Text('Chưa có đơn nào trong tháng.', style: TextStyle(color: AppColors.textBody))
        else
          for (final e in labels.entries)
            if ((counts[e.key] ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 130,
                      child: Text(e.value, style: const TextStyle(fontSize: 12.5, color: AppColors.textBody)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: counts[e.key]! / total,
                          minHeight: 10,
                          backgroundColor: const Color(0x0F16131A),
                          color: AppColors.nightPlum,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${counts[e.key]}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
      ],
    );
  }
}

class _TopStudios extends StatelessWidget {
  final List<({String name, int bookings, double rating})> rows;

  const _TopStudios({required this.rows});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: 'Studio được đặt nhiều nhất',
      children: [
        if (rows.isEmpty)
          const Text('Chưa có dữ liệu.', style: TextStyle(color: AppColors.textBody))
        else
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: i == 0 ? AppColors.textTitle : AppColors.surfaceMuted,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: i == 0 ? Colors.white : AppColors.textBody,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(rows[i].name, overflow: TextOverflow.ellipsis, style: AppFonts.title(15)),
                  ),
                  Text('${rows[i].bookings} đơn', style: const TextStyle(fontSize: 12.5, color: AppColors.textBody)),
                  const SizedBox(width: 12),
                  const Icon(Icons.star_rounded, size: 16, color: AppColors.ratingGold),
                  Text(
                    rows[i].rating.toStringAsFixed(1).replaceAll('.', ','),
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
