import 'package:flutter/material.dart';

import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/responsive.dart';
import 'animated_counter.dart';
import 'app_card.dart';

/// Premium KPI card — compact horizontal layout on phones, vertical on larger screens.
class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final int animationIndex;
  final String? trendLabel;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.animationIndex = 0,
    this.trendLabel,
  });

  int? get _numericValue =>
      int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), ''));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = Responsive.isPhone(context);
    final numeric = _numericValue;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.slow + Duration(milliseconds: animationIndex * 70),
      curve: AppMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: AppMotion.clampOpacity(t),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * (compact ? 12 : 24)),
          child: child,
        ),
      ),
      child: AppCard(
        enableHover: !compact,
        padding: EdgeInsets.all(compact ? AppSpacing.sm : AppSpacing.md),
        child: compact
            ? _buildCompact(theme, numeric)
            : _buildExpanded(theme, numeric),
      ),
    );
  }

  Widget _iconBox({double size = 22, double padding = 10}) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.2),
            accentColor.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: accentColor, size: size),
    );
  }

  Widget _valueText(ThemeData theme, int? numeric, {TextStyle? style}) {
    final textStyle = style ??
        theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        );
    if (numeric != null) {
      return AnimatedCounter(value: numeric, style: textStyle);
    }
    return Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
  }

  Widget _buildCompact(ThemeData theme, int? numeric) {
    return Row(
      children: [
        _iconBox(size: 18, padding: 8),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _valueText(theme, numeric),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trendLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              trendLabel!,
              style: theme.textTheme.labelSmall?.copyWith(color: accentColor),
            ),
          ),
      ],
    );
  }

  Widget _buildExpanded(ThemeData theme, int? numeric) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _iconBox(),
            const Spacer(),
            if (trendLabel != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  trendLabel!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accentColor,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _valueText(
          theme,
          numeric,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
