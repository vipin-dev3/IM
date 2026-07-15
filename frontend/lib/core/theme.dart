import 'package:flutter/material.dart';

class AppColors {
  // Primary color requested by user: #7CC6FF
  static const Color primaryBlue = Color(0xFF7CC6FF); 
  
  static const Color slate50 = Color(0xFFF8FAFC);   // Background light
  static const Color slate100 = Color(0xFFF1F5F9);  // Input Bg light
  static const Color slate200 = Color(0xFFE2E8F0);  // Border light
  static const Color slate600 = Color(0xFF475569);  // Muted Text light
  static const Color slate900 = Color(0xFF0F172A);  // Main Text light
  
  // Refined Dark Mode Palette
  static const Color darkBg = Color(0xFF0F172A);      // Deep blue/black
  static const Color darkSurface = Color(0xFF1E293B); // Slightly lighter
  static const Color darkInput = Color(0xFF1E293B);   // Input background
  static const Color darkBorder = Color(0xFF334155);  // Subtle border
  static const Color darkTextMain = Color(0xFFF1F5F9); // Near white
  static const Color darkTextMuted = Color(0xFF94A3B8); // Grayish blue
  
  static Color bg(bool isDark) => isDark ? darkBg : Colors.white;
  static Color surface(bool isDark) => isDark ? darkSurface : Colors.white;
  static Color textMain(bool isDark) => isDark ? darkTextMain : slate900;
  static Color textMuted(bool isDark) => isDark ? darkTextMuted : slate600;
  static Color border(bool isDark) => isDark ? darkBorder : slate200;
  static Color inputBg(bool isDark) => isDark ? darkInput : slate100;
  
  static Color primary = primaryBlue;
  static Color success = const Color(0xFF10B981); 
  static Color warning = const Color(0xFFF59E0B); 
  static Color danger = const Color(0xFFEF4444);  

  // Text Styles
  static TextStyle h1(bool isDark) => TextStyle(
    fontSize: 32, 
    fontWeight: FontWeight.w800, 
    color: textMain(isDark), 
    letterSpacing: -0.5
  );

  static TextStyle h2(bool isDark) => TextStyle(
    fontSize: 24, 
    fontWeight: FontWeight.w700, 
    color: textMain(isDark), 
    letterSpacing: -0.5
  );

  static TextStyle body(bool isDark) => TextStyle(
    fontSize: 14, 
    color: textMain(isDark)
  );

  static TextStyle muted(bool isDark) => TextStyle(
    fontSize: 13, 
    color: textMuted(isDark),
    fontWeight: FontWeight.w500
  );
}

class AppDesign {
  static const double borderRadius = 24.0;
  static const double cardPadding = 24.0;
  
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 20,
      offset: const Offset(0, 10),
    )
  ];
}
