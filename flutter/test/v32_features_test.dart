import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/quotes.dart';
import 'package:hourcat/logic/store.dart';
import 'package:hourcat/logic/weather.dart';

void main() {
  group('ExpenseEngine Smart Deduplication', () {
    test('reconciles cross-platform merge, dup skip, refund offset, and repurchase', () {
      final sample = ExpenseEngine.sampleReconcileBatch('2026-12-16');
      final res = ExpenseEngine.reconcile(const [], sample);

      expect(res.crossMergedCount, 1); // Taobao + WeChat Pay same order ID
      expect(res.duplicateSkippedCount, 1); // Duplicate WeChat Pay row
      expect(res.refundOffsetCount, 2); // Douyin lamp + Alipay 1m cable
      expect(res.repurchaseKeptCount, 1); // Alipay 2m cable after refund

      final tb = res.records.firstWhere((e) => e.orderId == 'TB202612159041');
      expect(tb.status, ExpenseStatus.merged);
      expect(tb.source, contains('Taobao'));
      expect(tb.source, contains('WeChat Pay'));
      expect(tb.amount, 49.90);

      final dy = res.records.firstWhere((e) => e.orderId == 'DY3302991');
      expect(dy.status, ExpenseStatus.refunded);
      expect(dy.amount, 0.0);

      final rep = res.records.firstWhere((e) => e.orderId == 'AP551099');
      expect(rep.status, ExpenseStatus.repurchase);
      expect(rep.amount, 39.00);
    });

    test('parses WeChat / Alipay CSV format cleanly', () {
      const csv = '''
微信支付账单明细
交易时间,商品说明,收/支,金额(元),当前状态,商户单号
2026-12-16 12:15,午餐便当,支出,¥28.50,支付成功,WX20261216001
2026-12-16 12:20,退款-午餐便当,收入,¥28.50,已全额退款,WX20261216001
''';
      final rows = ExpenseEngine.parseCsv(csv);
      expect(rows.length, 2);
      expect(rows.first.source, 'WeChat Pay');
      expect(rows[1].isRefund, true);

      final res = ExpenseEngine.reconcile(const [], rows);
      expect(res.refundOffsetCount, 1);
      expect(res.records.first.amount, 0.0);
      expect(res.records.first.status, ExpenseStatus.refunded);
    });
  });

  group('Store Schema v2.2 & SmartMerge', () {
    test('encodes Schema v2.2 and remains backward compatible with v2.1 JSON', () {
      const legacyV21 = '''
{
  "version": "2.1",
  "month": "2026-12",
  "settings": {"baseSalary": 5200},
  "records": [
    {"id": "100", "date": "2026-12-10", "inTime": "07:50", "outTime": "21:00"}
  ],
  "restDays": ["2026-12-06"]
}
''';
      final parsed = Store.parseBackupJson(legacyV21);
      expect(parsed, isNotNull);
      expect(parsed!.settings.baseSalary, 5200);
      expect(parsed.records.length, 1);
      expect(parsed.expenses, isEmpty);

      final encoded = Store.encodeBackupJson(parsed);
      expect(encoded, contains('"schemaVersion": "2.3"'));
      final roundTrip = Store.parseBackupJson(encoded);
      expect(roundTrip!.records.first.date, '2026-12-10');
    });

    test('smartMerge preserves newer completed records and merges expenses without loss', () {
      final local = AppState(
        settings: const PaySettings(baseSalary: 5500),
        records: [
          const WorkRecord(id: '200', date: '2026-12-15', inTime: '07:50', outTime: '21:30'),
        ],
        month: '2026-12',
        restDays: {'2026-12-06'},
        expenses: [
          const ExpenseRecord(
            id: 'e1',
            orderId: 'ORD1',
            date: '2026-12-15',
            source: 'WeChat Pay',
            title: 'Coffee',
            amount: 18.0,
            updatedAt: '2026-12-15T12:00:00Z',
          ),
        ],
        updatedAt: '2026-12-15T14:00:00Z',
      );
      final remote = AppState(
        settings: const PaySettings(baseSalary: 5000),
        records: [
          const WorkRecord(id: '150', date: '2026-12-15', inTime: '07:50', outTime: null),
          const WorkRecord(id: '180', date: '2026-12-14', inTime: '07:50', outTime: '20:30'),
        ],
        month: '2026-12',
        restDays: {'2026-12-07'},
        expenses: [
          const ExpenseRecord(
            id: 'e2',
            orderId: 'ORD2',
            date: '2026-12-14',
            source: 'Alipay',
            title: 'Lunch',
            amount: 32.0,
            updatedAt: '2026-12-14T12:00:00Z',
          ),
        ],
        updatedAt: '2026-12-14T22:00:00Z',
      );

      final merged = Store.smartMerge(local, remote);
      expect(merged.records.length, 2);
      final dec15 = merged.records.firstWhere((r) => r.date == '2026-12-15');
      expect(dec15.outTime, '21:30'); // completed record beats ongoing
      expect(merged.expenses.length, 2);
      expect(merged.settings.baseSalary, 5500); // newer local settings kept
    });
  });

  group('Extended Weather & Philosopher Quotes', () {
    test('parses extended Open-Meteo telemetry (24H, pressure, visibility, wind dir, astro)', () {
      final json = {
        'current': {
          'time': '2026-12-16T12:00',
          'temperature_2m': 16.4,
          'apparent_temperature': 15.1,
          'relative_humidity_2m': 77,
          'wind_speed_10m': 13.2,
          'wind_direction_10m': 45,
          'wind_gusts_10m': 24.5,
          'pressure_msl': 1018.4,
          'cloud_cover': 65,
          'weather_code': 51,
          'is_day': 1,
        },
        'hourly': {
          'time': ['2026-12-16T12:00', '2026-12-16T13:00'],
          'temperature_2m': [16.4, 17.0],
          'weather_code': [51, 2],
          'precipitation_probability': [80, 40],
          'wind_speed_10m': [13.2, 11.0],
          'visibility': [12400, 15000],
          'dew_point_2m': [12.1, 12.0],
        },
        'daily': {
          'time': ['2026-12-16'],
          'temperature_2m_max': [17.5],
          'temperature_2m_min': [12.0],
          'weather_code': [51],
          'precipitation_probability_max': [85],
          'sunrise': ['2026-12-16T06:58'],
          'sunset': ['2026-12-16T17:42'],
          'daylight_duration': [38640],
          'wind_speed_10m_max': [18.5],
        },
      };
      final w = Weather.fromOpenMeteoJson(json, '东莞大宁');
      expect(w.pressureMsl, 1018.4);
      expect(w.visibilityKm, closeTo(12.4, 0.01));
      expect(w.windCompass, 'NE');
      expect(w.hourly.length, 2);
      expect(w.daily.first.sunrise, '06:58');
      expect(w.daily.first.sunset, '17:42');
      expect(w.todayTempRange, closeTo(5.5, 0.01));
    });

    test('all 14 philosopher quotes are English/original language without Chinese', () {
      expect(quotes.length, greaterThanOrEqualTo(366));
      final hasCjk = RegExp(r'[\u4e00-\u9fff]');
      for (final q in quotes) {
        expect(hasCjk.hasMatch(q.text), isFalse, reason: q.text);
      }
      expect(
        quotes.any((q) => q.author.contains('Wittgenstein') && q.text.contains('limits of my language')),
        isTrue,
      );
    });
  });
}
