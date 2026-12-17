/// EndShift v3.3 · Local Storage & Unified Schema v2.3 (Backward compatible with v2.0 / v2.1 / v2.2)
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'pay.dart';
import 'weather.dart';
import 'expense.dart';
import 'task.dart';
import 'webdav.dart';
import 'finance.dart';

class AppState {
  PaySettings settings;
  List<WorkRecord> records;
  String month; // YYYY-MM
  Set<String> restDays; // 休息日集合
  List<ExpenseRecord> expenses; // v2.2 开支账单
  List<TaskItem> tasks; // v2.3 每日待办与短信任务日志
  Set<String> dismissedSmsKeys; // v2.4 左滑删除/忽略的短信指纹黑名单
  List<FinanceAccount> accounts; // v4.0 资产与负债账户（银行卡/电子钱包/投资/信用卡）
  double monthlyBudget; // v4.0 月度开支限额
  Map<String, double> manualInvestments; // v4.2 按月手动设置的投资金额（YYYY-MM -> 金额）
  String updatedAt; // ISO8601 时间戳（用于多端 WebDAV 智能合并）

  AppState({
    required this.settings,
    required this.records,
    required this.month,
    required this.restDays,
    List<ExpenseRecord>? expenses,
    List<TaskItem>? tasks,
    Set<String>? dismissedSmsKeys,
    List<FinanceAccount>? accounts,
    this.monthlyBudget = 3000.0,
    Map<String, double>? manualInvestments,
    this.updatedAt = '',
  })  : expenses = expenses ?? [],
        tasks = tasks ?? [],
        dismissedSmsKeys = dismissedSmsKeys ?? {},
        accounts = accounts ?? [],
        manualInvestments = manualInvestments ?? {};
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
      tasks: [],
    );
  }

  /// 序列化为可导出的统一 Schema v2.3 JSON（向后兼容 v3.1/v3.2）
  static String encodeBackupJson(AppState state) {
    final nowIso = DateTime.now().toIso8601String();
    final data = {
      'schemaVersion': '2.3',
      'version': '2.3',
      'exportedAt': nowIso,
      'updatedAt': state.updatedAt.isNotEmpty ? state.updatedAt : nowIso,
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
      'expenses': state.expenses.map((e) => e.toJson()).toList(),
      'tasks': state.tasks.map((t) => t.toJson()).toList(),
      'dismissedSmsKeys': state.dismissedSmsKeys.toList(),
      'accounts': state.accounts.map((a) => a.toJson()).toList(),
      'monthlyBudget': state.monthlyBudget,
      'manualInvestments': state.manualInvestments,
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// 清理常见粘贴杂质（UTF-8 BOM、Markdown 代码块围栏、首尾空白）
  static String _sanitizeRawJson(String raw) {
    var s = raw.replaceAll('\uFEFF', '').trim();
    if (s.startsWith('```')) {
      final firstNl = s.indexOf('\n');
      if (firstNl > 0) s = s.substring(firstNl + 1);
      if (s.endsWith('```')) s = s.substring(0, s.length - 3);
      s = s.trim();
    }
    return s;
  }

  /// 从 JSON 字符串解析备份（完全兼容 v2.0 / v2.1 / v2.2 / v2.3，拒绝空对象或非备份内容）
  static AppState? parseBackupJson(String raw) {
    try {
      final cleaned = _sanitizeRawJson(raw);
      if (cleaned.isEmpty) return null;
      dynamic decoded = jsonDecode(cleaned);
      if (decoded is! Map) return null;
      var data = Map<String, dynamic>.from(decoded);

      // 兼容被外层 data / state / backup 包裹的格式
      for (final wrapper in const ['data', 'state', 'backup']) {
        if (data[wrapper] is Map &&
            !data.containsKey('records') &&
            !data.containsKey('settings')) {
          data = Map<String, dynamic>.from(data[wrapper] as Map);
          break;
        }
      }

      // 必须包含至少一个合法的 EndShift / HourCat 核心字段，防止误将空 {} 或 HTML/任意 JSON 判为成功
      final hasKnownKey = data.containsKey('records') ||
          data.containsKey('settings') ||
          data.containsKey('restDays') ||
          data.containsKey('expenses') ||
          data.containsKey('tasks') ||
          data.containsKey('accounts');
      if (!hasKnownKey) return null;

      final settingsMap = data['settings'] is Map
          ? Map<String, dynamic>.from(data['settings'] as Map)
          : null;
      final settings = PaySettings.fromJson(settingsMap);

      final rawRecords = data['records'];
      final records = <WorkRecord>[];
      if (rawRecords is List) {
        for (final item in rawRecords) {
          if (item is Map) {
            final rec = WorkRecord.fromJson(Map<String, dynamic>.from(item));
            if (rec.date.isNotEmpty) records.add(rec);
          }
        }
      }

      var month = Pay.monthKey(DateTime.now());
      final m = data['month']?.toString();
      if (m != null && RegExp(r'^\d{4}-\d{2}$').hasMatch(m)) month = m;

      final restDays = (data['restDays'] is List ? data['restDays'] as List : const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();

      final expenses = <ExpenseRecord>[];
      if (data['expenses'] is List) {
        for (final item in data['expenses'] as List) {
          if (item is Map) {
            expenses.add(ExpenseRecord.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      final tasks = <TaskItem>[];
      if (data['tasks'] is List) {
        for (final item in data['tasks'] as List) {
          if (item is Map) {
            final task = TaskItem.fromJson(Map<String, dynamic>.from(item));
            if (task.title.isNotEmpty) tasks.add(task);
          }
        }
      }

      final dismissedSmsKeys = (data['dismissedSmsKeys'] is List ? data['dismissedSmsKeys'] as List : const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toSet();

      final accounts = <FinanceAccount>[];
      if (data['accounts'] is List) {
        for (final item in data['accounts'] as List) {
          if (item is Map) {
            final acc = FinanceAccount.fromJson(Map<String, dynamic>.from(item));
            if (acc.name.isNotEmpty) accounts.add(acc);
          }
        }
      }
      final monthlyBudget = (data['monthlyBudget'] as num?)?.toDouble() ?? 3000.0;
      final manualInvestments = <String, double>{};
      if (data['manualInvestments'] is Map) {
        (data['manualInvestments'] as Map).forEach((k, v) {
          final key = k.toString();
          final val = (v as num?)?.toDouble();
          if (RegExp(r'^\d{4}-\d{2}$').hasMatch(key) && val != null && val >= 0) {
            manualInvestments[key] = val;
          }
        });
      }

      final updatedAt = data['updatedAt']?.toString() ??
          data['exportedAt']?.toString() ??
          '';

      return AppState(
        settings: settings,
        records: records,
        month: month,
        restDays: restDays,
        expenses: expenses,
        tasks: tasks,
        dismissedSmsKeys: dismissedSmsKeys,
        accounts: accounts,
        monthlyBudget: monthlyBudget > 0 ? monthlyBudget : 3000.0,
        manualInvestments: manualInvestments,
        updatedAt: updatedAt,
      );
    } catch (_) {
      return null;
    }
  }

  /// 多端 WebDAV 智能合并（保护工时、休息日、开支与待办不互相覆盖丢失）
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

    // 4. 合并待办任务与已忽略短信黑名单
    final mergedDismissed = <String>{...remote.dismissedSmsKeys, ...local.dismissedSmsKeys};
    final taskMap = <String, TaskItem>{};
    for (final t in remote.tasks) {
      final k = t.sourceHash.isNotEmpty ? 'h_${t.sourceHash}' : t.id;
      taskMap[k] = t;
    }
    for (final t in local.tasks) {
      final k = t.sourceHash.isNotEmpty ? 'h_${t.sourceHash}' : t.id;
      final ex = taskMap[k];
      if (ex == null) {
        taskMap[k] = t;
      } else if (t.done && !ex.done) {
        taskMap[k] = t;
      } else if (t.createdAt.compareTo(ex.createdAt) >= 0) {
        taskMap[k] = t;
      }
    }
    final mergedTasks = taskMap.values
        .where((t) => t.sourceHash.isEmpty || !mergedDismissed.contains(t.sourceHash))
        .toList()
      ..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        final dc = b.date.compareTo(a.date);
        return dc != 0 ? dc : a.time.compareTo(b.time);
      });

    // 5. 合并账户（按 id 去重，保留 updatedAt 较新者）
    final accMap = <String, FinanceAccount>{};
    for (final a in remote.accounts) {
      accMap[a.id] = a;
    }
    for (final a in local.accounts) {
      final ex = accMap[a.id];
      if (ex == null || a.updatedAt.compareTo(ex.updatedAt) >= 0) {
        accMap[a.id] = a;
      }
    }

    // 6. 设置以整体 updatedAt 较新的一方为准
    final useRemoteSettings = remote.updatedAt.isNotEmpty &&
        remote.updatedAt.compareTo(local.updatedAt) > 0;

    return AppState(
      settings: useRemoteSettings ? remote.settings : local.settings,
      records: mergedRecords,
      month: local.month.isNotEmpty ? local.month : remote.month,
      restDays: mergedRest,
      expenses: mergedExpenses,
      tasks: mergedTasks,
      dismissedSmsKeys: mergedDismissed,
      accounts: accMap.values.toList(),
      monthlyBudget: useRemoteSettings ? remote.monthlyBudget : local.monthlyBudget,
      manualInvestments: <String, double>{
        ...remote.manualInvestments,
        ...local.manualInvestments,
      },
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  /// 保存状态
  static Future<void> save(AppState state) async {
    final prefs = await SharedPreferences.getInstance();
    state.updatedAt = DateTime.now().toIso8601String();
    final data = {
      'schemaVersion': '2.3',
      'version': '2.3',
      'updatedAt': state.updatedAt,
      'settings': state.settings.toJson(),
      'records': state.records.map((r) => r.toJson()).toList(),
      'month': state.month,
      'restDays': state.restDays.toList(),
      'expenses': state.expenses.map((e) => e.toJson()).toList(),
      'tasks': state.tasks.map((t) => t.toJson()).toList(),
      'dismissedSmsKeys': state.dismissedSmsKeys.toList(),
      'accounts': state.accounts.map((a) => a.toJson()).toList(),
      'monthlyBudget': state.monthlyBudget,
      'manualInvestments': state.manualInvestments,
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

  /// 读取/写入外观主题模式（standard / nightshift / redline）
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

  /// 读取/写入首页佩丽卡立绘开关（endfield / minimal）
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
