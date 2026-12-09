import 'package:material_ui/material_ui.dart';

/// Colour tokens taken 1:1 from the design system board (CSS variables).
abstract final class AppColors {
  // Brand
  static const forest = Color(0xFF1E5A3C); // --f   primary
  static const forestDeep = Color(0xFF164A31); // --f2  pressed
  static const emerald = Color(0xFF047857); // --e   secondary
  static const emerald50 = Color(0xFFE7F5EE); // --e50 selected
  static const emerald100 = Color(0xFFCFEBDD); // --e100
  static const background = Color(0xFFF4F6F5); // --bg
  static const ink = Color(0xFF14231B); // --tx
  static const muted = Color(0xFF5B6B62); // --mu
  static const border = Color(0xFFE2E8E4); // --bd

  // Status families
  static const amber = Color(0xFFB45309);
  static const amber50 = Color(0xFFFEF3C7);
  static const amberText = Color(0xFF92400E);
  static const blue = Color(0xFF1D4ED8);
  static const blue50 = Color(0xFFDBEAFE);
  static const blueText = Color(0xFF1E40AF);
  static const red = Color(0xFFB42318);
  static const red50 = Color(0xFFFEE4E2);
  static const redText = Color(0xFF912018);
  static const purple = Color(0xFF6D28D9);
  static const purple50 = Color(0xFFEDE9FE);
  static const purpleText = Color(0xFF5B21B6);
  static const purpleDeep = Color(0xFF4C1D95); // supplier payables hero
  static const green = Color(0xFF166534); // money in
  static const doneBg = Color(0xFFD5F0E0);
  static const doneText = Color(0xFF14532D);
  static const teal50 = Color(0xFFCCFBF1);
  static const tealText = Color(0xFF115E59);

  // Neutrals
  static const track = Color(0xFFE4EAE6); // segmented track / grey badge bg
  static const greyText = Color(0xFF34443B);
  static const inputBorder = Color(0xFFC9D4CD);
  static const placeholder = Color(0xFF6B7A72);
  static const switchOff = Color(0xFFB7C4BC);
  static const dashed = Color(0xFF9BB5A6);
  static const unreadTint = Color(0xFFF2FAF6);
  static const mint = Color(0xFF6EE7B7);
  static const scrim = Color(0x8C08180F); // rgba(8,24,15,.55)
  static const errorTint = Color(0xFFFFF8F7);
}
