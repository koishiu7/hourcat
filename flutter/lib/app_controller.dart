/// 工时娘 · 应用状态管理（ChangeNotifier）
library;

import 'package:flutter/foundation.dart';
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
  String city = '东莞大宁';
  Weather? weather;
  bool weatherLoading = false;
  Quote topQuote = const Quote('', '');
  Quote footQuote = const Quote('', '');

  int tabIndex = 0;

  AppState get state => _state;
  bool get loaded => _loaded;
  PaySettings get settings => _state.settings;
  List<WorkRecord> get records => _state.records;

  Future<void> init() async {
    _state = await Store.load();
    city = await Store.loadCity();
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

  /// 今天是否休息
  bool isRestDay(String date) => _state.restDays.contains(date);

  void toggleRestDay(String date) {
    if (_state.restDays.contains(date)) {
      _state.restDays.remove(date);
      // 取消休息后，若已过上班时间，自动重新上班
      _autoStartCheck();
    } else {
      _state.restDays.add(date);
      // 标记休息：撤销当天自动生成的进行中记录
      _state.records.removeWhere(
          (r) => r.date == date && r.auto && r.outTime == null);
    }
    save();
    notifyListeners();
  }

  /// 今天的记录
  WorkRecord? todayRecord() {
    final today = Pay.dateKey(DateTime.now());
    for (final r in _state.records) {
      if (r.date == today) return r;
    }
    return null;
  }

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
      breakMin: _state.settings.breakMin,
      otStartMin: _state.settings.otStartMin,
      dayType: DayType.workday,
      auto: true,
    ));
    save();
    notifyListeners();
  }

  /// 打卡（下班）
  Future<void> punchOut() async {
    WorkRecord? rec = todayRecord();
    if (rec == null) {
      // 无记录则自动开始（兜底）
      _autoStartCheck();
      rec = todayRecord();
      if (rec == null) return;
    }
    if (rec.outTime != null) return;

    final now = DateTime.now();
    final hm = Pay.pad2(now.hour) + ':' + Pay.pad2(now.minute);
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
    await Vibration.vibrate(duration: 20);
    notifyListeners();
  }

  void _replaceRecord(WorkRecord rec) {
    _state.records.removeWhere((r) => r.id == rec.id);
    _state.records.add(rec);
  }

  /// 新增或更新记录
  void upsertRecord(WorkRecord rec) {
    _state.records.removeWhere((r) => r.id == rec.id);
    _state.records.add(rec);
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

  void clearRecords() {
    _state.records.clear();
    save();
    notifyListeners();
  }

  void setMonth(String month) {
    _state.month = month;
    save();
    notifyListeners();
  }

  Future<void> refreshWeather() async {
    weatherLoading = true;
    notifyListeners();
    try {
      weather = await fetchWeather(city);
    } catch (_) {
      weather = null;
    }
    weatherLoading = false;
    notifyListeners();
  }

  Future<void> switchCity() async {
    final idx = cities.indexWhere((c) => c.name == city);
    final next = cities[(idx + 1) % cities.length].name;
    city = next;
    await Store.saveCity(city);
    notifyListeners();
    await refreshWeather();
  }

  Future<void> save() => Store.save(_state);
}
