import 'package:flutter/material.dart';

import '../core/theme/app_motion.dart';
import '../core/theme/app_shadows.dart';
import '../core/theme/app_spacing.dart';

/// Premium surface card with hover lift, tap ripple, and optional gradient accent.
class AppCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final BorderSide? borderSide;
  final List<BoxShadow>? boxShadow;
  final Gradient? accentGradient;
  final bool enableHover;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.backgroundColor,
    this.borderSide,
    this.boxShadow,
    this.accentGradient,
    this.enableHover = true,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shadow = theme.colorScheme.shadow;
    final shadows = widget.boxShadow ??
        (_hovered && widget.enableHover
            ? AppShadows.lg(shadow)
            : AppShadows.md(shadow));

    final card = AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.standard,
      transform: Matrix4.translationValues(
        0,
        (_hovered && widget.enableHover) ? -3.0 : 0.0,
        0,
      ),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: borderColor(theme),
          width: widget.borderSide?.width ?? 1,
        ),
        boxShadow: shadows,
        gradient: widget.accentGradient,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: widget.padding ?? const EdgeInsets.all(AppSpacing.md),
          child: widget.child,
        ),
      ),
    );

    if (widget.onTap == null) return card;

    return MouseRegion(
      onEnter: widget.enableHover ? (_) => setState(() => _hovered = true) : null,
      onExit: widget.enableHover ? (_) => setState(() => _hovered = false) : null,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1,
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              hoverColor: theme.colorScheme.primary.withValues(alpha: 0.04),
              splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
              highlightColor: theme.colorScheme.primary.withValues(alpha: 0.04),
              child: card,
            ),
          ),
        ),
      ),
    );
  }

  Color borderColor(ThemeData theme) {
    if (widget.borderSide != null) return widget.borderSide!.color;
    if (_hovered && widget.enableHover) {
      return theme.colorScheme.primary.withValues(alpha: 0.35);
    }
    return theme.colorScheme.outline.withValues(alpha: 0.55);
  }
}
