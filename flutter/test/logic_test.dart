import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/theme.dart';
import 'package:hourcat/pages/records_page.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/lunar.dart';
import 'package:hourcat/logic/calendar.dart';
import 'package:hourcat/logic/weather.dart';
import 'package:hourcat/logic/i18n.dart';

void main() {
  group('薪资计算', () {
    WorkRecord rec(String date, String inT, String outT,
            {int? breakMin, DayType? dayType, int? otStart}) =>
        WorkRecord(
          id: '1',
          date: date,
          inTime: inT,
          outTime: outT,
          breakMin: breakMin,
          otStartMin: otStart,
          dayType: dayType ?? DayType.workday,
        );

    test('时薪 = 2300 ÷ 21.75 ÷ 8', () {
      const s = PaySettings();
      expect(Pay.hourlyRate(s), closeTo(13.2183908, 0.0001));
      expect(Pay.hourlyRate(s).toStringAsFixed(2), '13.22');
    });

    test('班次总时长 = 8 小时', () {
      const s = PaySettings();
      expect(Pay.shiftDuration(s), 480);
    });

    test('工作日 8 小时整（07:50-17:20，扣 90 分钟午休）：无加班', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-12-01', '07:50', '17:20', breakMin: 90),
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      expect(c.type, DayType.workday);
      expect(c.minutes, 480);
      expect(c.otMinutes, 0);
      expect(c.pay, 0);
    });

    test('工作日 18:00-21:00：加班 3h ×1.5', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-12-01', '09:00', '21:00', breakMin: 60),
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      expect(c.otMinutes, 180);
      expect(c.pay, closeTo(3 * 1.5 * 13.2183908, 0.01));
    });

    test('工作日 18:30 打卡 21:00 下班：加班 2.5h', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-12-01', '09:00', '21:00', breakMin: 60, otStart: 18 * 60 + 30),
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      expect(c.otMinutes, 150);
    });

    test('18:20 下班：加班 20 分钟不足 30 分钟，不计', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-12-01', '09:00', '18:20', breakMin: 60),
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      expect(c.otMinutes, 0);
      expect(c.pay, 0);
    });

    test('周末全天 ×2（按 30 分钟取整）', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-12-05', '10:00', '18:00', breakMin: 60, dayType: DayType.weekend),
        s,
      );
      expect(c.type, DayType.weekend);
      expect(c.minutes, 420);
      expect(c.otMinutes, 420);
      expect(c.pay, closeTo(7 * 2 * 13.2183908, 0.01));
    });

    test('法定节假日 8 小时 ×3', () {
      const s = PaySettings();
      final c = Pay.calcRecord(
        rec('2026-10-01', '09:00', '17:00', breakMin: 0, dayType: DayType.holiday),
        s,
      );
      expect(c.type, DayType.holiday);
      expect(c.pay, closeTo(8 * 3 * 13.2183908, 0.01));
    });

    test('请假扣款：工作日只上 6 小时，缺 2 小时扣底薪', () {
      const s = PaySettings();
      final summary = Pay.summarize(
        [
          rec('2026-12-01', '09:00', '16:00', breakMin: 60),
        ],
        '2026-12',
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      expect(summary.totals.leaveMinutes, 120);
      expect(summary.totals.leaveDeduction, closeTo(2 * 5000 / 21.75 / 8, 0.01));
    });

    test('月度汇总金额（税前与税后）', () {
      const s = PaySettings();
      final summary = Pay.summarize(
        [
          rec('2026-12-01', '09:00', '20:30', breakMin: 60),
          rec('2026-12-05', '10:00', '18:00', breakMin: 60, dayType: DayType.weekend),
          rec('2026-12-06', '12:00', '16:00', breakMin: 0, dayType: DayType.weekend),
        ],
        '2026-12',
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      final expected = 2.5 * 1.5 * 13.2183908 + 7 * 2 * 13.2183908 + 4 * 2 * 13.2183908;
      expect(summary.totals.pay, closeTo(expected, 0.01));
      expect(summary.gross, closeTo(5000 + expected, 0.01));
      expect(summary.netPay, lessThan(summary.gross));
    });

    test('金额格式化', () {
      expect(Pay.money(5000), '¥5,000.00');
      expect(Pay.money(13.22), '¥13.22');
      expect(Pay.money(-57.47), '-¥57.47');
      expect(Pay.money(5340.38), '¥5,340.38');
    });
  });

  group('东莞五险一金与个税扣除', () {
    test('东莞 2026 默认下限模式（单建统筹 0.5% + 公积金 5%）', () {
      const cfg = DeductionSettings();
      final res = DeductionCalculator.calculate(6500, cfg);
      // 养老 5521*8% = 441.68; 医疗 4775*0.5% = 23.88; 失业 2300*0.2% = 4.60
      expect(res.pension, closeTo(441.68, 0.01));
      expect(res.medical, closeTo(23.88, 0.01));
      expect(res.unemployment, closeTo(4.60, 0.01));
      expect(res.socialInsuranceTotal, closeTo(470.16, 0.01));
      // 公积金 2300*5% = 115.00，双边 230.00
      expect(res.housingFund, closeTo(115.00, 0.01));
      expect(res.housingFundMonthlyCredit, closeTo(230.00, 0.01));
      // 应纳税所得额 = 6500 - 470.16 - 115 - 5000 = 914.84 -> 3% = 27.45
      expect(res.taxableIncome, closeTo(914.84, 0.01));
      expect(res.taxRate, 0.03);
      expect(res.incomeTax, closeTo(27.45, 0.01));
      expect(res.netPay, closeTo(6500 - 470.16 - 115.00 - 27.45, 0.01));
    });

    test('按当月应发裁剪模式 + 统账结合 2% + 专项附加扣除', () {
      const cfg = DeductionSettings(
        baseMode: ContributionBaseMode.actualSalary,
        medicalPlan: DongguanMedicalPlan.combinedAccount,
        housingFundRate: 0.08,
        specialAdditionalDeduction: 1500, // 租房扣除
        monthlyAllowance: 500,
      );
      final res = DeductionCalculator.calculate(9500, cfg); // 税前合计 10000
      expect(res.grossTotal, 10000);
      expect(res.pensionBase, 10000);
      expect(res.pension, 800);
      expect(res.medicalBase, 10000);
      expect(res.medical, 200);
      expect(res.unemploymentBase, 10000);
      expect(res.unemployment, 20);
      expect(res.housingFundBase, 10000);
      expect(res.housingFund, 800);
      // 应税 = 10000 - 1020 - 800 - 5000 - 1500 = 1680 -> 3% = 50.40
      expect(res.taxableIncome, 1680);
      expect(res.incomeTax, closeTo(50.40, 0.01));
    });

    test('高薪进入 10% 税率档（速算扣除 210）', () {
      final (tax, rate, quick) = DeductionCalculator.calcMonthlyIncomeTax(5000);
      expect(rate, 0.10);
      expect(quick, 210);
      expect(tax, 290); // 5000 * 0.10 - 210
    });

    test('关闭税后估算时仅扣其他固定扣款', () {
      const cfg = DeductionSettings(enabled: false, otherDeduction: 120);
      final res = DeductionCalculator.calculate(5500, cfg);
      expect(res.socialInsuranceTotal, 0);
      expect(res.housingFund, 0);
      expect(res.incomeTax, 0);
      expect(res.netPay, 5380);
    });
  });

  group('农历与 21 世纪节气计算', () {
    test('2026-02-17 是春节（正月初一）', () {
      final t = Lunar.lunarText(2026, 2, 17);
      expect(t.text, '正月');
      expect(t.festival, '春节');
      expect(t.displayLabel, '春节');
    });

    test('2026-02-16 腊月小月廿九正确识别为除夕', () {
      final t = Lunar.lunarText(2026, 2, 16);
      expect(t.festival, '除夕');
      expect(t.displayLabel, '除夕');
    });

    test('2024-02-10 是春节（正月初一）', () {
      final t = Lunar.lunarText(2024, 2, 10);
      expect(t.text, '正月');
      expect(t.festival, '春节');
    });

    test('2025-01-01 是腊月初二', () {
      final t = Lunar.lunarText(2025, 1, 1);
      expect(t.text, '初二');
    });

    test('2026 年 21 世纪节气日期精确校对', () {
      expect(Lunar.solarTermOf(2026, 1, 5), '小寒');
      expect(Lunar.solarTermOf(2026, 2, 4), '立春');
      expect(Lunar.solarTermOf(2026, 4, 5), '清明');
      expect(Lunar.solarTermOf(2026, 12, 22), '冬至');
    });
  });

  group('2026 国务院节假日与调休判断', () {
    test('元旦补班 2026-01-04 为工作日', () {
      expect(CalendarData.isWorkday('2026-01-04'), isTrue);
      expect(CalendarData.typeOf('2026-01-04'), DayType.workday);
    });

    test('春节放假 9 天含 2026-02-23，且 2026-02-14 为调休补班', () {
      expect(CalendarData.typeOf('2026-02-17'), DayType.holiday);
      expect(CalendarData.typeOf('2026-02-23'), DayType.holiday);
      expect(CalendarData.isStatutoryTriplePay('2026-02-17'), isTrue);
      expect(CalendarData.typeOf('2026-02-14'), DayType.workday);
    });

    test('清明节 2026-04-04~06 与中秋节 2026-09-25~27 完整覆盖', () {
      expect(CalendarData.typeOf('2026-04-04'), DayType.holiday);
      expect(CalendarData.typeOf('2026-04-06'), DayType.holiday);
      expect(CalendarData.typeOf('2026-09-25'), DayType.holiday);
      expect(CalendarData.nameOf('2026-09-25'), '中秋节');
    });

    test('2026-04-25 不补班，属于普通周末', () {
      expect(CalendarData.isWorkday('2026-04-25'), isFalse);
      expect(CalendarData.typeOf('2026-04-25'), DayType.weekend);
    });

    test('普通周六是周末', () {
      expect(CalendarData.typeOf('2026-12-05'), DayType.weekend);
    });
  });

  group('天气解析与通勤提示', () {
    test('解析 Open-Meteo 实况与 5 日预报 JSON', () {
      final w = Weather.fromOpenMeteoJson({
        'current': {
          'temperature_2m': 24.6,
          'apparent_temperature': 25.1,
          'relative_humidity_2m': 78,
          'wind_speed_10m': 11.4,
          'weather_code': 61,
          'is_day': 1,
        },
        'daily': {
          'time': ['2026-12-13', '2026-12-14'],
          'temperature_2m_max': [26.2, 23.0],
          'temperature_2m_min': [18.4, 15.2],
          'weather_code': [61, 2],
          'precipitation_probability_max': [80, 15],
        },
      }, '东莞大宁');

      expect(w.city, '东莞大宁');
      expect(w.desc, '小雨');
      expect(w.daily.length, 2);
      expect(w.todayMax, 26.2);
      expect(w.todayPrecipProb, 80);
      expect(w.commuteTip, contains('带伞'));
    });
  });

  group('补记工时与双语字典验证', () {
    test('日期规范化支持单数字月日与斜杠并拦截非法日期', () {
      expect(AppController.normalizeDateKey('2026-12-5'), '2026-12-05');
      expect(AppController.normalizeDateKey('2026/2/3'), '2026-02-03');
      expect(AppController.normalizeDateKey('2026-02-30'), isNull);
      expect(AppController.normalizeDateKey('bad-date'), isNull);
    });

    test('upsertRecord 覆盖同日记录、清除休息日并同步当前月份', () {
      SharedPreferences.setMockInitialValues({});
      final c = AppController();
      c.setMonth('2026-12');
      c.toggleRestDay('2026-11-18');
      expect(c.isRestDay('2026-11-18'), isTrue);

      c.upsertRecord(const WorkRecord(
        id: 'r1',
        date: '2026-11-18',
        inTime: '07:50',
        outTime: '17:20',
        breakMin: 90,
      ));
      expect(c.records.length, 1);
      expect(c.isRestDay('2026-11-18'), isFalse);
      expect(c.state.month, '2026-11');

      // 同一天补记新记录应替换旧记录，不产生重复
      c.upsertRecord(const WorkRecord(
        id: 'r2',
        date: '2026-11-18',
        inTime: '07:50',
        outTime: '21:00',
        breakMin: 90,
      ));
      expect(c.records.length, 1);
      expect(c.records.first.outTime, '21:00');
    });

    test('中英双语字典完整返回', () {
      const zh = S(false);
      const en = S(true);
      expect(S.appName, 'EndShift');
      expect(zh.navClock, '打卡');
      expect(en.navClock, 'Clock');
      expect(zh.btnSaveRecord, '保存记录');
      expect(en.btnSaveRecord, 'Save Record');
    });

    testWidgets('记录页点击「补记」并点击「保存记录」成功写入工时（中文 & 英文双语）', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController();
      c.setMonth('2026-12');

      // 1. 中文界面补记测试
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: RecordsPage(controller: c),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('补记'));
      await tester.pumpAndSettle();

      expect(find.text('保存记录'), findsOneWidget);
      await tester.ensureVisible(find.text('保存记录'));
      await tester.tap(find.text('保存记录'));
      await tester.pumpAndSettle();

      expect(c.records.length, 1);
      expect(c.records.first.outTime, isNotNull);

      // 2. 英文界面渲染与按钮测试
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en', 'US'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en', 'US')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: RecordsPage(controller: c),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Shift Logs'), findsOneWidget);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Save Record'), findsOneWidget);
    });
  });
}
