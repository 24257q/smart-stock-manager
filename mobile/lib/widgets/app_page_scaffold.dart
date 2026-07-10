import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_shadows.dart';
import '../core/theme/app_spacing.dart';

/// Shared page scaffold with optional hero header and animated body.
class AppPageScaffold extends StatelessWidget {
  final String? title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget body;
  final Widget? floatingActionButton;
  final bool showBackButton;
  final Gradient? headerGradient;
  final Widget? headerContent;
  final PreferredSizeWidget? bottom;

  const AppPageScaffold({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    required this.body,
    this.floatingActionButton,
    this.showBackButton = false,
    this.headerGradient,
    this.headerContent,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasHero = headerContent != null || headerGradient != null;

    return Scaffold(
      extendBodyBehindAppBar: hasHero,
      appBar: AppBar(
        automaticallyImplyLeading: showBackButton,
        title: titleWidget ?? (title != null ? Text(title!) : null),
        actions: actions,
        bottom: bottom,
        backgroundColor: hasHero ? Colors.transparent : null,
        foregroundColor: hasHero ? Colors.white : null,
      ),
      floatingActionButton: floatingActionButton,
      body: Column(
        children: [
          if (hasHero)
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: headerGradient ?? AppColors.heroGradient,
                boxShadow: AppShadows.md(theme.colorScheme.shadow),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding,
                    0,
                    AppSpacing.pagePadding,
                    AppSpacing.lg,
                  ),
                  child: headerContent ?? const SizedBox.shrink(),
                ),
              ),
            ),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: AppMotion.slow,
              curve: AppMotion.standard,
              builder: (context, value, child) => Opacity(
                opacity: AppMotion.clampOpacity(value),
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 16),
                  child: child,
                ),
              ),
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}
