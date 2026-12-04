import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/lunar.dart';
import 'package:hourcat/logic/calendar.dart';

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
      final s = const PaySettings();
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
      // 09:00-21:00 扣 60 分钟 = 11h 工作；加班从 18:00 到 21:00 = 3h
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
      // 09:00-16:00 扣 60 分钟 = 6h，缺 2h
      expect(summary.totals.leaveMinutes, 120);
      // 扣款 = 2h × 5000/21.75/8
      expect(summary.totals.leaveDeduction, closeTo(2 * 5000 / 21.75 / 8, 0.01));
    });

    test('月度汇总金额', () {
      const s = PaySettings();
      final summary = Pay.summarize(
        [
          rec('2026-12-01', '09:00', '20:30', breakMin: 60), // 工作日加班 2.5h
          rec('2026-12-05', '10:00', '18:00', breakMin: 60, dayType: DayType.weekend), // 周末 7h
          rec('2026-12-06', '12:00', '16:00', breakMin: 0, dayType: DayType.weekend), // 周末 4h
        ],
        '2026-12',
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      // 2.5h×1.5 + 7h×2 + 4h×2 = 3.75 + 14 + 8 = 25.75 小时费
      final expected = 2.5 * 1.5 * 13.2183908 + 7 * 2 * 13.2183908 + 4 * 2 * 13.2183908;
      expect(summary.totals.pay, closeTo(expected, 0.01));
      expect(summary.gross, closeTo(5000 + expected, 0.01));
    });

    test('金额格式化', () {
      expect(Pay.money(5000), '¥5,000.00');
      expect(Pay.money(13.22), '¥13.22');
      expect(Pay.money(-57.47), '-¥57.47');
      expect(Pay.money(5340.38), '¥5,340.38');
    });
  });

  group('农历计算', () {
    test('2026-02-17 是春节（正月初一）', () {
      final t = Lunar.lunarText(2026, 2, 17);
      expect(t.text, '正月');
      expect(t.festival, '春节');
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

    test('节气计算月份正确', () {
      final terms = Lunar.solarTermsOfYear(2026);
      // 小寒（index 0）应在 1 月
      expect(terms[0][0], 1);
      // 立春（index 2）应在 2 月
      expect(terms[2][0], 2);
    });
  });

  group('节假日判断', () {
    test('2026-02-17 是节假日', () {
      expect(CalendarData.typeOf('2026-02-17'), DayType.holiday);
    });

    test('2026-02-14 是调休补班日', () {
      expect(CalendarData.typeOf('2026-02-14'), DayType.workday);
    });

    test('普通周六是周末', () {
      expect(CalendarData.typeOf('2026-12-05'), DayType.weekend);
    });
  });
}
