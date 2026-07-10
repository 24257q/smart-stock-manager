import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';

enum AppButtonVariant { primary, outlined, danger, tonal }

class AppButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool expanded;
  final AppButtonVariant variant;
  final IconData? icon;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.expanded = false,
    this.variant = AppButtonVariant.primary,
    this.icon,
  });

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final loadingColor = widget.variant == AppButtonVariant.outlined
        ? theme.colorScheme.primary
        : Colors.white;

    final child = AnimatedSwitcher(
      duration: AppMotion.fast,
      child: widget.isLoading
          ? SizedBox(
              key: const ValueKey('loading'),
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: loadingColor,
              ),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Text(widget.label),
              ],
            ),
    );

    final Widget button;
    switch (widget.variant) {
      case AppButtonVariant.outlined:
        button = OutlinedButton(
          onPressed: widget.isLoading ? null : widget.onPressed,
          child: child,
        );
      case AppButtonVariant.danger:
        button = FilledButton(
          onPressed: widget.isLoading ? null : widget.onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          child: child,
        );
      case AppButtonVariant.tonal:
        button = FilledButton.tonal(
          onPressed: widget.isLoading ? null : widget.onPressed,
          child: child,
        );
      case AppButtonVariant.primary:
        button = FilledButton(
          onPressed: widget.isLoading ? null : widget.onPressed,
          child: child,
        );
    }

    final animated = AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      child: Listener(
        onPointerDown: widget.onPressed != null && !widget.isLoading
            ? (_) => setState(() => _pressed = true)
            : null,
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: button,
      ),
    );

    if (widget.expanded) {
      return SizedBox(width: double.infinity, child: animated);
    }
    return animated;
  }
}

class DangerButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool expanded;

  const DangerButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      expanded: expanded,
      variant: AppButtonVariant.danger,
    );
  }
}
