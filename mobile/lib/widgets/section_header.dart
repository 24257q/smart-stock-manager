import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/responsive.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = Responsive.isPhone(context);

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: compact
              ? theme.textTheme.titleMedium
              : theme.textTheme.titleLarge,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ],
    );

    return Padding(
      padding: EdgeInsets.only(
        top: compact ? AppSpacing.md : AppSpacing.lg,
        bottom: AppSpacing.sm,
      ),
      child: compact && trailing != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleBlock,
                Align(alignment: Alignment.centerRight, child: trailing!),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: titleBlock),
                if (trailing != null) trailing!,
              ],
            ),
    );
  }
}
