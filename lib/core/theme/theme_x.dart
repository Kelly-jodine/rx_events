import 'package:flutter/material.dart';

import 'app_colors.dart';

extension AppThemeX on BuildContext {
  ThemeData get _theme => Theme.of(this);

  bool get isDarkMode => _theme.brightness == Brightness.dark;

  Color get bg => _theme.scaffoldBackgroundColor;

  Color get card => isDarkMode ? const Color(0xFF1E293B) : Colors.white;

  Color get cardAlt =>
      isDarkMode ? const Color(0xFF0B1220) : AppColors.background;

  Color get tintSurface =>
      isDarkMode ? AppColors.primary.withValues(alpha: 0.22) : AppColors.light;

  Color get appBarSurface =>
      isDarkMode ? const Color(0xFF115E59) : AppColors.light;

  Color get textPrimary =>
      isDarkMode ? const Color(0xFFE5E7EB) : AppColors.text;

  Color get textMuted =>
      isDarkMode ? Colors.grey.shade400 : Colors.grey.shade700;

  Color get textFaint =>
      isDarkMode ? Colors.grey.shade500 : Colors.grey.shade600;

  Color get outline => isDarkMode ? Colors.grey.shade700 : Colors.grey.shade200;

  Color get outlineStrong =>
      isDarkMode ? Colors.grey.shade600 : Colors.grey.shade300;

  Color get accent => isDarkMode ? const Color(0xFF2DD4BF) : AppColors.primary;

  Color get accentStrong =>
      isDarkMode ? const Color(0xFF14B8A6) : AppColors.dark;

  Color get warningText =>
      isDarkMode ? Colors.orange.shade300 : Colors.orange.shade800;

  Color get warningSurface => isDarkMode
      ? Colors.orange.withValues(alpha: 0.18)
      : Colors.orange.shade50;

  Color get dangerText =>
      isDarkMode ? Colors.red.shade300 : Colors.red.shade700;

  Color get dangerSurface =>
      isDarkMode ? Colors.red.withValues(alpha: 0.18) : Colors.red.shade50;
}
