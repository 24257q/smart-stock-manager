import 'package:flutter/animation.dart';

/// Shared animation curves and durations.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 450);
  static const Duration counter = Duration(milliseconds: 900);
  static const Duration chart = Duration(milliseconds: 1100);
  static const Duration page = Duration(milliseconds: 320);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve enter = Curves.easeOutBack;
  static const Curve exit = Curves.easeInCubic;
  static const Curve bounce = Curves.elasticOut;

  static const Duration staggerBase = Duration(milliseconds: 45);

  /// Opacity must stay in [0, 1]. Overshoot curves (easeOutBack, elasticOut)
  /// can exceed that range — always clamp before passing to [Opacity].
  static double clampOpacity(double value) {
    if (value.isNaN || value.isInfinite) return 0;
    return value.clamp(0.0, 1.0);
  }
}
