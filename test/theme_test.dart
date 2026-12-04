import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/theme/app_theme.dart';

void main() {
  // We avoid using GoogleFonts in this specific test to prevent asset loading errors in CI/CLI
  // but we can still verify the color logic which is critical.

  group('AppColors Helper Methods', () {
    test('Color accessors return correct values based on isDark (Light Mode)', () {
      const isDark = false;
      expect(AppColors.bg(isDark), Colors.white);
      expect(AppColors.surface(isDark), Colors.white);
      expect(AppColors.textMain(isDark), AppColors.textPrimary);
      expect(AppColors.border(isDark), AppColors.slate200);
      expect(AppColors.primary(isDark), AppColors.primaryVibrant);
    });

    test('Color accessors return correct values based on isDark (Dark Mode)', () {
      const isDark = true;
      expect(AppColors.bg(isDark), AppColors.darkBg);
      expect(AppColors.surface(isDark), AppColors.darkSurface);
      expect(AppColors.textMain(isDark), AppColors.darkTextMain);
      expect(AppColors.border(isDark), AppColors.darkBorder);
      expect(AppColors.primary(isDark), AppColors.primaryBlue);
    });
  });

  group('AppTheme Basic Check', () {
    test('AppDesign constants are consistent', () {
      expect(AppDesign.borderRadius, 16.0);
      expect(AppDesign.softShadow, isNotEmpty);
    });
  });
}
