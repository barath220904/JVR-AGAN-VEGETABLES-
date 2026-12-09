import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Named text styles from the "Type and shape" panel of the design system.
/// Fonts come from the theme's Inter text theme via [DefaultTextStyle].
abstract final class AppText {
  static const _tab = [FontFeature.tabularFigures()];

  static const display = TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6, fontFeatures: _tab);
  static const xl = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3, fontFeatures: _tab);
  static const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w700);
  static const barTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.2);
  static const barTitleLarge = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.2);
  static const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  static const kpiValue = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3, fontFeatures: _tab);
  static const body = TextStyle(fontSize: 14);
  static const bodyBold = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);
  static const caption = TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500);
  static const small = TextStyle(fontSize: 12);
  static const label = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: AppColors.muted);
  static const fieldLabel = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const num = TextStyle(fontFeatures: _tab);
}
