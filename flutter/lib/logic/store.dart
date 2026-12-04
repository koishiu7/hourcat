/// 工时娘 · 本地存储（shared_preferences）
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pay.dart';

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
        final data = jsonDecode(raw) as Map<String, dynamic>;
        settings = PaySettings.fromJson(data['settings'] as Map<String, dynamic>?);
        records = (data['records'] as List? ?? [])
            .map((e) => WorkRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        final m = data['month'] as String?;
        if (m != null && RegExp(r'^\d{4}-\d{2}$').hasMatch(m)) month = m;
        restDays = (data['restDays'] as List? ?? []).map((e) => e.toString()).toSet();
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

  /// 读取/写入城市
  static Future<String> loadCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_cityKey) ?? '东莞大宁';
  }

  static Future<void> saveCity(String city) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cityKey, city);
  }
}
