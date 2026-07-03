import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';

enum InfoBannerType { info, error, success, warning }

class InfoBanner extends StatelessWidget {
  final String message;
  final InfoBannerType type;

  const InfoBanner({
    super.key,
    required this.message,
    this.type = InfoBannerType.info,
  });

  const InfoBanner.error({super.key, required this.message})
      : type = InfoBannerType.error;

  const InfoBanner.success({super.key, required this.message})
      : type = InfoBannerType.success;

  const InfoBanner.warning({super.key, required this.message})
      : type = InfoBannerType.warning;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (type) {
      InfoBannerType.error => (
          AppColors.dangerLight,
          AppColors.danger,
          Icons.error_outline_rounded,
        ),
      InfoBannerType.success => (
          AppColors.successLight,
          AppColors.success,
          Icons.check_circle_outline_rounded,
        ),
      InfoBannerType.warning => (
          const Color(0xFFFEF3C7),
          AppColors.accent,
          Icons.warning_amber_rounded,
        ),
      InfoBannerType.info => (
          AppColors.surfaceMuted,
          AppColors.primary,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        border: Border.all(color: fg.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: fg, fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
