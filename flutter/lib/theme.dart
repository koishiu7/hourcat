/// 工时娘 · 夏日海边蓝色主题
library;

import 'package:flutter/material.dart';

class AppColors {
  // 海边蓝色系
  static const Color ink = Color(0xFF1B3A57); // 深海藏青
  static const Color sea = Color(0xFF2E90C8); // 海水蓝
  static const Color seaLight = Color(0xFFA8DFF3); // 浅海
  static const Color coral = Color(0xFFFF8A6B); // 珊瑚橙
  static const Color paper = Color(0xFFF7FBFE); // 纸面浅蓝白
  static const Color card = Color(0xFFFFFFFF); // 卡片白
  static const Color line = Color(0xFFD8E6F0); // 分隔线
  static const Color inkSoft = Color(0xFF6B8296); // 柔和文字
  static const Color weekendBg = Color(0xFFD8EFFB); // 周末底色
  static const Color holidayBg = Color(0xFFFFE9E4); // 节假日底色
  static const Color danger = Color(0xFFE24B4A); // 危险/扣款红
  static const Color gold = Color(0xFFF0B429); // 补班黄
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
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line, width: 1),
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
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.sea, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}
