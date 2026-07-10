import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';

enum StatusBadgeVariant { primary, success, warning, danger, neutral, info }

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
    final (bg, fg, border) = switch (variant) {
      StatusBadgeVariant.success => (
          AppColors.successLight,
          AppColors.success,
          AppColors.success.withValues(alpha: 0.3),
        ),
      StatusBadgeVariant.warning => (
          AppColors.warningLight,
          AppColors.warning,
          AppColors.warning.withValues(alpha: 0.3),
        ),
      StatusBadgeVariant.danger => (
          AppColors.dangerLight,
          AppColors.danger,
          AppColors.danger.withValues(alpha: 0.3),
        ),
      StatusBadgeVariant.neutral => (
          AppColors.surfaceMuted,
          AppColors.textSecondary,
          AppColors.border,
        ),
      StatusBadgeVariant.info => (
          AppColors.infoLight,
          AppColors.info,
          AppColors.info.withValues(alpha: 0.3),
        ),
      StatusBadgeVariant.primary => (
          AppColors.primarySurface,
          AppColors.primary,
          AppColors.primary.withValues(alpha: 0.25),
        ),
    };

    return AnimatedContainer(
      duration: AppMotion.normal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
