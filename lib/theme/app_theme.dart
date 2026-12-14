// Location: lib/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/slide_page_route.dart';
import 'app_constants.dart';

class AppColors {
  // Cool paper. Cards sit above it in white.
  static const Color backgroundLight = Color(0xFFF7F8FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF6B7280);
  static const Color borderLight = Color(0xFFE6EAF0);
  static const Color primaryAction = Color(0xFF3B82F6); // Premium Blue
  static const Color destructiveAction = Color(0xFFEF4444); // Premium Red
  static const Color successAction = Color(0xFF10B981); // Premium Green

  // Premium Dark Theme
  static const Color backgroundDark = Color(0xFF0F141C);
  static const Color surfaceDark = Color(0xFF1A2230);
  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);
  static const Color borderDark = Color(0xFF2A3444);
}

/// Quiet depth. Gradients and shadows stay here so screens do not invent them.
class AppSurfaces {
  static LinearGradient canvas(Brightness brightness) {
    final light = brightness == Brightness.light;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: light
          ? const [Color(0xFFF7F8FB), Color(0xFFEEF1F6)]
          : const [Color(0xFF0F141C), Color(0xFF0B1016)],
    );
  }

  static const LinearGradient accent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6BA6FF), Color(0xFF3B82F6)],
  );

  static List<BoxShadow> card(Brightness brightness, {bool selected = false}) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x80000000),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ];
    }
    if (selected) {
      return const [
        BoxShadow(
          color: Color(0x243B82F6),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
        BoxShadow(
          color: Color(0x140F172A),
          blurRadius: 2,
          offset: Offset(0, 1),
        ),
      ];
    }
    return const [
      BoxShadow(color: Color(0x120F172A), blurRadius: 16, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x0A0F172A), blurRadius: 2, offset: Offset(0, 1)),
    ];
  }

  static List<BoxShadow> bar(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x99000000),
          blurRadius: 24,
          offset: Offset(0, -8),
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x140F172A),
        blurRadius: 24,
        offset: Offset(0, -8),
      ),
    ];
  }

  static List<BoxShadow> plate(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ];
    }
    return const [
      BoxShadow(color: Color(0x120F172A), blurRadius: 10, offset: Offset(0, 3)),
    ];
  }

  static const List<BoxShadow> accentLift = [
    BoxShadow(color: Color(0x403B82F6), blurRadius: 16, offset: Offset(0, 8)),
  ];

  /// Quick add suggestions. A step off the white list rows and off the paper behind them.
  static Color suggestionFill(Brightness brightness) {
    final light = brightness == Brightness.light;
    return Color.alphaBlend(
      AppColors.primaryAction.withValues(alpha: light ? 0.08 : 0.18),
      light ? AppColors.surfaceLight : AppColors.surfaceDark,
    );
  }

  /// The sheet that slides up from the bottom. Same radius on every screen.
  static BoxDecoration sheet(Brightness brightness) {
    final light = brightness == Brightness.light;
    return BoxDecoration(
      color: light ? AppColors.surfaceLight : AppColors.surfaceDark,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppConstants.editSheetTopRadius),
      ),
      boxShadow: light
          ? const [
              BoxShadow(
                color: Color(0x1A0F172A),
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ]
          : const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 24,
                offset: Offset(0, -8),
              ),
            ],
    );
  }
}

class AppTheme {
  /// Clock and battery follow the paper, not a transparent title bar.
  /// Transparent is stored as black, which would paint those icons white.
  static SystemUiOverlayStyle statusBar(Brightness brightness) {
    final light = brightness == Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: light ? Brightness.dark : Brightness.light,
      statusBarBrightness: light ? Brightness.light : Brightness.dark,
      systemStatusBarContrastEnforced: false,
    );
  }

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
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: screen,
        iconTheme: IconThemeData(color: primary),
        systemOverlayStyle: statusBar(brightness),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppConstants.editSheetTopRadius),
          ),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppPageTransitionsBuilder(),
          TargetPlatform.iOS: AppPageTransitionsBuilder(),
          TargetPlatform.macOS: AppPageTransitionsBuilder(),
          TargetPlatform.windows: AppPageTransitionsBuilder(),
          TargetPlatform.linux: AppPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
        },
      ),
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
