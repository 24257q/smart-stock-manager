import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

enum StatusBadgeVariant { primary, success, warning, danger, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final StatusBadgeVariant variant;

  const StatusBadge({
    super.key,
    required this.label,
    this.variant = StatusBadgeVariant.primary,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (variant) {
      StatusBadgeVariant.success => (AppColors.successLight, AppColors.success),
      StatusBadgeVariant.warning => (const Color(0xFFFEF3C7), AppColors.accent),
      StatusBadgeVariant.danger => (AppColors.dangerLight, AppColors.danger),
      StatusBadgeVariant.neutral => (AppColors.surfaceMuted, AppColors.textSecondary),
      StatusBadgeVariant.primary => (
          AppColors.primary.withValues(alpha: 0.1),
          AppColors.primary,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
