/// EndShift v3.3 · Application State Controller (ChangeNotifier)
library;

import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'logic/pay.dart';
import 'logic/store.dart';
import 'logic/calendar.dart';
import 'logic/weather.dart';
import 'logic/quotes.dart';
import 'logic/expense.dart';
import 'logic/task.dart';
import 'logic/webdav.dart';
import 'logic/finance.dart';

class ImportBackupResult {
  final bool ok;
  final int recordsCount;
  final int expensesCount;
  final int tasksCount;
  final String? jumpedMonth;
  final String error;

  const ImportBackupResult({
    required this.ok,
    this.recordsCount = 0,
    this.expensesCount = 0,
    this.tasksCount = 0,
    this.jumpedMonth,
    this.error = '',
  });
}

class AppController extends ChangeNotifier {
  bool _disposed = false;
  AppState _state = AppState(
    settings: const PaySettings(),
    records: [],
    month: '',
    restDays: {},
    expenses: [],
    tasks: [],
  );

  bool _loaded = false;
  CityInfo cityInfo = cities.first;
  Weather? weather;
  bool weatherLoading = false;
  String? weatherError;
  Quote topQuote = quotes.first;
  Quote footQuote = dailyQuote();

  int tabIndex = 0; // 0 = Clock, 1 = Work, 2 = Finance, 3 = Settings
  int workModule = 0; // 0 = Index, 1 = Shifts, 2 = Calendar, 3 = Tasks, 4 = Payroll
  int financeModule = 0; // 0 = Index, 1 = Budget & Balance, 2 = Balance Sheet, 3 = Insights, 4 = Ledger
  int recordsSubTab = 0; // legacy alias
  int statsSubTab = 0; // legacy alias
  int _dataRevision = 0;

  /// Increments on every data/settings change, but NOT on pure tab/module
  /// navigation, so `RootPage` can skip rebuilding untouched tab pages during
  /// 120Hz swipe transitions.
  int get dataRevision => _dataRevision;
  ExpenseCategory? pendingExpenseCategory;
  String? pendingExpenseJql;
  String themeVariant = 'standard'; // standard / nightshift / redline
  String mascotMode = 'endfield'; // endfield / minimal
  String langMode = 'en'; // en (default) / zh / zh_TW
  String regionPreset = 'dongguan'; // active RegionProfile id (dongguan / shenzhen / xiamen / quanzhou / changsha / changde / ...)

  WebDavConfig webDavConfig = const WebDavConfig();
  bool webDavSyncing = false;
  String? webDavLastStatus;

  AppState get state => _state;
  bool get loaded => _loaded;
  PaySettings get settings => _state.settings;
  List<WorkRecord> get records => _state.records;
  List<ExpenseRecord> get expenses => _state.expenses.where((e) => !e.isExcludedSavings).toList();
  List<TaskItem> get tasks => _state.tasks;
  List<FinanceAccount> get accounts => _state.accounts;
  double get monthlyBudget => _state.monthlyBudget;

  double? manualInvestmentFor(String month) => _state.manualInvestments[month];

  void setMonthlyInvestment(String month, double? amount) {
    if (amount == null || amount < 0) {
      _state.manualInvestments.remove(month);
    } else {
      _state.manualInvestments[month] = amount;
    }
    save();
    notifyListeners();
  }

  FinanceBalanceSummary get financeSummary => FinanceBalanceSummary.compute(
        month: _state.month,
        records: _state.records,
        settings: _state.settings,
        expenses: _state.expenses,
        accounts: _state.accounts,
        monthlyBudget: _state.monthlyBudget,
        manualInvestment: _state.manualInvestments[_state.month],
        dayTypeResolver: CalendarData.typeOf,
      );
  String get city => cityInfo.name;
  RegionProfile get activeRegion => regionProfileById(_state.settings.deduction.regionId);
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
    regionPreset = _state.settings.deduction.regionId;

    final r1 = randomQuote();
    topQuote = r1;
    footQuote = dailyQuote();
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

  /// 切换地区标准：同步更新社保/公积金上下限、默认加班基数，并自动联动天气城市、经纬度与首页地区显示
  Future<void> setRegionPreset(String preset, {bool syncCity = true}) async {
    final profile = regionProfileById(preset);
    regionPreset = profile.id;
    final d = _state.settings.deduction;
    final nextMode = profile.id == 'global'
        ? ContributionBaseMode.actualSalary
        : (d.baseMode == ContributionBaseMode.custom
            ? ContributionBaseMode.dongguanMin
            : d.baseMode);
    _state.settings = _state.settings.copyWith(
      otBase: profile.id == 'global' ? _state.settings.otBase : profile.minWage,
      deduction: d.copyWith(
        regionId: profile.id,
        baseMode: nextMode,
        medicalPlan: profile.defaultCombinedMedical
            ? DongguanMedicalPlan.combinedAccount
            : DongguanMedicalPlan.singlePool,
        customPensionBase: profile.pensionMinBase,
        customMedicalBase: profile.medicalMinBase,
        customUnemploymentBase: profile.unemploymentMinBase,
        customHousingFundBase: profile.housingFundMinBase,
      ),
    );
    save();
    notifyListeners();
    if (syncCity && profile.id != 'global') {
      await selectCity(cityCoords(profile.defaultCity));
    }
  }

  void setTab(int i) {
    if (tabIndex == i) return;
    tabIndex = i;
    _notifyNavOnly();
  }

  void setWorkModule(int module) {
    final next = module.clamp(0, 4);
    if (workModule == next) return;
    workModule = next;
    _notifyNavOnly();
  }

  void openWorkModule(int module) {
    final next = module.clamp(0, 4);
    if (workModule == next && tabIndex == 1) return;
    workModule = next;
    tabIndex = 1;
    _notifyNavOnly();
  }

  void setFinanceModule(int module) {
    final next = module.clamp(0, 4);
    if (financeModule == next) return;
    financeModule = next;
    _notifyNavOnly();
  }

  void openFinanceModule(int module) {
    final next = module.clamp(0, 4);
    if (financeModule == next && tabIndex == 2) return;
    financeModule = next;
    tabIndex = 2;
    _notifyNavOnly();
  }

  void setRecordsSubTab(int subTab) {
    recordsSubTab = subTab;
    if (subTab == 0) workModule = 1;
    if (subTab == 1) workModule = 3;
    if (subTab == 2) financeModule = 4;
    _notifyNavOnly();
  }

  void setStatsSubTab(int index) {
    statsSubTab = index.clamp(0, 1);
    if (index == 0) {
      workModule = 4;
      tabIndex = 1;
    } else {
      financeModule = 3;
      tabIndex = 2;
    }
    _notifyNavOnly();
  }

  /// 直接切入「财务 → 账单报表」模块
  void openSpendingInsights() {
    statsSubTab = 1;
    financeModule = 3;
    tabIndex = 2;
    _notifyNavOnly();
  }

  /// 在「财务」大屏内部切到流水明细并应用筛选（不跨底栏跳转）
  void openExpensesFiltered({ExpenseCategory? category, String? jql}) {
    pendingExpenseCategory = category;
    pendingExpenseJql = jql;
    recordsSubTab = 2;
    financeModule = 4;
    tabIndex = 2;
    notifyListeners();
  }

  void clearPendingExpenseFilter() {
    pendingExpenseCategory = null;
    pendingExpenseJql = null;
  }

  void openRecordsSubTab(int subTab) {
    recordsSubTab = subTab;
    if (subTab == 2) {
      financeModule = 4;
      tabIndex = 2;
    } else {
      workModule = subTab == 1 ? 3 : 1;
      tabIndex = 1;
    }
    _notifyNavOnly();
  }

  void setMonthlyBudget(double budget) {
    if (budget <= 0) return;
    _state.monthlyBudget = budget;
    save();
    notifyListeners();
  }

  void upsertAccount(FinanceAccount account) {
    final nowIso = DateTime.now().toIso8601String();
    final item = account.copyWith(updatedAt: nowIso);
    final idx = _state.accounts.indexWhere((a) => a.id == item.id);
    if (idx >= 0) {
      _state.accounts[idx] = item;
    } else {
      _state.accounts.add(item);
    }
    save();
    notifyListeners();
  }

  void deleteAccount(String id) {
    _state.accounts.removeWhere((a) => a.id == id);
    save();
    notifyListeners();
  }

  /// 解析银行动账短信并自动更新对应银行卡余额 + 可选记入流水
  ParsedBankSms? importBankSms(String rawSms, {bool recordExpense = true}) {
    final parsed = BankSmsParser.parse(rawSms);
    if (parsed == null) return null;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();

    final idx = _state.accounts.indexWhere((a) =>
        (parsed.last4.isNotEmpty && a.last4 == parsed.last4) ||
        (parsed.last4.isEmpty && a.bankName == parsed.bankName));

    if (idx >= 0) {
      final ex = _state.accounts[idx];
      final nextBalance = parsed.balanceAfter ??
          (ex.type.isLiability
              ? (parsed.isIncome
                  ? (ex.balance - parsed.amount).clamp(0.0, double.infinity)
                  : ex.balance + parsed.amount)
              : (parsed.isIncome
                  ? ex.balance + parsed.amount
                  : (ex.balance - parsed.amount).clamp(0.0, double.infinity)));
      _state.accounts[idx] = ex.copyWith(
        balance: nextBalance,
        updatedAt: nowIso,
      );
    } else {
      final accType =
          parsed.isCreditCard ? AccountType.creditCard : AccountType.debitCard;
      final initBal = parsed.balanceAfter ??
          (accType.isLiability ? (parsed.isIncome ? 0.0 : parsed.amount) : 0.0);
      _state.accounts.add(FinanceAccount(
        id: 'acc_${now.microsecondsSinceEpoch}',
        name: parsed.last4.isNotEmpty
            ? '${parsed.bankName}(${parsed.last4})'
            : parsed.bankName,
        bankName: parsed.bankName,
        last4: parsed.last4,
        type: accType,
        balance: initBal,
        updatedAt: nowIso,
      ));
    }

    if (recordExpense && !parsed.isIncome) {
      final title =
          '${parsed.bankName}${parsed.last4.isNotEmpty ? '(${parsed.last4})' : ''} 银行动账';
      final rec = ExpenseRecord(
        id: 'sms_${now.microsecondsSinceEpoch}',
        orderId: 'sms_${now.microsecondsSinceEpoch}',
        date: Pay.dateKey(now),
        time: '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}',
        amount: parsed.amount,
        title: title,
        source: parsed.bankName,
        counterparty: parsed.bankName,
        category: ExpenseCategorizer.classify(
          title: title,
          counterparty: parsed.bankName,
          source: parsed.bankName,
          amount: parsed.amount,
        ).name,
        note: '银行短信自动识别',
        updatedAt: nowIso,
      );
      _state.expenses.insert(0, rec);
    }

    save();
    notifyListeners();
    return parsed;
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

  /// 供冷启动、App 前台恢复与首页跨点时钟调用的全生命周期自动打卡检查
  bool checkAutoClockIn([DateTime? nowOverride]) => _autoStartCheck(nowOverride);

  bool _autoStartCheck([DateTime? nowOverride]) {
    final now = nowOverride ?? DateTime.now();
    final today = Pay.dateKey(now);
    if (isRestDay(today)) return false;
    if (recordForDate(today) != null) return false;
    final dayType = CalendarData.typeOf(today);
    if (dayType == DayType.weekend || dayType == DayType.holiday) return false;

    final nowMin = now.hour * 60 + now.minute;
    final shiftIn = Pay.toMinutes(_state.settings.shiftAMIn) ?? 0;
    if (nowMin < shiftIn) return false;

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
    return true;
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

  // ---- Daily Tasks & Android SMS Task Log ----

  List<TaskItem> tasksForDate(String date) =>
      _state.tasks.where((t) => t.date == date).toList();

  List<TaskItem> todayTasks() => tasksForDate(Pay.dateKey(DateTime.now()));

  List<TaskItem> tasksForMonth(String month) =>
      _state.tasks.where((t) => t.date.startsWith(month)).toList();

  void addTask({
    required String title,
    String detail = '',
    String? date,
    String time = '',
    TaskCategory category = TaskCategory.general,
  }) {
    final now = DateTime.now();
    final d = normalizeDateKey(date ?? '') ?? Pay.dateKey(now);
    final item = TaskItem(
      id: 'task_${now.microsecondsSinceEpoch}',
      date: d,
      time: time.trim(),
      title: title.trim(),
      detail: detail.trim(),
      category: category,
      source: 'manual',
      createdAt: now.toIso8601String(),
    );
    _state.tasks = [item, ..._state.tasks];
    save();
    notifyListeners();
  }

  void toggleTaskDone(String id) {
    _state.tasks = _state.tasks
        .map((t) => t.id == id ? t.copyWith(done: !t.done) : t)
        .toList();
    save();
    notifyListeners();
  }

  /// 首页「今日待办」专用：仅返回未完成项，按最新创建/提取倒序排列
  List<TaskItem> todayPendingTasks() {
    final list = todayTasks().where((t) => !t.done).toList();
    list.sort((a, b) {
      final cCmp = b.createdAt.compareTo(a.createdAt);
      if (cCmp != 0) return cCmp;
      return b.time.compareTo(a.time);
    });
    return list;
  }

  /// 删除或左滑忽略待办；若来自短信则写入 dismissedSmsKeys 黑名单防止下次重扫
  TaskItem? deleteTask(String id) {
    final idx = _state.tasks.indexWhere((t) => t.id == id);
    if (idx < 0) return null;
    final removed = _state.tasks.removeAt(idx);
    if (removed.sourceHash.isNotEmpty) {
      _state.dismissedSmsKeys = {..._state.dismissedSmsKeys, removed.sourceHash};
    }
    save();
    notifyListeners();
    return removed;
  }

  /// 撤销删除：恢复待办并移出短信黑名单
  void restoreTask(TaskItem task) {
    if (task.sourceHash.isNotEmpty) {
      _state.dismissedSmsKeys =
          _state.dismissedSmsKeys.where((h) => h != task.sourceHash).toSet();
    }
    if (!_state.tasks.any((t) => t.id == task.id)) {
      _state.tasks = [task, ..._state.tasks];
    }
    save();
    notifyListeners();
  }

  Future<(NativeSmsResponse, SmsParseBatchResult?)> syncTasksFromDeviceSms({
    int days = 7,
  }) async {
    final resp = await NativeBridge.readRecentSms(days: days);
    if (!resp.ok) return (resp, null);
    final parsed = SmsTaskParser.mergeFromSms(
      _state.tasks,
      resp.messages,
      dismissedHashes: _state.dismissedSmsKeys,
    );
    _state.tasks = parsed.tasks;
    await save();
    notifyListeners();
    return (resp, parsed);
  }

  SmsParseBatchResult importTasksFromText(String rawText) {
    final parsed = SmsTaskParser.mergeFromPastedText(
      _state.tasks,
      rawText,
      dismissedHashes: _state.dismissedSmsKeys,
    );
    _state.tasks = parsed.tasks;
    save();
    notifyListeners();
    return parsed;
  }

  // ---- Expense Ledger & Smart Deduplication ----

  List<ExpenseRecord> expensesForMonth(String month) =>
      expenses.where((e) => e.date.startsWith(month)).toList();

  double monthExpenseTotal(String month) => expensesForMonth(month)
      .fold<double>(0.0, (sum, e) => sum + e.amount);

  ReconcileResult importExpensesCsv(String csvText, {String? fallbackSource}) {
    final rows = ExpenseEngine.parseCsv(csvText, fallbackSource: fallbackSource);
    final res = ExpenseEngine.reconcile(_state.expenses, rows);
    _state.expenses = res.records;
    // If current month has 0 expenses but imported rows belong to another month, jump there so user sees results immediately
    if (res.addedCount > 0 && expensesForMonth(_state.month).isEmpty) {
      final latestExp = res.records
          .map((e) => e.date)
          .where((d) => RegExp(r'^\d{4}-\d{2}').hasMatch(d))
          .toList()
        ..sort((a, b) => b.compareTo(a));
      if (latestExp.isNotEmpty) {
        _state.month = latestExp.first.substring(0, 7);
      }
    }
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

  void updateExpenseCategory(String id, ExpenseCategory category) {
    final next = _state.expenses
        .map((e) => e.id == id
            ? e.copyWith(
                category: category.name,
                updatedAt: DateTime.now().toIso8601String(),
              )
            : e)
        .toList();
    _state.expenses = next;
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
    regionPreset = d.regionId;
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

  /// 自动跳转到有数据的最新月份（当当前月份为空但导入数据在其他月份时）
  String? _autoJumpToPopulatedMonth() {
    final hasCurrentRec = _state.records.any((r) => r.date.startsWith(_state.month));
    final hasCurrentExp = _state.expenses.any((e) => e.date.startsWith(_state.month));
    if (hasCurrentRec || hasCurrentExp) return null;

    final allDates = <String>[
      ..._state.records.map((r) => r.date),
      ..._state.expenses.map((e) => e.date),
      ..._state.tasks.map((t) => t.date),
    ].where((d) => RegExp(r'^\d{4}-\d{2}').hasMatch(d)).toList()
      ..sort((a, b) => b.compareTo(a));

    if (allDates.isNotEmpty) {
      final targetMonth = allDates.first.substring(0, 7);
      if (targetMonth != _state.month) {
        _state.month = targetMonth;
        return targetMonth;
      }
    }
    return null;
  }

  Future<bool> importBackup(String rawJson) async {
    final res = await importBackupDetailed(rawJson);
    return res.ok;
  }

  Future<ImportBackupResult> importBackupDetailed(String rawJson) async {
    final parsed = Store.parseBackupJson(rawJson);
    if (parsed == null) {
      return const ImportBackupResult(
        ok: false,
        error: 'Invalid or unrecognized EndShift JSON backup',
      );
    }
    final prevMonth = _state.month;
    _state = parsed;
    regionPreset = _state.settings.deduction.regionId;
    _autoJumpToPopulatedMonth();
    final jumped = _state.month != prevMonth ? _state.month : null;
    await save();
    notifyListeners();
    return ImportBackupResult(
      ok: true,
      recordsCount: _state.records.length,
      expensesCount: _state.expenses.length,
      tasksCount: _state.tasks.length,
      jumpedMonth: jumped,
    );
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
    WebDavResult finalResult = res;
    if (res.ok && res.body != null) {
      final remote = Store.parseBackupJson(res.body!);
      if (remote == null) {
        finalResult = const WebDavResult(
          false,
          'Remote file is not valid EndShift JSON (check URL/path)',
        );
      } else {
        _state = Store.smartMerge(_state, remote);
        regionPreset = _state.settings.deduction.regionId;
        _autoJumpToPopulatedMonth();
        await Store.save(_state);
        webDavConfig = webDavConfig.copyWith(
          lastSyncAt: DateTime.now().toIso8601String(),
        );
        await Store.saveWebDavConfig(webDavConfig);
        if (webDavConfig.enabled) {
          WebDavClient.uploadBackup(webDavConfig, Store.encodeBackupJson(_state));
        }
        finalResult = WebDavResult(
          true,
          'Synced (${_state.records.length} shifts · ${_state.expenses.length} exp · ${_state.tasks.length} tasks)',
        );
      }
    }
    webDavSyncing = false;
    webDavLastStatus = finalResult.message;
    notifyListeners();
    return finalResult;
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
      syncWebDavPush(silent: true);
    }
  }

  void _notifyNavOnly() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void notifyListeners() {
    _dataRevision++;
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
