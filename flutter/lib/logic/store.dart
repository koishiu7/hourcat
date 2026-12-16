/// EndShift v3.2 · Local Storage & Unified Schema v2.2 (Backward compatible with v3.1+)
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pay.dart';
import 'weather.dart';
import 'expense.dart';
import 'webdav.dart';

class AppState {
  PaySettings settings;
  List<WorkRecord> records;
  String month; // YYYY-MM
  Set<String> restDays; // 休息日集合
  List<ExpenseRecord> expenses; // v2.2 新增开支账单（向后兼容旧版）
  String updatedAt; // ISO8601 时间戳（用于多端 WebDAV 智能合并）

  AppState({
    required this.settings,
    required this.records,
    required this.month,
    required this.restDays,
    List<ExpenseRecord>? expenses,
    this.updatedAt = '',
  }) : expenses = expenses ?? [];
}

class Store {
  static const String _key = 'hourcat.v2';
  static const String _cityKey = 'hourcat.city';
  static const String _cityObjKey = 'hourcat.cityObj';
  static const String _weatherCacheKey = 'hourcat.weatherCache';
  static const String _themeModeKey = 'hourcat.themeMode';
  static const String _mascotModeKey = 'hourcat.mascotMode';
  static const String _langModeKey = 'hourcat.langMode';
  static const String _webDavKey = 'hourcat.webdav.local';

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
      expenses: [],
    );
  }

  /// 序列化为可导出的统一 Schema v2.2 JSON（v3.1 可无损读取 settings/records/month/restDays）
  static String encodeBackupJson(AppState state) {
    final nowIso = DateTime.now().toIso8601String();
    final data = {
      'schemaVersion': '2.2',
      'version': '2.2',
      'exportedAt': nowIso,
      'updatedAt': state.updatedAt.isNotEmpty ? state.updatedAt : nowIso,
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
      'expenses': state.expenses.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 从 JSON 字符串解析备份（完全兼容 v2.0 / v2.1 / v2.2）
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
      final expenses = (data['expenses'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ExpenseRecord.fromJson)
          .toList();
      final updatedAt = (data['updatedAt'] as String?) ??
          (data['exportedAt'] as String?) ??
          '';
      return AppState(
        settings: settings,
        records: records,
        month: month,
        restDays: restDays,
        expenses: expenses,
        updatedAt: updatedAt,
      );
    } catch (_) {
      return null;
    }
  }

  /// 多端 WebDAV 智能合并（保护 v3.1 / v3.2 及未来版本记录不互相覆盖丢失）
  static AppState smartMerge(AppState local, AppState remote) {
    // 1. 合并工时记录：按日期对齐，已完结(有 outTime)优先，其次按 id 较新者
    final recByDate = <String, WorkRecord>{};
    for (final r in remote.records) {
      recByDate[r.date] = r;
    }
    for (final l in local.records) {
      final existing = recByDate[l.date];
      if (existing == null) {
        recByDate[l.date] = l;
      } else {
        final lDone = l.outTime != null && l.outTime!.isNotEmpty;
        final rDone = existing.outTime != null && existing.outTime!.isNotEmpty;
        if (lDone && !rDone) {
          recByDate[l.date] = l;
        } else if (!lDone && rDone) {
          // keep remote completed record
        } else {
          // both completed or both ongoing: prefer newer id or longer note
          final lTs = int.tryParse(l.id) ?? 0;
          final rTs = int.tryParse(existing.id) ?? 0;
          if (lTs >= rTs) {
            recByDate[l.date] = l;
          }
        }
      }
    }
    final mergedRecords = recByDate.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // 2. 合并休息日（并集，排除已有工时记录的日期）
    final mergedRest = <String>{...remote.restDays, ...local.restDays}
      ..removeWhere((d) => recByDate.containsKey(d));

    // 3. 合并开支账单（按 orderId/id 去重，保留 updatedAt 较新者）
    final expMap = <String, ExpenseRecord>{};
    for (final e in remote.expenses) {
      final k = e.orderId.isNotEmpty ? e.orderId.toUpperCase() : e.id;
      expMap[k] = e;
    }
    for (final e in local.expenses) {
      final k = e.orderId.isNotEmpty ? e.orderId.toUpperCase() : e.id;
      final ex = expMap[k];
      if (ex == null || e.updatedAt.compareTo(ex.updatedAt) >= 0) {
        expMap[k] = e;
      }
    }
    final mergedExpenses = expMap.values.toList()
      ..sort((a, b) => '${b.date} ${b.time}'.compareTo('${a.date} ${a.time}'));

    // 4. 设置以整体 updatedAt 较新的一方为准
    final useRemoteSettings = remote.updatedAt.isNotEmpty &&
        remote.updatedAt.compareTo(local.updatedAt) > 0;

    return AppState(
      settings: useRemoteSettings ? remote.settings : local.settings,
      records: mergedRecords,
      month: local.month.isNotEmpty ? local.month : remote.month,
      restDays: mergedRest,
      expenses: mergedExpenses,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  /// 保存状态
  static Future<void> save(AppState state) async {
    final prefs = await SharedPreferences.getInstance();
    state.updatedAt = DateTime.now().toIso8601String();
    final data = {
      'schemaVersion': '2.2',
      'version': '2.2',
      'updatedAt': state.updatedAt,
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
      'expenses': state.expenses.map((e) => e.toJson()).toList(),
    };
    await prefs.setString(_key, jsonEncode(data));
  }

  /// 读取/写入 WebDAV 本地凭据（绝不导出到备份 JSON）
  static Future<WebDavConfig> loadWebDavConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_webDavKey);
      if (raw != null && raw.isNotEmpty) {
        return WebDavConfig.fromLocalJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {}
    return const WebDavConfig();
  }

  static Future<void> saveWebDavConfig(WebDavConfig cfg) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_webDavKey, jsonEncode(cfg.toLocalJson()));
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

  /// 读取/写入外观主题模式（standard / nightshift / redline，兼容旧版 light / dark / system）
  static Future<String> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_themeModeKey) ?? 'standard';
    } catch (_) {
      return 'standard';
    }
  }

  static Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }

  /// 读取/写入首页佩丽卡立绘开关（endfield / minimal；自动迁移旧版 classic -> endfield）
  static Future<String> loadMascotMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_mascotModeKey) ?? 'endfield';
      return raw == 'minimal' ? 'minimal' : 'endfield';
    } catch (_) {
      return 'endfield';
    }
  }

  static Future<void> saveMascotMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mascotModeKey, mode == 'minimal' ? 'minimal' : 'endfield');
  }

  /// 读取/写入语言模式（en 默认 / zh / zh_TW）
  static Future<String> loadLangMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_langModeKey) ?? 'en';
    } catch (_) {
      return 'en';
    }
  }

  static Future<void> saveLangMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langModeKey, mode);
  }
}
