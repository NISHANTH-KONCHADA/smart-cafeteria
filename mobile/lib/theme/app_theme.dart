/// Design tokens for the Smart Cafeteria app — light, minimal, Amrita brand.
///
/// Single source of truth for colors, spacing, radii and text styles.
/// Screens must use these tokens instead of hardcoded colors.
library;

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand — Amrita maroon
  static const Color primary = Color(0xFF8B0037);
  static const Color primaryDark = Color(0xFF6B0029);
  static const Color primarySoft = Color(0xFFF7E8EC);

  // Neutrals — warm off-white minimal palette
  static const Color background = Color(0xFFFAF8F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF3F0EC);
  static const Color border = Color(0xFFE7E2DC);
  static const Color borderStrong = Color(0xFFD6CFC7);

  // Text
  static const Color textPrimary = Color(0xFF1C1917);
  static const Color textSecondary = Color(0xFF78716C);
  static const Color textMuted = Color(0xFFA8A29E);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Semantic
  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFB91C1C);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF1D4ED8);
  static const Color infoSoft = Color(0xFFDBEAFE);

  // Queue status helpers
  static Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'SERVED':
      case 'COMPLETED':
      case 'PAID':
        return success;
      case 'PENDING':
      case 'ARRIVED':
        return warning;
      case 'CANCELLED':
      case 'NO_SHOW':
        return error;
      default:
        return textSecondary;
    }
  }

  static Color statusSoftColor(String status) {
    switch (status.toUpperCase()) {
      case 'SERVED':
      case 'COMPLETED':
      case 'PAID':
        return successSoft;
      case 'PENDING':
      case 'ARRIVED':
        return warningSoft;
      case 'CANCELLED':
      case 'NO_SHOW':
        return errorSoft;
      default:
        return surfaceAlt;
    }
  }
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

class AppRadii {
  AppRadii._();
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
}

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'HelveticaNeue';
  static const List<String> fontFamilyFallback = [
    'Roboto',
    'Noto Sans',
    'Segoe UI',
    'Arial',
    'sans-serif',
  ];

  static const TextStyle display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.7,
    height: 1.15,
  );

  static const TextStyle title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.4,
    height: 1.25,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle bodyStrong = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    height: 1.4,
  );

  static const TextStyle label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    letterSpacing: 0.1,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textOnPrimary,
    letterSpacing: 0.2,
  );

  static const TextStyle buttonSecondary = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
    letterSpacing: 0.2,
  );
}
