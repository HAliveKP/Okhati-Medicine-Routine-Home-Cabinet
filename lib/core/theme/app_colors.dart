import 'package:material_ui/material_ui.dart';

/// Raw Okhati design tokens (colors only).
///
/// Hex is allowed here and nowhere else. Widgets must read colors through
/// [Theme.of] / [AppColors], never via literal hex.
class AppColors {
  const AppColors._();

  /// Brand
  static const Color primary = Color(0xFF2058D8);
  static const Color primaryTint = Color(0xFFE5ECFA);
  static const Color accent = Color(0xFF3475EA);
  static const Color gradientStart = Color(0xFF1947AF);
  static const Color gradientEnd = Color(0xFF205BE0);
  static const Color amber = Color(0xFFFFB23F);
  static const Color coral = Color(0xFFFF7A59);
  static const Color coralTint = Color(0xFFFFE4DC);
  static const Color coralDark = Color(0xFFB93820);
  static const Color cream = Color(0xFFFFFAF2);
  static const Color amberTint = Color(0xFFFFF0D1);

  /// Surfaces
  static const Color background = Color(0xFFE9ECF1);
  static const Color surface = Color(0xFFFFFFFF);

  /// Text
  static const Color textPrimary = Color(0xFF131C2D);
  static const Color textSecondary = Color(0xFF596477);
  static const Color textTertiary = Color(0xFF4A4F4E);

  /// Lines
  static const Color line = Color(0xFFDDE2EA);
  static const Color insightSurface = Color(0xFFE5ECFA);

  /// Status
  static const Color statusGood = Color(0xFF2E9E6B);
  static const Color statusDue = Color(0xFFE0A21A);
  static const Color statusLowStock = Color(0xFFE8731A);
  static const Color statusExpiring = Color(0xFFD64545);
  static const Color statusExpired = Color(0xFF4A4F4E);
  static const Color statusGoodBackground = Color(0xFFE2F1EA);
  static const Color statusDueBackground = Color(0xFFFBF2DF);
  static const Color statusLowStockBackground = Color(0xFFFCEEE3);
  static const Color statusExpiringBackground = Color(0xFFFAE8E8);
  static const Color statusExpiredBackground = Color(0xFFE9E9E9);
  static const Color shadow = Color(0x141B1F1E);
}
