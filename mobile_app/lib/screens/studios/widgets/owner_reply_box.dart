import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Khung "Phản hồi của studio" hiện ngay dưới một đánh giá (13/12/2026).
class OwnerReplyBox extends StatelessWidget {
  final String reply;
  final DateTime? repliedAt;
  final String label;

  const OwnerReplyBox({
    super.key,
    required this.reply,
    this.repliedAt,
    this.label = 'Phản hồi của studio',
  });

  @override
  Widget build(BuildContext context) {
    final t = repliedAt;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surfacePink,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, size: 15, color: AppColors.accentText),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentText,
                ),
              ),
              if (t != null) ...[
                const Spacer(),
                Text(
                  '${t.day}/${t.month}/${t.year}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textFaint),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(reply, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.textTitle)),
        ],
      ),
    );
  }
}
