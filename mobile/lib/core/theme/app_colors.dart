import 'package:flutter/material.dart';

/// Premium SaaS palette for Smart Stock Manager.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryLight = Color(0xFF818CF8);
  static const Color primaryDark = Color(0xFF3730A3);
  static const Color primarySurface = Color(0xFFEEF2FF);

  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryLight = Color(0xFF2DD4BF);
  static const Color secondarySurface = Color(0xFFCCFBF1);

  static const Color accent = Color(0xFFF59E0B);
  static const Color accentLight = Color(0xFFFCD34D);
  static const Color accentSurface = Color(0xFFFEF3C7);

  // Semantic
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF97316);
  static const Color warningLight = Color(0xFFFFEDD5);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);

  // Light surfaces
  static const Color background = Color(0xFFF4F6FB);
  static const Color backgroundAlt = Color(0xFFE8ECF4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color surfaceElevated = Color(0xFFFFFFFF);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF151D2E);
  static const Color darkSurfaceMuted = Color(0xFF1E293B);
  static const Color darkSurfaceElevated = Color(0xFF243044);

  // Text (light mode defaults — prefer Theme.of(context) in widgets)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);

  // KPI accents
  static const Color statBlue = Color(0xFF3B82F6);
  static const Color statPurple = Color(0xFF8B5CF6);
  static const Color statTeal = Color(0xFF14B8A6);
  static const Color statOrange = Color(0xFFF97316);
  static const Color statRed = Color(0xFFEF4444);
  static const Color statIndigo = Color(0xFF6366F1);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3730A3), Color(0xFF4F46E5), Color(0xFF0D9488)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient cardShine = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x0FFFFFFF), Color(0x00FFFFFF)],
  );
}
