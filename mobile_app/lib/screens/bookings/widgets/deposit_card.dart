import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/booking_models.dart';

/// Thẻ "Đặt cọc" ở Chi tiết lịch hẹn (13/12/2026).
///
/// MÔ PHỎNG chuyển khoản — app KHÔNG trừ tiền thật:
///  1. Hiện tài khoản nhận cọc của studio + số tiền + nội dung chuyển khoản (có mã QR
///     theo chuẩn VietQR nếu studio khai báo mã ngân hàng).
///  2. Khách tự chuyển bằng app ngân hàng rồi bấm "Tôi đã chuyển khoản".
///  3. Chủ studio kiểm tra tài khoản và bấm "Đã nhận cọc" -> thẻ chuyển sang màu xanh.
class DepositCard extends StatelessWidget {
  final BookingDetail detail;
  final bool busy;
  final VoidCallback onClaim;

  const DepositCard({
    super.key,
    required this.detail,
    required this.busy,
    required this.onClaim,
  });

  /// Ảnh QR từ dịch vụ công khai img.vietqr.io (cần Internet). Lỗi -> ẩn ảnh, vẫn còn số tài khoản.
  String? get _qrUrl {
    final d = detail;
    if ((d.bankCode ?? '').isEmpty || !d.hasBankAccount) return null;
    return Uri.https('img.vietqr.io', '/image/${d.bankCode}-${d.bankAccountNo}-compact2.png', {
      'amount': d.depositAmount.round().toString(),
      'addInfo': d.transferNote,
      if ((d.bankAccountName ?? '').isNotEmpty) 'accountName': d.bankAccountName!,
    }).toString();
  }

  @override
  Widget build(BuildContext context) {
    final d = detail;
    final status = d.depositStatus;
    final cancelled = const ['cancelled', 'rejected', 'expired'].contains(d.status);
    if (cancelled && status == DepositStatus.unpaid) return const SizedBox.shrink();

    final (Color tone, IconData icon) = switch (status) {
      DepositStatus.received => (AppColors.statusSuccess, Icons.verified_rounded),
      DepositStatus.claimed => (AppColors.statusWarning, Icons.hourglass_top_rounded),
      _ => (AppColors.accentText, Icons.account_balance_outlined),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: tone),
              const SizedBox(width: 8),
              const Expanded(child: Text('Đặt cọc', style: AppFonts.sectionTitle)),
              Text(
                Formatters.vnd(d.depositAmount),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            DepositStatus.label(status),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: tone),
          ),
          if (status == DepositStatus.claimed && d.depositClaimedAt != null)
            Text(
              'Bạn báo đã chuyển lúc ${_stamp(d.depositClaimedAt!)}. Studio sẽ kiểm tra tài khoản và xác nhận.',
              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
            ),
          if (status == DepositStatus.received && d.depositReceivedAt != null)
            Text(
              'Studio xác nhận lúc ${_stamp(d.depositReceivedAt!)}. Phần còn lại '
              '${Formatters.vnd(d.totalAmount - d.depositAmount)} thanh toán tại studio.',
              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
            ),
          if (d.canClaimDeposit) ..._transferGuide(context),
        ],
      ),
    );
  }

  List<Widget> _transferGuide(BuildContext context) {
    final d = detail;
    if (!d.hasBankAccount) {
      return const [
        SizedBox(height: 8),
        Text(
          'Studio chưa khai báo tài khoản nhận cọc. Bạn nhắn tin với studio để được hướng dẫn chuyển cọc.',
          style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
        ),
      ];
    }
    final qr = _qrUrl;
    return [
      const SizedBox(height: 12),
      const Text(
        'Chuyển khoản theo thông tin dưới đây (đúng nội dung để studio đối chiếu), '
        'rồi bấm "Tôi đã chuyển khoản".',
        style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textBody),
      ),
      if (qr != null) ...[
        const SizedBox(height: 12),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              qr,
              width: 220,
              fit: BoxFit.contain,
              // Không tải được QR (mất mạng, sai mã ngân hàng) -> chỉ còn thông tin chữ bên dưới
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const SizedBox(
                      width: 220,
                      height: 220,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
            ),
          ),
        ),
      ],
      const SizedBox(height: 12),
      _CopyRow(label: 'Ngân hàng', value: d.bankCode ?? '—', copy: false),
      _CopyRow(label: 'Số tài khoản', value: d.bankAccountNo!),
      if ((d.bankAccountName ?? '').isNotEmpty)
        _CopyRow(label: 'Chủ tài khoản', value: d.bankAccountName!, copy: false),
      _CopyRow(
        label: 'Số tiền',
        value: Formatters.vnd(d.depositAmount),
        copyText: d.depositAmount.round().toString(),
      ),
      _CopyRow(label: 'Nội dung', value: d.transferNote),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: busy ? null : onClaim,
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                )
              : const Text('Tôi đã chuyển khoản'),
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Đây là bản mô phỏng: app không trừ tiền, bạn tự chuyển bằng ứng dụng ngân hàng.',
        style: TextStyle(fontSize: 12, color: AppColors.textFaint),
      ),
    ];
  }

  static String _stamp(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} '
      '${t.day}/${t.month}';
}

/// Một dòng thông tin chuyển khoản, bấm biểu tượng để sao chép.
class _CopyRow extends StatelessWidget {
  final String label;
  final String value;
  final bool copy;
  final String? copyText;

  const _CopyRow({required this.label, required this.value, this.copy = true, this.copyText});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textFaint)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textTitle,
              ),
            ),
          ),
          if (copy)
            IconButton(
              tooltip: 'Sao chép $label',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.textFaint),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: copyText ?? value));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã sao chép $label')),
                );
              },
            )
          else
            const SizedBox(height: 40),
        ],
      ),
    );
  }
}
