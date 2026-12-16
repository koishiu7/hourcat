import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/weather.dart';
import 'package:hourcat/pages/stats_page.dart';
import 'package:hourcat/theme.dart';
import 'package:hourcat/widgets/weather_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v3.8 Weather AQI, UV, Solar & Beaufort Wind', () {
    test('parses UV/solar from Open-Meteo and round-trips AQI/PM2.5/UV in cache JSON', () {
      final w = Weather.fromOpenMeteoJson({
        'current': {
          'time': '2026-12-16T11:00',
          'temperature_2m': 13.0,
          'apparent_temperature': 10.0,
          'relative_humidity_2m': 62,
          'weather_code': 3,
          'wind_speed_10m': 24.0,
          'wind_direction_10m': 45,
          'uv_index': 1.2,
          'shortwave_radiation': 145.0,
        },
        'daily': {
          'time': ['2026-12-16'],
          'temperature_2m_max': [17.0],
          'temperature_2m_min': [11.0],
          'weather_code': [3],
          'precipitation_probability_max': [10],
          'uv_index_max': [4.8],
        },
      }, '东莞大宁').copyWith(aqi: 9, pm25: 3.4, pm10: 8.2);

      expect(w.aqi, 9);
      expect(w.aqiLevelZh, '优');
      expect(w.aqiAdviceZh, '健康人群无需防护');
      expect(w.uvIndex, closeTo(1.2, 0.01));
      expect(w.uvIndexMax, closeTo(4.8, 0.01));
      expect(w.uvLevelZh, '最弱');
      expect(w.uvAdviceZh, '几乎无晒伤风险');
      expect(w.solarRadiation, closeTo(145.0, 0.01));
      expect(w.beaufortScale, 4);
      expect(w.windDirZh, '东北风');

      final cached = Weather.fromCacheJson(w.toCacheJson());
      expect(cached.aqi, 9);
      expect(cached.pm25, closeTo(3.4, 0.01));
      expect(cached.uvIndex, closeTo(1.2, 0.01));
      expect(cached.solarRadiation, closeTo(145.0, 0.01));
    });
  });

  group('v3.8 Embedded Spending Insights in StatsPage & Weather HUD UI', () {
    testWidgets('StatsPage embeds Spending Report as full-screen tab without back button', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.runSampleExpenseDedup();
      ctrl.openSpendingInsights();
      expect(ctrl.tabIndex, 2);
      expect(ctrl.statsSubTab, 1);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.standard,
          home: StatsPage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('账单报表'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_sharp), findsNothing);
      expect(tester.takeException(), isNull);

      ctrl.openExpensesFiltered(category: ExpenseCategory.dining);
      expect(ctrl.tabIndex, 1);
      expect(ctrl.recordsSubTab, 2);
      expect(ctrl.pendingExpenseCategory, ExpenseCategory.dining);
      ctrl.dispose();
    });

    testWidgets('Weather sheet renders AQI, UV, Feels Like & Wind Compass cleanly at 360x800', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.weather = Weather(
        temp: 13.0,
        feels: 10.0,
        humidity: 60,
        wind: 24.0,
        windDirection: 45,
        code: 3,
        city: '东莞大宁',
        aqi: 9,
        pm25: 3.2,
        pm10: 7.5,
        uvIndex: 1.0,
        uvIndexMax: 4.5,
        solarRadiation: 160.0,
        updatedAt: DateTime(2026, 12, 16, 11, 0),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const [Locale('zh'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.standard,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showWeatherForecastSheet(ctx, ctrl),
                child: const Text('OpenWeather'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text('OpenWeather'));
      await tester.pumpAndSettle();

      expect(find.text('空气质量'), findsOneWidget);
      expect(find.text('紫外线指数'), findsOneWidget);
      expect(find.text('风力罗盘'), findsOneWidget);
      expect(tester.takeException(), isNull);
      ctrl.dispose();
    });
  });
}
