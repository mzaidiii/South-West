import 'package:flutter/material.dart';

import 'app_colors.dart';

/// App-wide light theme built strictly from extracted Figma design tokens.
/// Dark mode tokens are pending confirmation (PROJECT_DOC.md gap G15).
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.actionPrimary,
      brightness: Brightness.light,
      primary: AppColors.actionPrimary,
      onPrimary: AppColors.textOnAction,
      surface: AppColors.backgroundPrimary,
      onSurface: AppColors.labelPrimary,
      error: AppColors.textDangerAccessible,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.backgroundPrimary,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundPrimary,
        foregroundColor: AppColors.labelPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.separatorVibrant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
