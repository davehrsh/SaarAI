import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTypography {
  AppTypography._();

  // Pixel / arcade typography.
  //
  // Use this for:
  // - titles
  // - section labels
  // - scores
  // - buttons
  // - status indicators

  static TextStyle arcade({
    double fontSize = 12,
    Color color = AppColors.textPrimary,
  }) {
    return TextStyle(
      fontFamily: 'Press Start 2P',
      fontSize: fontSize,
      color: color,
      height: 1.6,
      fontWeight: FontWeight.normal,
      letterSpacing: 0.3,
    );
  }

  static TextStyle devanagariArcade({
    double fontSize = 48,
    Color color = AppColors.neonGreen,
  }) {
    return TextStyle(
      fontSize: fontSize,
      color: color,
      fontWeight: FontWeight.w900,
      height: 1.0,
      letterSpacing: 1,
    );
  }

  // Large display text.
  static TextStyle display({
    double fontSize = 22,
    Color color = AppColors.neonGreen,
  }) {
    return TextStyle(
      fontFamily: 'Press Start 2P',
      fontSize: fontSize,
      color: color,
      height: 1.5,
      fontWeight: FontWeight.normal,
    );
  }

  // Normal readable application text.
  static TextStyle body = const TextStyle(
    fontSize: 15,
    color: AppColors.textPrimary,
    height: 1.55,
  );

  static TextStyle bodySecondary = const TextStyle(
    fontSize: 13,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static TextStyle bodyMuted = const TextStyle(
    fontSize: 12,
    color: AppColors.textMuted,
    height: 1.5,
  );
}
