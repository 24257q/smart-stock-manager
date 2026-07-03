import 'package:flutter/material.dart';

/// Professional SaaS palette for Smart Stock Manager.
abstract final class AppColors {
  static const Color primary = Color(0xFF3730A3);
  static const Color primaryLight = Color(0xFF6366F1);
  static const Color primaryDark = Color(0xFF312E81);

  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryLight = Color(0xFF14B8A6);

  static const Color accent = Color(0xFFF59E0B);
  static const Color accentLight = Color(0xFFFBBF24);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEE2E2);

  static const Color success = Color(0xFF059669);
  static const Color successLight = Color(0xFFD1FAE5);

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);

  static const Color statBlue = Color(0xFF3B82F6);
  static const Color statPurple = Color(0xFF8B5CF6);
  static const Color statTeal = Color(0xFF14B8A6);
  static const Color statOrange = Color(0xFFF97316);
  static const Color statRed = Color(0xFFEF4444);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary, primaryLight],
  );
}
