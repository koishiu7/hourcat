import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/pages/home_page.dart';
import 'package:hourcat/pages/records_page.dart';
import 'package:hourcat/pages/settings_page.dart';
import 'package:hourcat/pages/stats_page.dart';
import 'package:hourcat/theme.dart';

void main() {
  testWidgets(
      'All 4 pages render cleanly at 360x800 in Standard & Nightshift themes without overflow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ctrl = AppController();
    await ctrl.init();
    ctrl.upsertRecord(const WorkRecord(
      id: 'smoke-1',
      date: '2026-03-01',
      inTime: '08:00',
      outTime: '20:30',
      note: '加班测试',
    ));
    ctrl.upsertRecord(const WorkRecord(
      id: 'smoke-2',
      date: '2026-03-30',
      inTime: '08:00',
      outTime: '19:30',
    ));
    ctrl.upsertRecord(const WorkRecord(
      id: 'smoke-3',
      date: '2026-03-31',
      inTime: '08:00',
      outTime: '21:00',
    ));

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final theme = mode == ThemeMode.light
          ? AppTheme.standard
          : AppTheme.nightshift(overload: true);

      for (final page in [
        HomePage(controller: ctrl),
        RecordsPage(controller: ctrl),
        StatsPage(controller: ctrl),
        SettingsPage(controller: ctrl),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(body: page),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final err = tester.takeException();
        if (err is FlutterError) debugPrint(err.toStringDeep());
        expect(
          err,
          isNull,
          reason: 'No exception on ${page.runtimeType} ($mode)',
        );
      }
    }
    ctrl.dispose();
  });
}
