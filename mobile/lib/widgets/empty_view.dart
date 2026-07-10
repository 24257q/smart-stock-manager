import 'package:flutter/material.dart';

import '../core/theme/app_motion.dart';
import '../core/theme/app_spacing.dart';
import 'app_button.dart';
import 'app_card.dart';

class EmptyView extends StatelessWidget {
  final String message;
  final IconData icon;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;

  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.buttonLabel,
    this.onButtonPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.slow,
        curve: AppMotion.enter,
        builder: (context, t, child) => Opacity(
          opacity: AppMotion.clampOpacity(t),
          child: Transform.scale(scale: 0.9 + (0.1 * t), child: child),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: AppCard(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withValues(alpha: 0.12),
                        theme.colorScheme.secondary.withValues(alpha: 0.08),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 48, color: theme.colorScheme.primary),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
                if (buttonLabel != null && onButtonPressed != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: buttonLabel!,
                    onPressed: onButtonPressed,
                    icon: Icons.add_rounded,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
