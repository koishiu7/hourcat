/// 工时娘 · 夏日海边蓝色主题（贴合 art/style-guide.md 视觉规范）
library;

import 'package:flutter/material.dart';

class AppColors {
  // 夏日海边核心色板
  static const Color ink = Color(0xFF1B3A57); // 线稿 / 深海藏青
  static const Color inkSoft = Color(0xFF5C7C94); // 次要文字
  static const Color sea = Color(0xFF2E90C8); // 主色海水蓝
  static const Color seaDeep = Color(0xFF1F6E9C); // 深海蓝
  static const Color seaLight = Color(0xFFA8DFF3); // 浅海填充
  static const Color sky = Color(0xFF7FCFEF); // 天蓝（周末）
  static const Color coral = Color(0xFFFF8A6B); // 珊瑚橙（加班/强调）
  static const Color coralSoft = Color(0xFFFFEDE8); // 珊瑚浅粉底
  static const Color pinkGlow = Color(0xFFFFD8E4); // 首页角色淡粉光晕
  static const Color sand = Color(0xFFFFE9C8); // 沙滩暖米（背景底部）
  static const Color paper = Color(0xFFEFF9FD); // 天空纸面浅蓝
  static const Color paperTint = Color(0xFFF6FBFE); // 浅卡片块底色
  static const Color card = Color(0xFFFFFFFF); // 卡片纯白
  static const Color line = Color(0xFFD6EBF5); // 分割线
  static const Color weekendBg = Color(0xFFDDF3FC); // 周末底色
  static const Color holidayBg = Color(0xFFFFEAE4); // 节假日底色
  static const Color danger = Color(0xFFE24B4A); // 扣款 / 危险红
  static const Color gold = Color(0xFFF0B429); // 调休补班金
  static const Color mint = Color(0xFF2FA88B); // 到手实发 / 补贴绿
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.sea,
        primary: AppColors.sea,
        secondary: AppColors.coral,
        surface: AppColors.paper,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: AppColors.paper,
      fontFamily: 'sans-serif',
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.sea,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.ink, width: 1.5),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.ink, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paperTint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.line, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.sea, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      ),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: AppColors.seaLight,
        backgroundColor: AppColors.paperTint,
        side: const BorderSide(color: AppColors.line),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
