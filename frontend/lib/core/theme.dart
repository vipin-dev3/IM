import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Brand Primary & Accents
  static const Color primaryBlue = Color(0xFF7CC6FF); 
  static const Color primaryVibrant = Color(0xFF2563EB); // Modern SaaS Indigo/Blue
  static const Color primaryIndigo = Color(0xFF4F46E5); 
  static const Color primarySky = Color(0xFF0284C7); 
  static const Color accentCyan = Color(0xFF06B6D4);
  static const Color accentViolet = Color(0xFF8B5CF6);
  static const Color accentEmerald = Color(0xFF10B981);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentRose = Color(0xFFF43F5E);
  
  static const Color emerald500 = Color(0xFF10B981);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color rose500 = Color(0xFFF43F5E);
  static const Color indigo500 = Color(0xFF4F46E5);
  static const Color blue500 = Color(0xFF2563EB);
  static const Color sky500 = Color(0xFF0EA5E9);
  
  // Design System Colors (Light)
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMutedColor = Color(0xFF9CA3AF);
  static const Color darkGold = Color(0xFFB8860B);
  
  static const Color slate50 = Color(0xFFF8FAFC);   
  static const Color slate100 = Color(0xFFF1F5F9);  
  static const Color slate200 = Color(0xFFE2E8F0);  
  static const Color slate300 = Color(0xFFCBD5E1);  
  static const Color slate400 = Color(0xFF94A3B8);  
  static const Color slate500 = Color(0xFF64748B);  
  static const Color slate600 = Color(0xFF475569);  
  static const Color slate700 = Color(0xFF334155);  
  static const Color slate800 = Color(0xFF1E293B);  
  static const Color slate900 = Color(0xFF0F172A);  
  static const Color slate950 = Color(0xFF020617);  
  
  // Dark Mode Palette (Executive Obsidian & Sapphire)
  static const Color darkBg = Color(0xFF0F172A);      
  static const Color darkSurface = Color(0xFF1E293B); 
  static const Color darkCardHover = Color(0xFF26334D);
  static const Color darkInput = Color(0xFF1E293B);   
  static const Color darkBorder = Color(0xFF334155);  
  static const Color darkTextMain = Color(0xFFF1F5F9); 
  static const Color darkTextSecondary = Color(0xFF94A3B8); 
  static const Color darkTextMuted = Color(0xFF94A3B8); 
  
  // Color accessors (Using explicit static methods to avoid conflicts)
  static Color bg(bool isDark) => isDark ? darkBg : Colors.white;
  static Color surface(bool isDark) => isDark ? darkSurface : Colors.white;
  static Color surfaceSubtle(bool isDark) => isDark ? const Color(0xFF162032) : const Color(0xFFF8FAFC);
  static Color textMain(bool isDark) => isDark ? darkTextMain : textPrimary;
  static Color textSub(bool isDark) => isDark ? darkTextSecondary : textSecondary;
  static Color textMuted(bool isDark) => isDark ? darkTextSecondary : textMutedColor;
  static Color border(bool isDark) => isDark ? darkBorder : slate200;
  static Color borderSubtle(bool isDark) => isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0);
  static Color inputBg(bool isDark) => isDark ? darkInput : slate100;
  
  static Color primary(bool isDark) => primaryBlue;
  static const Color successColor = Color(0xFF10B981); 
  static const Color warningColor = Color(0xFFF59E0B); 
  static const Color dangerColor = Color(0xFFEF4444);  
  static const Color success = Color(0xFF10B981); 
  static const Color warning = Color(0xFFF59E0B); 
  static const Color danger = Color(0xFFEF4444);  
  static const Color info = Color(0xFF3B82F6);

  static Color successMethod(bool isDark) => successColor; 
  static Color warningMethod(bool isDark) => warningColor; 
  static Color dangerMethod(bool isDark) => dangerColor;  

  // Status Badges
  static Color statusHealthyBg(bool isDark) => isDark ? const Color(0x1F10B981) : const Color(0x2910B981);
  static Color statusWarningBg(bool isDark) => isDark ? const Color(0x1FF59E0B) : const Color(0x29F59E0B);
  static Color statusDangerBg(bool isDark) => isDark ? const Color(0x1FEF4444) : const Color(0x29EF4444);

  // High-Impact Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF0284C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF1D4ED8), Color(0xFF0284C7), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient aiBannerGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF2563EB), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetGradient = LinearGradient(
    colors: [Color(0xFF7C3AED), Color(0xFF8B5CF6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient glassGradient(bool isDark) => LinearGradient(
    colors: isDark 
      ? [const Color(0xFF1E293B).withValues(alpha: 0.8), const Color(0xFF0F172A).withValues(alpha: 0.8)]
      : [Colors.white.withValues(alpha: 0.95), const Color(0xFFF8FAFC).withValues(alpha: 0.95)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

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

  // Standard Text Styles
  static TextStyle display(bool isDark) => GoogleFonts.poppins(
    fontSize: 36, 
    fontWeight: FontWeight.w900, 
    color: textMain(isDark), 
    letterSpacing: -1.0,
    height: 1.15,
  );

  static TextStyle h1(bool isDark) => GoogleFonts.poppins(
    fontSize: 24, 
    fontWeight: FontWeight.w800, 
    color: textMain(isDark), 
    letterSpacing: -0.5,
  );

  static TextStyle h2(bool isDark) => GoogleFonts.poppins(
    fontSize: 20, 
    fontWeight: FontWeight.w700, 
    color: textMain(isDark), 
    letterSpacing: -0.5,
  );

  static TextStyle h3(bool isDark) => GoogleFonts.poppins(
    fontSize: 16, 
    fontWeight: FontWeight.w600, 
    color: textMain(isDark), 
  );

  static TextStyle body(bool isDark) => GoogleFonts.poppins(
    fontSize: 14, 
    color: textMain(isDark),
    height: 1.5,
  );

  static TextStyle muted(bool isDark) => GoogleFonts.poppins(
    fontSize: 13,
    color: textMuted(isDark),
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static TextStyle metricFigure(bool isDark, {double size = 26}) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: FontWeight.w900,
    color: textMain(isDark),
    letterSpacing: -0.8,
  );
}

class AppDesign {
  static const double borderRadius = 16.0;
  static const double cardPadding = 24.0;
  
  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 20,
      offset: const Offset(0, 10),
    )
  ];

  static List<BoxShadow> cardShadow(bool isDark) => [
    BoxShadow(
      color: isDark ? Colors.black.withValues(alpha: 0.45) : const Color(0xFF0F172A).withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 8),
    )
  ];

  static List<BoxShadow> hoverShadow(bool isDark) => [
    BoxShadow(
      color: isDark ? const Color(0xFF2563EB).withValues(alpha: 0.28) : const Color(0xFF2563EB).withValues(alpha: 0.16),
      blurRadius: 26,
      offset: const Offset(0, 12),
    )
  ];

  static List<BoxShadow> glowShadow(Color color, {double opacity = 0.25}) => [
    BoxShadow(
      color: color.withValues(alpha: opacity),
      blurRadius: 24,
      spreadRadius: -2,
      offset: const Offset(0, 8),
    )
  ];

  static Border subtleBorder(bool isDark) => Border.all(
    color: isDark ? const Color(0xFF334155).withValues(alpha: 0.6) : const Color(0xFFE2E8F0),
    width: 1,
  );
}
