import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/logic/task.dart';
import 'package:hourcat/logic/store.dart';
import 'package:hourcat/logic/webdav.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SmsTaskParser', () {
    final now = DateTime(2026, 12, 16, 14, 30);

    test('extracts parcel pickup code and ignores OTP codes', () {
      const sms = '''
【菜鸟驿站】您的包裹已到达大宁社区驿站，请凭取件码 4-2-1088 尽快领取。
【支付宝】验证码 839201，您正在登录，5分钟内有效，请勿泄露。
''';
      final res = SmsTaskParser.mergeFromPastedText(const [], sms, now: now);
      expect(res.addedCount, 1);
      expect(res.tasks.first.category, TaskCategory.pickup);
      expect(res.tasks.first.title, contains('4-2-1088'));
      expect(res.tasks.first.source, 'sms');
    });

    test('extracts 12306 train ticket with date and time', () {
      const sms =
          '【铁路12306】购票成功：您已购买12月18日 08:25 G1002次 深圳北-广州南 二等座 05车12A。';
      final res = SmsTaskParser.mergeFromPastedText(const [], sms, now: now);
      expect(res.addedCount, 1);
      expect(res.tasks.first.category, TaskCategory.travel);
      expect(res.tasks.first.date, '2026-12-18');
      expect(res.tasks.first.time, '08:25');
      expect(res.tasks.first.title, contains('G1002'));
    });

    test('extracts credit card bill due date and deduplicates', () {
      const sms =
          '【招商银行】您本月信用卡账单应还金额2,345.60元，最后还款日12月20日，请及时还款。';
      final first = SmsTaskParser.mergeFromPastedText(const [], sms, now: now);
      expect(first.addedCount, 1);
      expect(first.tasks.first.category, TaskCategory.bill);
      expect(first.tasks.first.date, '2026-12-20');

      final second = SmsTaskParser.mergeFromPastedText(first.tasks, sms, now: now);
      expect(second.addedCount, 0);
      expect(second.skippedDuplicateCount, 1);
    });
  });

  group('Store.parseBackupJson hardening', () {
    test('rejects empty JSON object or non-EndShift JSON', () {
      expect(Store.parseBackupJson('{}'), isNull);
      expect(Store.parseBackupJson('{"hello":"world"}'), isNull);
      expect(Store.parseBackupJson('<html>404</html>'), isNull);
    });

    test('handles UTF-8 BOM, markdown code fence, int id, and in/out aliases', () {
      const raw = '''\uFEFF```json
{
  "schema": "2.1",
  "month": "2026-10",
  "records": [
    {
      "id": 1001,
      "date": "2026-10-12",
      "in": "08:00",
      "out": "20:30",
      "breakMin": 90.0,
      "otStartMin": 1080.0
    }
  ]
}
```''';
      final state = Store.parseBackupJson(raw);
      expect(state, isNotNull);
      expect(state!.records.length, 1);
      expect(state.records.first.id, '1001');
      expect(state.records.first.inTime, '08:00');
      expect(state.records.first.outTime, '20:30');
    });

    test('round-trips tasks in Schema v2.3', () {
      final state = AppState(
        settings: const PaySettings(),
        records: const [],
        month: '2026-12',
        restDays: const <String>{},
        tasks: const [
          TaskItem(
            id: 't1',
            date: '2026-12-16',
            time: '18:00',
            title: '取件 4-2-1088',
            category: TaskCategory.pickup,
            source: 'sms',
          ),
        ],
      );
      final encoded = Store.encodeBackupJson(state);
      final decoded = Store.parseBackupJson(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.tasks.length, 1);
      expect(decoded.tasks.first.title, '取件 4-2-1088');
    });
  });

  group('WebDavClient.resolveTargetUri', () {
    test('handles serverUrl ending with directory + relative remotePath', () {
      final uri = WebDavClient.resolveTargetUri(
        'https://dav.jianguoyun.com/dav/',
        'EndShift/hourcat_backup.json',
      );
      expect(
        uri.toString(),
        'https://dav.jianguoyun.com/dav/EndShift/hourcat_backup.json',
      );
    });

    test('handles serverUrl already pointing to .json file directly', () {
      final uri = WebDavClient.resolveTargetUri(
        'https://dav.jianguoyun.com/dav/EndShift/backup.json',
        'EndShift/hourcat_backup.json',
      );
      expect(
        uri.toString(),
        'https://dav.jianguoyun.com/dav/EndShift/backup.json',
      );
    });

    test('prevents duplicate overlapping folder segments', () {
      final uri = WebDavClient.resolveTargetUri(
        'https://dav.jianguoyun.com/dav/EndShift',
        'EndShift/hourcat_backup.json',
      );
      expect(
        uri.toString(),
        'https://dav.jianguoyun.com/dav/EndShift/hourcat_backup.json',
      );
    });
  });

  group('AppController.importBackupDetailed auto-month jump', () {
    test('auto-jumps to latest imported record month when current month has none', () async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController();
      await c.init();
      c.setMonth('2026-12');

      const backup = '''
{
  "version": "2.2",
  "month": "2026-09",
  "records": [
    {
      "id": "r1",
      "date": "2026-09-15",
      "inTime": "07:50",
      "outTime": "20:00",
      "breakMin": 90,
      "otStartMin": 1080
    }
  ]
}''';
      final res = await c.importBackupDetailed(backup);
      expect(res.ok, isTrue);
      expect(res.recordsCount, 1);
      expect(res.jumpedMonth, '2026-09');
      expect(c.state.month, '2026-09');
    });
  });
}
