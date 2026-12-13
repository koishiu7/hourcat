/// 工时娘 v3.0 · 终末地工业秩序感 × P1 晴空清透玻璃（浅色 + 深色双主题）
library;

import 'package:flutter/material.dart';

/// 静态语义基础色（兼容逻辑层或常量引用）
class AppColors {
  static const Color primary = Color(0xFF2563EB); // 晴空蓝
  static const Color primaryDark = Color(0xFF38BDF8); // 夜航冰蓝
  static const Color violet = Color(0xFF7C3AED); // 雾紫
  static const Color violetDark = Color(0xFF818CF8); // 夜航靛紫
  static const Color pink = Color(0xFFEC4899); // 加班珊瑚粉
  static const Color pinkDark = Color(0xFFF472B6); // 夜航柔粉
  static const Color mint = Color(0xFF059669); // 到手实发绿
  static const Color mintDark = Color(0xFF34D399); // 夜航薄荷绿
  static const Color danger = Color(0xFFE11D48); // 扣款/警告红
  static const Color dangerDark = Color(0xFFFB7185);
  static const Color gold = Color(0xFFD97706); // 补班金
  static const Color goldDark = Color(0xFFFBBF24);
}

/// 响应式浅/深玻璃色板（通过 `GlassPalette.of(context)` 统一获取）
class GlassPalette {
  final bool isDark;
  final List<Color> bgGradient;
  final Color gridLine;
  final Color watermark;
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassSubFill;
  final Color glassBorder;
  final Color glassShadow;
  final Color ink;
  final Color inkSoft;
  final Color divider;
  final Color primary;
  final Color secondary;
  final List<Color> ctaGradient;
  final Color otAccent;
  final Color mintAccent;
  final Color dangerAccent;
  final Color goldAccent;
  final Color weekendFill;
  final Color holidayFill;
  final Color makeupFill;
  final Color sheetBg;

  const GlassPalette._({
    required this.isDark,
    required this.bgGradient,
    required this.gridLine,
    required this.watermark,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassSubFill,
    required this.glassBorder,
    required this.glassShadow,
    required this.ink,
    required this.inkSoft,
    required this.divider,
    required this.primary,
    required this.secondary,
    required this.ctaGradient,
    required this.otAccent,
    required this.mintAccent,
    required this.dangerAccent,
    required this.goldAccent,
    required this.weekendFill,
    required this.holidayFill,
    required this.makeupFill,
    required this.sheetBg,
  });

  static const GlassPalette light = GlassPalette._(
    isDark: false,
    bgGradient: [
      Color(0xFFCBE3FF),
      Color(0xFFE7EFFF),
      Color(0xFFEFE8FF),
      Color(0xFFF8E9F3),
    ],
    gridLine: Color(0x0D1E40AF),
    watermark: Color(0x0E1E3A8A),
    glassFill: Color(0x99FFFFFF),
    glassFillStrong: Color(0xCCFFFFFF),
    glassSubFill: Color(0x66FFFFFF),
    glassBorder: Color(0xD9FFFFFF),
    glassShadow: Color(0x1F3B82F6),
    ink: Color(0xFF0F172A),
    inkSoft: Color(0xFF64748B),
    divider: Color(0x261E3A8A),
    primary: Color(0xFF2563EB),
    secondary: Color(0xFF7C3AED),
    ctaGradient: [Color(0xFF2563EB), Color(0xFF7C3AED)],
    otAccent: Color(0xFFEC4899),
    mintAccent: Color(0xFF059669),
    dangerAccent: Color(0xFFE11D48),
    goldAccent: Color(0xFFD97706),
    weekendFill: Color(0x333B82F6),
    holidayFill: Color(0x2EEC4899),
    makeupFill: Color(0x2EF59E0B),
    sheetBg: Color(0xF5F6FAFF),
  );

  static const GlassPalette dark = GlassPalette._(
    isDark: true,
    bgGradient: [
      Color(0xFF091126),
      Color(0xFF101733),
      Color(0xFF1D1536),
      Color(0xFF13182D),
    ],
    gridLine: Color(0x1294A3B8),
    watermark: Color(0x1094C5FF),
    glassFill: Color(0x94141C34),
    glassFillStrong: Color(0xC217213E),
    glassSubFill: Color(0x590F172A),
    glassBorder: Color(0x3694C5FF),
    glassShadow: Color(0x66000000),
    ink: Color(0xFFF1F5F9),
    inkSoft: Color(0xFF94A3B8),
    divider: Color(0x2994C5FF),
    primary: Color(0xFF38BDF8),
    secondary: Color(0xFF818CF8),
    ctaGradient: [Color(0xFF3B82F6), Color(0xFF8B5CF6)],
    otAccent: Color(0xFFF472B6),
    mintAccent: Color(0xFF34D399),
    dangerAccent: Color(0xFFFB7185),
    goldAccent: Color(0xFFFBBF24),
    weekendFill: Color(0x2B38BDF8),
    holidayFill: Color(0x2BF472B6),
    makeupFill: Color(0x29FBBF24),
    sheetBg: Color(0xF511182D),
  );

  static GlassPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class AppTheme {
  static ThemeData get light => _build(GlassPalette.light);
  static ThemeData get dark => _build(GlassPalette.dark);

  static ThemeData _build(GlassPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.primary,
        primary: p.primary,
        secondary: p.secondary,
        brightness: brightness,
      ),
      scaffoldBackgroundColor: p.bgGradient.first,
      fontFamily: 'sans-serif',
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.glassBorder, width: 1.2),
          backgroundColor: p.glassSubFill,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? const Color(0xFF1E293B) : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.glassSubFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      ),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: p.primary.withValues(alpha: p.isDark ? 0.28 : 0.16),
        backgroundColor: p.glassSubFill,
        side: BorderSide(color: p.glassBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.sheetBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.glassBorder),
        ),
      ),
    );
  }
}
