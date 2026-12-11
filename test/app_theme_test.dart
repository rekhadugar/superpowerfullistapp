import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/theme/app_constants.dart';
import 'package:listicle_v2/theme/app_theme.dart';

void main() {
  test('light and dark text roles share size and weight', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      expect(
        theme.textTheme.titleLarge?.fontSize,
        AppConstants.screenTitleFontSize,
      );
      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w700);
      expect(
        theme.textTheme.headlineMedium?.fontSize,
        AppConstants.screenTitleFontSize,
      );
      expect(theme.textTheme.titleMedium?.fontSize, AppConstants.titleFontSize);
      expect(theme.textTheme.titleMedium?.fontWeight, FontWeight.w600);
      expect(theme.textTheme.labelLarge?.fontWeight, FontWeight.w600);
      expect(theme.textTheme.bodyMedium?.fontSize, AppConstants.bodyFontSize);
      expect(theme.textTheme.bodyMedium?.fontWeight, FontWeight.w400);
      expect(theme.textTheme.bodyLarge?.fontSize, AppConstants.bodyFontSize);
      expect(
        theme.textTheme.labelSmall?.fontSize,
        AppConstants.captionFontSize,
      );
      expect(theme.textTheme.labelSmall?.fontWeight, FontWeight.w600);
    }

    expect(
      AppTheme.lightTheme.textTheme.titleMedium?.fontWeight,
      AppTheme.darkTheme.textTheme.titleMedium?.fontWeight,
    );
  });

  test('light cards are white and sit on a two-stop canvas', () {
    expect(
      AppTheme.statusBar(Brightness.light).statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      AppTheme.statusBar(Brightness.dark).statusBarIconBrightness,
      Brightness.light,
    );
    expect(
      AppTheme
          .lightTheme
          .appBarTheme
          .systemOverlayStyle
          ?.statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      AppTheme
          .darkTheme
          .appBarTheme
          .systemOverlayStyle
          ?.statusBarIconBrightness,
      Brightness.light,
    );
    expect(AppTheme.lightTheme.appBarTheme.centerTitle, isTrue);
    expect(AppTheme.darkTheme.appBarTheme.centerTitle, isTrue);
    expect(AppTheme.lightTheme.cardColor, const Color(0xFFFFFFFF));
    expect(
      AppSurfaces.suggestionFill(Brightness.light),
      isNot(AppColors.surfaceLight),
    );
    expect(
      AppSurfaces.suggestionFill(Brightness.light),
      isNot(AppColors.backgroundLight),
    );
    expect(
      AppSurfaces.suggestionFill(Brightness.dark),
      isNot(AppColors.surfaceDark),
    );
    expect(AppSurfaces.canvas(Brightness.light).colors, hasLength(2));
    expect(AppSurfaces.card(Brightness.light), isNotEmpty);
    expect(
      AppSurfaces.accent.colors.first,
      isNot(AppSurfaces.accent.colors.last),
    );
  });
}
