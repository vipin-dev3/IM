import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Primary color preserved: #7CC6FF
  static const Color primaryBlue = Color(0xFF7CC6FF); 
  
  // Design System Colors (Light)
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMutedColor = Color(0xFF9CA3AF);
  static const Color darkGold = Color(0xFFB8860B);
  
  static const Color slate50 = Color(0xFFF8FAFC);   
  static const Color slate100 = Color(0xFFF1F5F9);  
  static const Color slate200 = Color(0xFFE2E8F0);  
  static const Color slate600 = Color(0xFF475569);  
  static const Color slate900 = Color(0xFF0F172A);  
  
  // Dark Mode Palette
  static const Color darkBg = Color(0xFF0F172A);      
  static const Color darkSurface = Color(0xFF1E293B); 
  static const Color darkInput = Color(0xFF1E293B);   
  static const Color darkBorder = Color(0xFF334155);  
  static const Color darkTextMain = Color(0xFFF1F5F9); 
  static const Color darkTextSecondary = Color(0xFF94A3B8); 
  
  // Color accessors (Using explicit static methods to avoid conflicts)
  static Color bg(bool isDark) => isDark ? darkBg : Colors.white;
  static Color surface(bool isDark) => isDark ? darkSurface : Colors.white;
  static Color textMain(bool isDark) => isDark ? darkTextMain : textPrimary;
  static Color textSub(bool isDark) => isDark ? darkTextSecondary : textSecondary;
  static Color textMuted(bool isDark) => isDark ? darkTextSecondary : textMutedColor;
  static Color border(bool isDark) => isDark ? darkBorder : slate200;
  static Color inputBg(bool isDark) => isDark ? darkInput : slate100;
  
  static Color primary(bool isDark) => primaryBlue;
  static Color success(bool isDark) => const Color(0xFF10B981); 
  static Color warning(bool isDark) => const Color(0xFFF59E0B); 
  static Color danger(bool isDark) => const Color(0xFFEF4444);  

  // Helper getters for specialized styles
  static TextStyle priceStyle(bool isDark) => GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: darkGold,
  );

  static TextStyle labelStyle(bool isDark) => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: isDark ? darkTextSecondary : textSecondary,
    letterSpacing: 1.2,
  );
  
  // Legacy helpers kept for compatibility
  static TextStyle h1(bool isDark) => AppTheme.getTextTheme(isDark).displayLarge!;
  static TextStyle h2(bool isDark) => AppTheme.getTextTheme(isDark).headlineMedium!;
  static TextStyle body(bool isDark) => AppTheme.getTextTheme(isDark).bodyMedium!;
  static TextStyle muted(bool isDark) => AppTheme.getTextTheme(isDark).bodySmall!;
}

class AppTheme {
  static ThemeData buildTheme(bool isDark) {
    final textTheme = getTextTheme(isDark);
    final colorScheme = ColorScheme.fromSeed(
      brightness: isDark ? Brightness.dark : Brightness.light,
      seedColor: AppColors.primary(isDark),
      primary: AppColors.primary(isDark),
      surface: AppColors.surface(isDark),
      onSurface: AppColors.textMain(isDark),
    );
    
    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: AppColors.bg(isDark),
      textTheme: textTheme,
      colorScheme: colorScheme,
      
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg(isDark),
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.textMain(isDark),
        ),
        iconTheme: IconThemeData(color: AppColors.textMain(isDark)),
      ),
      
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary(isDark),
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.inputBg(isDark),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.border(isDark)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.primary(isDark), width: 2),
        ),
        labelStyle: GoogleFonts.inter(
          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          fontSize: 14,
        ),
        floatingLabelStyle: GoogleFonts.inter(
          color: AppColors.primary(isDark),
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
        hintStyle: GoogleFonts.inter(
          color: isDark ? AppColors.darkTextSecondary : AppColors.textMutedColor,
          fontSize: 14,
        ),
      ),
      
      cardTheme: CardThemeData(
        color: AppColors.surface(isDark),
        elevation: isDark ? 4 : 2,
        shadowColor: isDark ? Colors.black45 : const Color(0x1A000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      dividerTheme: DividerThemeData(
        color: AppColors.border(isDark).withOpacity(0.5),
        thickness: 1,
      ),
    );
  }

  static TextTheme getTextTheme(bool isDark) {
    final mainColor = AppColors.textMain(isDark);
    final subColor = AppColors.textSub(isDark);

    return TextTheme(
      // Headings (Poppins)
      displayLarge: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: mainColor),
      displayMedium: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: mainColor),
      displaySmall: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: mainColor),
      
      headlineLarge: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: mainColor),
      headlineMedium: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: mainColor),
      headlineSmall: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: mainColor),
      
      titleLarge: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: mainColor),
      titleMedium: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500, color: mainColor),
      titleSmall: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: subColor),
      
      // Body Text (Inter)
      bodyLarge: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500, color: mainColor),
      bodyMedium: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.normal, color: mainColor),
      bodySmall: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.normal, color: subColor),
      
      // Label Text (Inter)
      labelLarge: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: mainColor),
      labelMedium: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: subColor),
      labelSmall: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.normal, color: subColor),
    );
  }
}

class AppDesign {
  static const double borderRadius = 16.0; 
  static const double cardPadding = 24.0;
  
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 20,
      offset: const Offset(0, 10),
    )
  ];
}
