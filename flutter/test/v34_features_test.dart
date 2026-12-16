import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/task.dart';
import 'package:hourcat/logic/store.dart';
import 'package:hourcat/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v3.4 SMS Task Dismiss Blacklist & Undo', () {
    test('swiping away an SMS task blacklists its hash and prevents rescan; Undo restores it', () async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController();
      await c.init();

      const sms = '【菜鸟驿站】您的包裹已到达大宁社区驿站，请凭取件码 9-1-2048 尽快领取。';
      final first = c.importTasksFromText(sms);
      expect(first.addedCount, 1);
      expect(c.tasks.length, 1);

      final task = c.tasks.first;
      final removed = c.deleteTask(task.id);
      expect(removed, isNotNull);
      expect(c.tasks, isEmpty);
      expect(c.state.dismissedSmsKeys, contains(task.sourceHash));

      // Rescanning the same SMS must NOT re-add it
      final rescan = c.importTasksFromText(sms);
      expect(rescan.addedCount, 0);
      expect(rescan.skippedDuplicateCount, 1);
      expect(c.tasks, isEmpty);

      // Undo restores the task and clears the blacklist entry
      c.restoreTask(removed!);
      expect(c.tasks.length, 1);
      expect(c.state.dismissedSmsKeys, isNot(contains(task.sourceHash)));
    });

    test('dismissedSmsKeys round-trips through JSON backup & smartMerge', () {
      final local = AppState(
        settings: const PaySettings(),
        records: const [],
        month: '2026-12',
        restDays: const {},
        tasks: const [],
        dismissedSmsKeys: const {'sms_hash_abc'},
      );
      final encoded = Store.encodeBackupJson(local);
      final decoded = Store.parseBackupJson(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.dismissedSmsKeys, contains('sms_hash_abc'));

      final remote = AppState(
        settings: decoded.settings,
        records: const [],
        month: '2026-12',
        restDays: const {},
        tasks: const [
          TaskItem(
            id: 't_old',
            date: '2026-12-16',
            title: '取件 9-1-2048',
            source: 'sms',
            sourceHash: 'sms_hash_abc',
          ),
        ],
      );
      final merged = Store.smartMerge(local, remote);
      expect(merged.tasks, isEmpty);
      expect(merged.dismissedSmsKeys, contains('sms_hash_abc'));
    });
  });

  group('v3.4 Four-Step CSV Cleaning & Buy-Refund Pipeline', () {
    test('parses Alipay/WeChat dirty CSV (BOM, preamble, tabs, ¥1,299.00, skips 不计收支/余额宝, reverse-chronological refund)', () {
      const dirtyCsv = '''\uFEFF支付宝交易记录明细查询
账号:[user@example.com]
起始日期:[2026-12-01 00:00:00] 终止日期:[2026-12-16 23:59:59]
---------------------------------交易记录明细列表------------------------------------
交易时间,交易分类,交易对方,对方账号,商品说明,收/支,金额,收/付款方式,交易状态,交易订单号,商家订单号,备注
2026-12-16 18:10:00,日用百货,某旗舰店,shop@tb,机械键盘退款,收入,¥1,299.00,原路退回,20261216REF99\t,MCH_KB_001\t,
2026-12-16 14:00:00,转账,余额宝,yeb,余额宝-自动转入,不计收支,¥500.00,余额,交易成功,20261216YEB01\t,/\t,
2026-12-16 12:30:00,日用百货,某旗舰店,shop@tb,机械键盘,支出,¥1,299.00,余额宝,交易成功,20261216PAY01\t,MCH_KB_001\t,
2026-12-16 10:00:00,餐饮美食,楼下咖啡,coffee,美式咖啡,支出,¥18.50,零钱,交易成功,20261216COF01\t,MCH_COF_01\t,
2026-12-16 09:00:00,服饰,某服装店,cloth,外套,支出,¥399.00,花呗,交易关闭,20261216CLS01\t,MCH_CLS_01\t,
''';

      final rows = ExpenseEngine.parseCsv(dirtyCsv);
      // Should skip 余额宝(不计收支) and 外套(交易关闭), keeping 3 rows (pay KB, refund KB, coffee)
      expect(rows.length, 3);

      final res = ExpenseEngine.reconcile(const [], rows);
      // Even though refund appeared ABOVE purchase in CSV, chronological sort offsets it cleanly!
      expect(res.refundOffsetCount, 1);
      final netTotal = res.records
          .where((e) => e.status != ExpenseStatus.refunded)
          .fold<double>(0.0, (s, e) => s + e.amount);
      expect(netTotal, closeTo(18.50, 0.001));

      // Re-importing the exact same CSV is 100% idempotent
      final second = ExpenseEngine.reconcile(res.records, rows);
      expect(second.addedCount, 0);
    });

    test('handles partial refund with net amount and Chinese offset note', () {
      final rows = [
        const RawBillRow(
          id: 'p1',
          orderId: 'ORD_PARTIAL_88',
          date: '2026-12-15',
          time: '10:00',
          source: 'Taobao',
          title: '两件T恤',
          amount: 200.00,
        ),
        const RawBillRow(
          id: 'r1',
          orderId: 'ORD_PARTIAL_88',
          date: '2026-12-16',
          time: '11:00',
          source: 'Taobao',
          title: '退款-两件T恤',
          amount: 80.00,
          isRefund: true,
        ),
      ];
      final res = ExpenseEngine.reconcile(const [], rows);
      expect(res.refundOffsetCount, 1);
      expect(res.records.length, 1);
      expect(res.records.first.amount, closeTo(120.00, 0.001));
      expect(res.records.first.status, ExpenseStatus.ok);
      expect(res.records.first.note, contains('已抵扣退款 ¥80.00'));
    });

    test('unlinked repeated buy-refund (buy -> refund -> buy -> refund -> buy) keeps only the 3rd purchase', () {
      final rows = [
        const RawBillRow(
          id: 'b1',
          orderId: 'NO_LINK_B1',
          date: '2026-12-01',
          time: '10:00',
          source: 'Douyin',
          title: '运动鞋',
          counterparty: '潮流鞋店',
          amount: 299.00,
        ),
        const RawBillRow(
          id: 'rf1',
          orderId: 'NEW_REF_R1',
          date: '2026-12-03',
          time: '11:00',
          source: 'Douyin',
          title: '退款',
          counterparty: '潮流鞋店',
          amount: 299.00,
          isRefund: true,
        ),
        const RawBillRow(
          id: 'b2',
          orderId: 'NO_LINK_B2',
          date: '2026-12-05',
          time: '12:00',
          source: 'Douyin',
          title: '运动鞋',
          counterparty: '潮流鞋店',
          amount: 299.00,
        ),
        const RawBillRow(
          id: 'rf2',
          orderId: 'NEW_REF_R2',
          date: '2026-12-07',
          time: '13:00',
          source: 'Douyin',
          title: '退款',
          counterparty: '潮流鞋店',
          amount: 299.00,
          isRefund: true,
        ),
        const RawBillRow(
          id: 'b3',
          orderId: 'NO_LINK_B3',
          date: '2026-12-10',
          time: '14:00',
          source: 'Douyin',
          title: '运动鞋',
          counterparty: '潮流鞋店',
          amount: 299.00,
        ),
      ];

      final res = ExpenseEngine.reconcile(const [], rows);
      expect(res.refundOffsetCount, 2);
      final active = res.records.where((e) => e.status != ExpenseStatus.refunded).toList();
      expect(active.length, 1);
      expect(active.first.orderId, 'NO_LINK_B3');
      expect(active.first.amount, closeTo(299.00, 0.001));
    });
  });
}
