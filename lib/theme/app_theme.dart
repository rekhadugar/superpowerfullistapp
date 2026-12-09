// Location: lib/theme/app_theme.dart

import 'package:flutter/material.dart';

import 'app_constants.dart';

class AppColors {
  // Premium Light Theme
  static const Color backgroundLight = Color(0xFFF2F2F7);
  static const Color surfaceLight = Color(0xFFF8F9FA);
  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color primaryAction = Color(0xFF3B82F6); // Premium Blue
  static const Color destructiveAction = Color(0xFFEF4444); // Premium Red
  static const Color successAction = Color(0xFF10B981); // Premium Green

  // Premium Dark Theme
  static const Color backgroundDark = Color(0xFF111827);
  static const Color surfaceDark = Color(0xFF1F2937);
  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);
  static const Color borderDark = Color(0xFF374151);
}

class AppTheme {
  static ThemeData get lightTheme => _theme(
        brightness: Brightness.light,
        background: AppColors.backgroundLight,
        surface: AppColors.surfaceLight,
        divider: AppColors.borderLight,
        primary: AppColors.textPrimaryLight,
        secondary: AppColors.textSecondaryLight,
      );

  static ThemeData get darkTheme => _theme(
        brightness: Brightness.dark,
        background: AppColors.backgroundDark,
        surface: AppColors.surfaceDark,
        divider: AppColors.borderDark,
        primary: AppColors.textPrimaryDark,
        secondary: AppColors.textSecondaryDark,
      );

  static ThemeData _theme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color divider,
    required Color primary,
    required Color secondary,
  }) {
    final screen = TextStyle(
      color: primary,
      fontSize: AppConstants.screenTitleFontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      height: 1.2,
    );
    final row = TextStyle(
      color: primary,
      fontSize: AppConstants.titleFontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.3,
      height: AppConstants.titleLineHeight,
    );
    final body = TextStyle(
      color: secondary,
      fontSize: AppConstants.bodyFontSize,
      fontWeight: FontWeight.w400,
      height: 1.35,
    );
    final caption = TextStyle(
      color: secondary,
      fontSize: AppConstants.captionFontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: AppConstants.badgeLetterSpacing,
      height: AppConstants.badgeLineHeight,
    );

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: divider,
      textTheme: TextTheme(
        headlineMedium: screen,
        titleLarge: screen,
        titleMedium: row,
        bodyLarge: body,
        bodyMedium: body,
        bodySmall: caption,
        labelLarge: row,
        labelMedium: caption,
        labelSmall: caption,
      ),
    );
  }
}