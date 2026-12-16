import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Material 3 theme built from the design tokens (Inter, 8 pt grid, 44 px touch targets).
abstract final class AppTheme {
  static const double pagePadding = 16;
  static const double gap = 14;
  static const double radiusCard = 16;
  static const double radiusInput = 12;
  /// Corner radius shared by the buttons.
  static const double radiusButton = 14;

  /// The app's only theme. Tests pass useGoogleFonts: false to avoid font downloads.
  static ThemeData light({bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.forest,
      onPrimary: Colors.white,
      secondary: AppColors.emerald,
      onSecondary: Colors.white,
      primaryContainer: AppColors.emerald50,
      onPrimaryContainer: AppColors.forest,
      surface: Colors.white,
      onSurface: AppColors.ink,
      error: AppColors.red,
      outline: AppColors.border,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
    );
    final text = (useGoogleFonts ? GoogleFonts.interTextTheme(base.textTheme) : base.textTheme)
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

    return base.copyWith(
      textTheme: text.copyWith(
        bodyMedium: text.bodyMedium?.copyWith(fontSize: 14, height: 1.4),
        bodySmall: text.bodySmall?.copyWith(fontSize: 12, height: 1.4),
      ),
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.emerald),
    );
  }
}
