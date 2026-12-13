/// 工时娘 · 本地存储（shared_preferences）
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pay.dart';
import 'weather.dart';

class AppState {
  PaySettings settings;
  List<WorkRecord> records;
  String month; // YYYY-MM
  Set<String> restDays; // 休息日集合

  AppState({
    required this.settings,
    required this.records,
    required this.month,
    required this.restDays,
  });
}

class Store {
  static const String _key = 'hourcat.v2';
  static const String _cityKey = 'hourcat.city';
  static const String _cityObjKey = 'hourcat.cityObj';
  static const String _weatherCacheKey = 'hourcat.weatherCache';
  static const String _themeModeKey = 'hourcat.themeMode';
  static const String _mascotModeKey = 'hourcat.mascotMode';
  static const String _langModeKey = 'hourcat.langMode';

  /// 加载状态
  static Future<AppState> load() async {
    PaySettings settings = const PaySettings();
    List<WorkRecord> records = [];
    String month = Pay.monthKey(DateTime.now());
    Set<String> restDays = {};

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final parsed = parseBackupJson(raw);
        if (parsed != null) return parsed;
      }
    } catch (_) {
      // 数据损坏时回退默认
    }

    return AppState(
      settings: settings,
      records: records,
      month: month,
      restDays: restDays,
    );
  }

  /// 序列化为可导出的 JSON 备份字符串
  static String encodeBackupJson(AppState state) {
    final data = {
      'version': '2.1',
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 从 JSON 字符串解析备份（兼容 v2.0 与 v2.1）
  static AppState? parseBackupJson(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return null;
      final settings = PaySettings.fromJson(data['settings'] as Map<String, dynamic>?);
      final records = (data['records'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WorkRecord.fromJson)
          .toList();
      var month = Pay.monthKey(DateTime.now());
      final m = data['month'] as String?;
      if (m != null && RegExp(r'^\d{4}-\d{2}$').hasMatch(m)) month = m;
      final restDays =
          (data['restDays'] as List? ?? []).map((e) => e.toString()).toSet();
      return AppState(
        settings: settings,
        records: records,
        month: month,
        restDays: restDays,
      );
    } catch (_) {
      return null;
    }
  }

  /// 保存状态
  static Future<void> save(AppState state) async {
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
    };
    await prefs.setString(_key, jsonEncode(data));
  }

  /// 读取/写入城市（兼容自定义经纬度城市）
  static Future<CityInfo> loadCityInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final rawObj = prefs.getString(_cityObjKey);
    if (rawObj != null && rawObj.isNotEmpty) {
      try {
        final map = jsonDecode(rawObj) as Map<String, dynamic>;
        return CityInfo.fromJson(map);
      } catch (_) {}
    }
    final name = prefs.getString(_cityKey) ?? '东莞大宁';
    return cityCoords(name);
  }

  static Future<void> saveCityInfo(CityInfo city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city.name);
    await prefs.setString(_cityObjKey, jsonEncode(city.toJson()));
  }

  /// 缓存天气数据，断网时降级展示
  static Future<Weather?> loadCachedWeather(String cityName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_weatherCacheKey);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final w = Weather.fromCacheJson(map);
      if (w.city == cityName) return w;
    } catch (_) {}
    return null;
  }

  static Future<void> saveCachedWeather(Weather weather) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_weatherCacheKey, jsonEncode(weather.toCacheJson()));
    } catch (_) {}
  }

  /// 读取/写入外观主题模式（system / light / dark）
  static Future<String> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_themeModeKey) ?? 'system';
    } catch (_) {
      return 'system';
    }
  }

  static Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }

  /// 读取/写入首页立绘模式（endfield / classic / minimal）
  static Future<String> loadMascotMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_mascotModeKey) ?? 'endfield';
    } catch (_) {
      return 'endfield';
    }
  }

  static Future<void> saveMascotMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mascotModeKey, mode);
  }

  /// 读取/写入语言模式（system / zh / en）
  static Future<String> loadLangMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_langModeKey) ?? 'system';
    } catch (_) {
      return 'system';
    }
  }

  static Future<void> saveLangMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langModeKey, mode);
  }
}
