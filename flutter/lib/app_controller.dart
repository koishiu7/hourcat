/// EndShift v3.2 · Application State Controller (ChangeNotifier)
library;

import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'logic/pay.dart';
import 'logic/store.dart';
import 'logic/calendar.dart';
import 'logic/weather.dart';
import 'logic/quotes.dart';
import 'logic/expense.dart';
import 'logic/webdav.dart';

class AppController extends ChangeNotifier {
  AppState _state = AppState(
    settings: const PaySettings(),
    records: [],
    month: '',
    restDays: {},
    expenses: [],
  );

  bool _loaded = false;
  CityInfo cityInfo = cities.first;
  Weather? weather;
  bool weatherLoading = false;
  String? weatherError;
  Quote topQuote = quotes.first;
  Quote footQuote = quotes.length > 1 ? quotes[1] : quotes.first;

  int tabIndex = 0;
  String themeVariant = 'standard'; // standard / nightshift / redline
  String mascotMode = 'endfield'; // endfield / minimal
  String langMode = 'en'; // en (default) / zh / zh_TW
  String regionPreset = 'dongguan'; // dongguan / general / custom

  WebDavConfig webDavConfig = const WebDavConfig();
  bool webDavSyncing = false;
  String? webDavLastStatus;

  AppState get state => _state;
  bool get loaded => _loaded;
  PaySettings get settings => _state.settings;
  List<WorkRecord> get records => _state.records;
  List<ExpenseRecord> get expenses => _state.expenses;
  String get city => cityInfo.name;
  bool get showHeroArt => mascotMode != 'minimal';

  ThemeMode get themeMode {
    if (themeVariant == 'nightshift' || themeVariant == 'redline') {
      return ThemeMode.dark;
    }
    return ThemeMode.light;
  }

  Future<void> init() async {
    _state = await Store.load();
    cityInfo = await Store.loadCityInfo();
    weather = await Store.loadCachedWeather(cityInfo.name);
    themeVariant = _normalizeThemeVariant(await Store.loadThemeMode());
    mascotMode = await Store.loadMascotMode();
    langMode = _normalizeLangMode(await Store.loadLangMode());
    webDavConfig = await Store.loadWebDavConfig();
    regionPreset = _inferRegionPreset(_state.settings.deduction.baseMode);

    final r1 = randomQuote();
    topQuote = r1;
    footQuote = randomQuoteExcluding(r1);
    _loaded = true;
    notifyListeners();

    _autoStartCheck();
    refreshWeather();

    // Silent background pull-merge on launch if WebDAV auto-sync is configured
    if (webDavConfig.enabled && webDavConfig.autoSync && webDavConfig.isConfigured) {
      syncWebDavPullMerge(silent: true);
    }
  }

  static String _normalizeThemeVariant(String raw) {
    switch (raw) {
      case 'nightshift':
      case 'dark':
        return 'nightshift';
      case 'redline':
        return 'redline';
      default:
        return 'standard';
    }
  }

  static String _normalizeLangMode(String raw) {
    if (raw == 'zh' || raw == 'zh_CN') return 'zh';
    if (raw == 'zh_TW' || raw == 'tw') return 'zh_TW';
    return 'en';
  }

  static String _inferRegionPreset(ContributionBaseMode mode) {
    switch (mode) {
      case ContributionBaseMode.dongguanMin:
        return 'dongguan';
      case ContributionBaseMode.actualSalary:
        return 'general';
      case ContributionBaseMode.custom:
        return 'custom';
    }
  }

  void cycleQuote() {
    footQuote = randomQuoteExcluding(footQuote);
    notifyListeners();
  }

  /// 当前是否处于正在进行的加班时段
  bool isOvertimeActiveNow([DateTime? now]) {
    final t = now ?? DateTime.now();
    final today = Pay.dateKey(t);
    if (isRestDay(today)) return false;
    final rec = recordForDate(today);
    if (rec == null || rec.outTime != null) return false;
    final hm = '${Pay.pad2(t.hour)}:${Pay.pad2(t.minute)}';
    final calc = Pay.calcRecord(
      WorkRecord(
        id: rec.id,
        date: rec.date,
        inTime: rec.inTime,
        outTime: hm,
        breakMin: rec.breakMin,
        otStartMin: rec.otStartMin,
        dayType: rec.dayType,
        auto: rec.auto,
      ),
      _state.settings,
      dayTypeResolver: CalendarData.typeOf,
    );
    return calc.otMinutes > 0;
  }

  void setRegionPreset(String preset) {
    regionPreset = preset;
    final d = _state.settings.deduction;
    ContributionBaseMode nextMode = d.baseMode;
    if (preset == 'dongguan') {
      nextMode = ContributionBaseMode.dongguanMin;
    } else if (preset == 'general') {
      nextMode = ContributionBaseMode.actualSalary;
    } else if (preset == 'custom') {
      nextMode = ContributionBaseMode.custom;
    }
    _state.settings = _state.settings.copyWith(
      deduction: d.copyWith(baseMode: nextMode),
    );
    save();
    notifyListeners();
  }

  void setTab(int i) {
    tabIndex = i;
    notifyListeners();
  }

  Future<void> setThemeVariant(String variant) async {
    themeVariant = _normalizeThemeVariant(variant);
    notifyListeners();
    await Store.saveThemeMode(themeVariant);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == ThemeMode.dark) {
      await setThemeVariant('nightshift');
    } else {
      await setThemeVariant('standard');
    }
  }

  Future<void> setShowHeroArt(bool show) async {
    mascotMode = show ? 'endfield' : 'minimal';
    notifyListeners();
    await Store.saveMascotMode(mascotMode);
  }

  Future<void> setMascotMode(String mode) async {
    await setShowHeroArt(mode != 'minimal');
  }

  Future<void> setLangMode(String mode) async {
    langMode = _normalizeLangMode(mode);
    notifyListeners();
    await Store.saveLangMode(langMode);
  }

  Locale get appLocale {
    if (langMode == 'zh') return const Locale('zh', 'CN');
    if (langMode == 'zh_TW') return const Locale('zh', 'TW');
    return const Locale('en', 'US');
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

  void jumpToCurrentMonth() {
    setMonth(Pay.monthKey(DateTime.now()));
  }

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

  WorkRecord? recordForDate(String date) {
    for (final r in _state.records) {
      if (r.date == date) return r;
    }
    return null;
  }

  WorkRecord? todayRecord() => recordForDate(Pay.dateKey(DateTime.now()));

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

  // ---- Expense Ledger & Smart Deduplication ----

  List<ExpenseRecord> expensesForMonth(String month) =>
      _state.expenses.where((e) => e.date.startsWith(month)).toList();

  double monthExpenseTotal(String month) => expensesForMonth(month)
      .fold<double>(0.0, (sum, e) => sum + e.amount);

  ReconcileResult importExpensesCsv(String csvText, {String? fallbackSource}) {
    final rows = ExpenseEngine.parseCsv(csvText, fallbackSource: fallbackSource);
    final res = ExpenseEngine.reconcile(_state.expenses, rows);
    _state.expenses = res.records;
    save();
    notifyListeners();
    return res;
  }

  ReconcileResult runSampleExpenseDedup() {
    final now = DateTime.now();
    final targetDate = _state.month == Pay.monthKey(now)
        ? Pay.dateKey(now)
        : '${_state.month}-15';
    final sample = ExpenseEngine.sampleReconcileBatch(targetDate);
    final res = ExpenseEngine.reconcile(_state.expenses, sample);
    _state.expenses = res.records;
    save();
    notifyListeners();
    return res;
  }

  void addManualExpense({
    required String title,
    required double amount,
    String source = 'Manual',
    String? date,
  }) {
    final now = DateTime.now();
    final d = date ?? Pay.dateKey(now);
    final t = '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}';
    final row = RawBillRow(
      id: 'man_${now.microsecondsSinceEpoch}',
      orderId: 'MAN_${now.millisecondsSinceEpoch}',
      date: d,
      time: t,
      source: source,
      title: title.trim(),
      amount: amount.abs(),
    );
    final res = ExpenseEngine.reconcile(_state.expenses, [row]);
    _state.expenses = res.records;
    save();
    notifyListeners();
  }

  void deleteExpense(String id) {
    _state.expenses.removeWhere((e) => e.id == id);
    save();
    notifyListeners();
  }

  void clearExpenses() {
    _state.expenses.clear();
    save();
    notifyListeners();
  }

  // ---- Settings & Backup ----

  void updateSettings(PaySettings s) {
    _state.settings = s;
    save();
    notifyListeners();
  }

  void updateDeduction(DeductionSettings d) {
    _state.settings = _state.settings.copyWith(deduction: d);
    regionPreset = _inferRegionPreset(d.baseMode);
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

  String exportBackup() => Store.encodeBackupJson(_state);

  Future<bool> importBackup(String rawJson) async {
    final parsed = Store.parseBackupJson(rawJson);
    if (parsed == null) return false;
    _state = parsed;
    regionPreset = _inferRegionPreset(_state.settings.deduction.baseMode);
    await save();
    notifyListeners();
    return true;
  }

  // ---- WebDAV Silent Cloud Sync ----

  Future<void> updateWebDavConfig(WebDavConfig cfg) async {
    webDavConfig = cfg;
    await Store.saveWebDavConfig(cfg);
    notifyListeners();
  }

  Future<WebDavResult> testWebDavConnection() async {
    webDavSyncing = true;
    notifyListeners();
    final res = await WebDavClient.testConnection(webDavConfig);
    webDavSyncing = false;
    webDavLastStatus = res.message;
    notifyListeners();
    return res;
  }

  Future<WebDavResult> syncWebDavPush({bool silent = false}) async {
    if (!webDavConfig.isConfigured) {
      return const WebDavResult(false, 'WebDAV not configured');
    }
    if (!silent) {
      webDavSyncing = true;
      notifyListeners();
    }
    final payload = Store.encodeBackupJson(_state);
    final res = await WebDavClient.uploadBackup(webDavConfig, payload);
    if (res.ok) {
      webDavConfig = webDavConfig.copyWith(
        lastSyncAt: DateTime.now().toIso8601String(),
      );
      await Store.saveWebDavConfig(webDavConfig);
    }
    webDavSyncing = false;
    webDavLastStatus = res.message;
    notifyListeners();
    return res;
  }

  Future<WebDavResult> syncWebDavPullMerge({bool silent = false}) async {
    if (!webDavConfig.isConfigured) {
      return const WebDavResult(false, 'WebDAV not configured');
    }
    if (!silent) {
      webDavSyncing = true;
      notifyListeners();
    }
    final res = await WebDavClient.downloadBackup(webDavConfig);
    if (res.ok && res.body != null) {
      final remote = Store.parseBackupJson(res.body!);
      if (remote != null) {
        _state = Store.smartMerge(_state, remote);
        regionPreset = _inferRegionPreset(_state.settings.deduction.baseMode);
        await Store.save(_state);
        webDavConfig = webDavConfig.copyWith(
          lastSyncAt: DateTime.now().toIso8601String(),
        );
        await Store.saveWebDavConfig(webDavConfig);
        // Push merged state back silently so remote stays up to date
        if (webDavConfig.enabled) {
          WebDavClient.uploadBackup(webDavConfig, Store.encodeBackupJson(_state));
        }
      }
    }
    webDavSyncing = false;
    webDavLastStatus = res.message;
    notifyListeners();
    return res;
  }

  // ---- Weather ----

  Future<void> refreshWeather() async {
    weatherLoading = true;
    weatherError = null;
    notifyListeners();
    try {
      final fresh = await fetchWeatherByCity(cityInfo);
      weather = fresh;
      await Store.saveCachedWeather(fresh);
    } catch (_) {
      weatherError = 'Weather sync failed';
      weather ??= await Store.loadCachedWeather(cityInfo.name);
    }
    weatherLoading = false;
    notifyListeners();
  }

  Future<void> selectCity(CityInfo target) async {
    cityInfo = target;
    await Store.saveCityInfo(target);
    weather = await Store.loadCachedWeather(target.name);
    notifyListeners();
    await refreshWeather();
  }

  Future<void> switchCity() async {
    final idx = cities.indexWhere((c) => c.name == cityInfo.name);
    final next = cities[(idx + 1) % cities.length];
    await selectCity(next);
  }

  /// 保存本地状态；若开启 WebDAV 静默自动同步，则在后台静默推送（不弹打扰提示）
  Future<void> save() async {
    await Store.save(_state);
    if (webDavConfig.enabled && webDavConfig.autoSync && webDavConfig.isConfigured) {
      // Fire-and-forget silent cloud push
      syncWebDavPush(silent: true);
    }
  }
}
