/// 工时娘 · 应用状态管理（ChangeNotifier）
library;

import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'logic/pay.dart';
import 'logic/store.dart';
import 'logic/calendar.dart';
import 'logic/weather.dart';
import 'logic/quotes.dart';

class AppController extends ChangeNotifier {
  AppState _state = AppState(
    settings: const PaySettings(),
    records: [],
    month: '',
    restDays: {},
  );

  bool _loaded = false;
  CityInfo cityInfo = cities.first;
  Weather? weather;
  bool weatherLoading = false;
  String? weatherError;
  Quote topQuote = const Quote('', '');
  Quote footQuote = const Quote('', '');

  int tabIndex = 0;
  ThemeMode themeMode = ThemeMode.system;
  String mascotMode = 'endfield'; // endfield / classic / minimal
  String langMode = 'system'; // system / zh / en

  AppState get state => _state;
  bool get loaded => _loaded;
  PaySettings get settings => _state.settings;
  List<WorkRecord> get records => _state.records;
  String get city => cityInfo.name;

  Future<void> init() async {
    _state = await Store.load();
    cityInfo = await Store.loadCityInfo();
    weather = await Store.loadCachedWeather(cityInfo.name);
    themeMode = _parseThemeMode(await Store.loadThemeMode());
    mascotMode = await Store.loadMascotMode();
    langMode = await Store.loadLangMode();
    final r1 = randomQuote();
    topQuote = r1;
    footQuote = randomQuoteExcluding(r1);
    _loaded = true;
    notifyListeners();
    _autoStartCheck();
    refreshWeather();
  }

  void setTab(int i) {
    tabIndex = i;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await Store.saveThemeMode(_themeModeToString(mode));
  }

  Future<void> setMascotMode(String mode) async {
    mascotMode = mode;
    notifyListeners();
    await Store.saveMascotMode(mode);
  }

  Future<void> setLangMode(String mode) async {
    langMode = mode;
    notifyListeners();
    await Store.saveLangMode(mode);
  }

  Locale? get appLocale {
    if (langMode == 'zh') return const Locale('zh', 'CN');
    if (langMode == 'en') return const Locale('en', 'US');
    return null;
  }

  /// 将各种日期输入规范化为 YYYY-MM-DD（非法返回 null）
  static String? normalizeDateKey(String raw) {
    final s = raw.trim().replaceAll('/', '-').replaceAll('.', '-');
    final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(s);
    if (m == null) return null;
    final y = int.parse(m.group(1)!);
    final mo = int.parse(m.group(2)!);
    final d = int.parse(m.group(3)!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, mo, d);
    if (dt.year != y || dt.month != mo || dt.day != d) return null;
    return '${dt.year}-${Pay.pad2(dt.month)}-${Pay.pad2(dt.day)}';
  }

  static ThemeMode _parseThemeMode(String raw) {
    if (raw == 'light') return ThemeMode.light;
    if (raw == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  static String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  /// 切换月份（支持 delta = -1 / +1）
  void shiftMonth(int delta) {
    final p = _state.month.split('-');
    var year = int.parse(p[0]);
    var mon = int.parse(p[1]) + delta;
    if (mon < 1) {
      mon = 12;
      year--;
    } else if (mon > 12) {
      mon = 1;
      year++;
    }
    setMonth('$year-${Pay.pad2(mon)}');
  }

  /// 回到当前月
  void jumpToCurrentMonth() {
    setMonth(Pay.monthKey(DateTime.now()));
  }

  /// 今天是否休息
  bool isRestDay(String date) => _state.restDays.contains(date);

  void toggleRestDay(String date) {
    if (_state.restDays.contains(date)) {
      _state.restDays.remove(date);
      if (date == Pay.dateKey(DateTime.now())) {
        _autoStartCheck();
      }
    } else {
      _state.restDays.add(date);
      _state.records.removeWhere(
          (r) => r.date == date && r.auto && r.outTime == null);
    }
    save();
    notifyListeners();
  }

  /// 获取某天的记录
  WorkRecord? recordForDate(String date) {
    for (final r in _state.records) {
      if (r.date == date) return r;
    }
    return null;
  }

  /// 今天的记录
  WorkRecord? todayRecord() => recordForDate(Pay.dateKey(DateTime.now()));

  /// 自动上班：到点且当天无记录则自动记上班中
  void _autoStartCheck() {
    final today = Pay.dateKey(DateTime.now());
    if (isRestDay(today)) return;
    if (todayRecord() != null) return;
    final dayType = CalendarData.typeOf(today);
    if (dayType == DayType.weekend || dayType == DayType.holiday) return;

    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final shiftIn = Pay.toMinutes(_state.settings.shiftAMIn) ?? 0;
    if (nowMin < shiftIn) return;

    _state.records.add(WorkRecord(
      id: '${now.millisecondsSinceEpoch}',
      date: today,
      inTime: _state.settings.shiftAMIn,
      outTime: null,
      breakMin: Pay.shiftBreakMinutes(_state.settings),
      otStartMin: _state.settings.otStartMin,
      dayType: DayType.workday,
      auto: true,
    ));
    save();
    notifyListeners();
  }

  /// 手动开始上班（支持周末/节假日加班或提前到岗）
  Future<void> punchInNow() async {
    final today = Pay.dateKey(DateTime.now());
    if (todayRecord() != null) return;
    if (_state.restDays.contains(today)) {
      _state.restDays.remove(today);
    }
    final now = DateTime.now();
    final hm = '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}';
    final dayType = CalendarData.typeOf(today);
    _state.records.add(WorkRecord(
      id: '${now.millisecondsSinceEpoch}',
      date: today,
      inTime: hm,
      outTime: null,
      breakMin: Pay.shiftBreakMinutes(_state.settings),
      otStartMin: _state.settings.otStartMin,
      dayType: dayType,
      auto: false,
    ));
    await save();
    try {
      await Vibration.vibrate(duration: 18);
    } catch (_) {}
    notifyListeners();
  }

  /// 打卡（下班）
  Future<void> punchOut() async {
    WorkRecord? rec = todayRecord();
    if (rec == null) {
      _autoStartCheck();
      rec = todayRecord();
      if (rec == null) return;
    }
    if (rec.outTime != null) return;

    final now = DateTime.now();
    final hm = '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}';
    rec = WorkRecord(
      id: rec.id,
      date: rec.date,
      inTime: rec.inTime,
      outTime: hm,
      breakMin: rec.breakMin,
      otStartMin: rec.otStartMin,
      dayType: rec.dayType,
      note: rec.note,
      auto: rec.auto,
    );
    _replaceRecord(rec);
    await save();
    try {
      await Vibration.vibrate(duration: 20);
    } catch (_) {}
    notifyListeners();
  }

  void _replaceRecord(WorkRecord rec) {
    _state.records.removeWhere((r) => r.id == rec.id);
    _state.records.add(rec);
  }

  /// 新增或更新记录（自动规范化日期、覆盖同日旧记录、清除同日休息标记并同步月份）
  void upsertRecord(WorkRecord rec, {bool replaceSameDate = true}) {
    final normDate = normalizeDateKey(rec.date) ?? rec.date.trim();
    final cleanRec = WorkRecord(
      id: rec.id,
      date: normDate,
      inTime: rec.inTime,
      outTime: rec.outTime,
      breakMin: rec.breakMin,
      otStartMin: rec.otStartMin,
      dayType: rec.dayType,
      note: rec.note,
      auto: rec.auto,
    );
    _state.records.removeWhere(
      (r) => r.id == cleanRec.id || (replaceSameDate && r.date == cleanRec.date),
    );
    _state.records.add(cleanRec);
    _state.restDays.remove(cleanRec.date);
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(cleanRec.date)) {
      _state.month = cleanRec.date.substring(0, 7);
    }
    save();
    notifyListeners();
  }

  void deleteRecord(String id) {
    _state.records.removeWhere((r) => r.id == id);
    save();
    notifyListeners();
  }

  void updateSettings(PaySettings s) {
    _state.settings = s;
    save();
    notifyListeners();
  }

  void updateDeduction(DeductionSettings d) {
    _state.settings = _state.settings.copyWith(deduction: d);
    save();
    notifyListeners();
  }

  void clearRecords() {
    _state.records.clear();
    _state.restDays.clear();
    save();
    notifyListeners();
  }

  void setMonth(String month) {
    _state.month = month;
    save();
    notifyListeners();
  }

  /// 导出 JSON 备份文本
  String exportBackup() => Store.encodeBackupJson(_state);

  /// 导入 JSON 备份文本，返回是否成功
  Future<bool> importBackup(String rawJson) async {
    final parsed = Store.parseBackupJson(rawJson);
    if (parsed == null) return false;
    _state = parsed;
    await save();
    notifyListeners();
    return true;
  }

  /// 刷新当前城市天气（失败时保留缓存数据并提示）
  Future<void> refreshWeather() async {
    weatherLoading = true;
    weatherError = null;
    notifyListeners();
    try {
      final fresh = await fetchWeatherByCity(cityInfo);
      weather = fresh;
      await Store.saveCachedWeather(fresh);
    } catch (_) {
      weatherError = '天气拉取失败，请检查网络后重试';
      weather ??= await Store.loadCachedWeather(cityInfo.name);
    }
    weatherLoading = false;
    notifyListeners();
  }

  /// 切换到指定城市（支持预设城市或搜索结果）
  Future<void> selectCity(CityInfo target) async {
    cityInfo = target;
    await Store.saveCityInfo(target);
    weather = await Store.loadCachedWeather(target.name);
    notifyListeners();
    await refreshWeather();
  }

  /// 兼容旧调用：顺序切换下一预设城市
  Future<void> switchCity() async {
    final idx = cities.indexWhere((c) => c.name == cityInfo.name);
    final next = cities[(idx + 1) % cities.length];
    await selectCity(next);
  }

  Future<void> save() => Store.save(_state);
}
