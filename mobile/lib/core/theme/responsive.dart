import 'package:flutter/material.dart';

import 'app_spacing.dart';

/// Responsive layout helpers for phone / tablet / desktop.
abstract final class Responsive {
  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isPhone(BuildContext context) =>
      widthOf(context) < AppSpacing.tabletBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = widthOf(context);
    return w >= AppSpacing.tabletBreakpoint && w < AppSpacing.desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      widthOf(context) >= AppSpacing.desktopBreakpoint;

  /// Page padding: tighter on phones to maximize content width.
  static double pagePadding(BuildContext context) =>
      isPhone(context) ? AppSpacing.mobilePagePadding : AppSpacing.pagePadding;

  static int statColumns(BuildContext context) {
    final w = widthOf(context);
    if (w >= AppSpacing.desktopBreakpoint) return 4;
    if (w >= AppSpacing.tabletBreakpoint) return 3;
    return 2;
  }

  static int moduleColumns(BuildContext context) {
    final w = widthOf(context);
    if (w >= AppSpacing.desktopBreakpoint) return 3;
    if (w >= AppSpacing.tabletBreakpoint) return 2;
    return 1;
  }

  /// Grid cell width/height ratio — lower = taller cells (better on phones).
  static double statAspectRatio(BuildContext context, int columns) {
    if (isPhone(context)) return 1.65;
    if (columns >= 4) return 1.5;
    return 1.3;
  }

  static double moduleAspectRatio(BuildContext context, int columns) {
    if (columns == 1) return 3.4;
    return 1.45;
  }

  static double chartHeight(BuildContext context) =>
      isPhone(context) ? 180.0 : 220.0;

  static double heroExpandedHeight(BuildContext context) =>
      isPhone(context) ? 148.0 : 168.0;
}
