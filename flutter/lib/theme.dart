/// EndShift v3.3 · Swiss-Industrial Endfield Design System
/// Three-state single-accent signature + calm semantic Rest & Weather palette:
/// - Standard: Cool Paper #F4F5F7 + Acid Yellow #FFFA00
/// - Nightshift: Matte Charcoal #0A0C0F + Fluorescent Green #B6FF00
/// - Redline: Matte Charcoal #0A0C0F + Alert Red #FF2E3B
library;

import 'package:flutter/material.dart';
import 'ef/tokens.dart';

@immutable
class EndShiftColors extends ThemeExtension<EndShiftColors> {
  const EndShiftColors({
    required this.isDark,
    required this.isRedline,
    required this.paper,
    required this.panel,
    required this.subPanel,
    required this.ink,
    required this.ink2,
    required this.rule,
    required this.gridLine,
    required this.chip,
    required this.signal,
    required this.onSignal,
    required this.danger,
    required this.onDanger,
    required this.restAccent,
    required this.restBg,
    required this.weatherRain,
    required this.weatherSun,
    required this.weatherGood,
  });

  final bool isDark;
  final bool isRedline;
  final Color paper;
  final Color panel;
  final Color subPanel;
  final Color ink;
  final Color ink2;
  final Color rule;
  final Color gridLine;
  final Color chip;
  final Color signal;
  final Color onSignal;
  final Color danger;
  final Color onDanger;

  /// Calm slate-teal semantic palette for Rest days / Rest button
  final Color restAccent;
  final Color restBg;

  /// Restrained semantic colors for Weather charts & icons
  final Color weatherRain;
  final Color weatherSun;
  final Color weatherGood;

  bool get isOverload => isRedline;

  /// Standard（日间标准）：冷灰白纸底 #F4F5F7 + 轻盈 1px 灰线 #E2E5EA + 单亮色酸黄 #FFFA00
  static const standard = EndShiftColors(
    isDark: false,
    isRedline: false,
    paper: Color(0xFFF4F5F7),
    panel: Color(0xFFFFFFFF),
    subPanel: Color(0xFFECEEF2),
    ink: Color(0xFF141414),
    ink2: Color(0xFF5A606A),
    rule: Color(0xFFE2E5EA),
    gridLine: Color(0x10141414),
    chip: Color(0xFFE8EAEE),
    signal: Color(0xFFFFFA00),
    onSignal: Color(0xFF141414),
    danger: Color(0xFFD92626),
    onDanger: Color(0xFFFFFFFF),
    restAccent: Color(0xFF0D9488),
    restBg: Color(0xFFE6F6F4),
    weatherRain: Color(0xFF0284C7),
    weatherSun: Color(0xFFD97706),
    weatherGood: Color(0xFF16A34A),
  );

  /// Nightshift（夜班模式）：哑光深炭黑底 #0A0C0F + 单亮色荧光绿 #B6FF00
  static const nightshift = EndShiftColors(
    isDark: true,
    isRedline: false,
    paper: Color(0xFF0A0C0F),
    panel: Color(0xFF12151B),
    subPanel: Color(0xFF181C24),
    ink: Color(0xFFF4F6F8),
    ink2: Color(0xFF8C94A0),
    rule: Color(0xFF242A34),
    gridLine: Color(0x12FFFFFF),
    chip: Color(0xFF1C212A),
    signal: Color(0xFFB6FF00),
    onSignal: Color(0xFF0A0C0F),
    danger: Color(0xFFFF2E3B),
    onDanger: Color(0xFFFFFFFF),
    restAccent: Color(0xFF2DD4BF),
    restBg: Color(0xFF0F2A29),
    weatherRain: Color(0xFF38BDF8),
    weatherSun: Color(0xFFFBBF24),
    weatherGood: Color(0xFF4ADE80),
  );

  /// Redline（临界红）：哑光深炭黑底 #0A0C0F + 单亮色警示红 #FF2E3B
  static const redline = EndShiftColors(
    isDark: true,
    isRedline: true,
    paper: Color(0xFF0A0C0F),
    panel: Color(0xFF12151B),
    subPanel: Color(0xFF1A1417),
    ink: Color(0xFFF4F6F8),
    ink2: Color(0xFF949CA8),
    rule: Color(0xFF2B2528),
    gridLine: Color(0x12FFFFFF),
    chip: Color(0xFF1E191C),
    signal: Color(0xFFFF2E3B),
    onSignal: Color(0xFFFFFFFF),
    danger: Color(0xFFFF2E3B),
    onDanger: Color(0xFFFFFFFF),
    restAccent: Color(0xFF2DD4BF),
    restBg: Color(0xFF0F2A29),
    weatherRain: Color(0xFF38BDF8),
    weatherSun: Color(0xFFFBBF24),
    weatherGood: Color(0xFF4ADE80),
  );

  static const nightshiftOverload = redline;

  static EndShiftColors of(BuildContext context) =>
      Theme.of(context).extension<EndShiftColors>() ?? standard;

  EfColors toEfColors() => EfColors(
        paper: paper,
        panel: panel,
        ink: ink,
        ink2: ink2,
        rule: rule,
        chip: chip,
        trace: isDark ? signal : ink,
        tagBg: isDark ? chip : ink,
        tagFg: isDark ? ink : panel,
        danger: danger,
        scrim: isDark ? const Color(0xB3000000) : const Color(0x80141414),
        signal: signal,
      );

  @override
  EndShiftColors copyWith() => this;

  @override
  EndShiftColors lerp(EndShiftColors? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

/// 等宽数字与工业排版样式辅助
abstract final class EfMono {
  static TextStyle num(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color? color,
    double? height,
    double letterSpacing = -0.3,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle tag(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color? color,
    double letterSpacing = 1.0,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

class AppTheme {
  static final ThemeData standard = _build(EndShiftColors.standard);
  static ThemeData get light => standard;
  static final ThemeData _nightshift = _build(EndShiftColors.nightshift);
  static ThemeData get dark => _nightshift;
  static final ThemeData redline = _build(EndShiftColors.redline);

  static ThemeData nightshift({bool overload = false}) =>
      overload ? redline : _nightshift;

  static ThemeData forVariant(String variant) {
    switch (variant) {
      case 'nightshift':
      case 'dark':
        return _nightshift;
      case 'redline':
        return redline;
      default:
        return standard;
    }
  }

  static ThemeData _build(EndShiftColors c) {
    final b = c.isDark ? Brightness.dark : Brightness.light;
    final ef = c.toEfColors();

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: c.paper,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      colorScheme: ColorScheme(
        brightness: b,
        primary: c.ink,
        onPrimary: c.paper,
        secondary: c.signal,
        onSecondary: c.onSignal,
        error: c.danger,
        onError: c.onDanger,
        surface: c.panel,
        onSurface: c.ink,
      ),
      dividerTheme: DividerThemeData(
        color: c.rule,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.ink,
        selectionColor: c.signal.withValues(alpha: 0.35),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.isDark ? const Color(0xFF1A1F28) : const Color(0xFF141414),
        contentTextStyle: const TextStyle(
          color: Color(0xFFF4F6F8),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.subPanel,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: c.rule, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: c.rule, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: c.isDark ? c.signal : c.ink, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: c.rule, width: 1),
        ),
      ),
      extensions: [c, ef],
    );
  }
}
