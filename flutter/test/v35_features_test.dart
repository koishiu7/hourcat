import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/deduction.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/weather.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v3.5 Real-World WeChat & Alipay Bill Parsing', () {
    test('parses real 11-column WeChat Pay CSV (交易类型 vs 收/支, "/" goods, same-minute distinct tradeNo)', () {
      const wechatCsv = '''
微信支付账单明细
微信昵称：[EndShift]
----------------------微信支付账单明细列表--------------------
交易时间,交易类型,交易对方,商品,收/支,金额(元),支付方式,当前状态,交易单号,商户单号,备注
2026-12-16 08:15:10,扫二维码付款,东莞地铁,/,支出,¥4.00,零钱,支付成功,4200001001,/,/
2026-12-16 08:15:45,扫二维码付款,东莞地铁,/,支出,¥4.00,零钱,支付成功,4200001002,/,/
2026-12-16 12:10:00,商户消费,美团外卖,猪脚饭套餐,支出,¥28.50,零钱通,支付成功,4200001003,MT20261216001,/
2026-12-16 13:00:00,转入零钱通,零钱通,/,/,¥500.00,零钱,支付成功,4200001004,/,/
2026-12-16 14:20:00,微信红包,张三,/,收入,¥10.00,零钱,已存入零钱,4200001005,/,/
''';
      final rows = ExpenseEngine.parseCsv(wechatCsv);
      expect(rows.length, 3);
      expect(rows[0].title, '东莞地铁');
      expect(rows[1].title, '东莞地铁');
      expect(rows[2].title, '猪脚饭套餐');

      final res = ExpenseEngine.reconcile(const [], rows);
      // Same-minute two subway rides with distinct tradeNo MUST both be kept!
      expect(res.addedCount, 3);
      expect(res.duplicateSkippedCount, 0);
      final total = res.records.fold<double>(0.0, (s, e) => s + e.amount);
      expect(total, closeTo(36.50, 0.01));
    });

    test('parses real 12-column Alipay CSV (multiline quoted goods, 不计收支 refund, 商家订单号 vs 交易订单号)', () {
      const alipayCsv = '\uFEFF支付宝交易明细\n'
          '导出信息：2026-12-01 至 2026-12-16\n'
          '----------------------------------------\n'
          '交易时间,交易分类,交易对方,对方账号,商品说明,收/支,金额,收/付款方式,交易状态,交易订单号,商家订单号,备注\n'
          '2026-12-16 18:05:00,日用百货,淘宝旗舰店,tb@alipay.com,"冬季加绒手套\n黑色均码",不计收支,59.90,余额宝,退款成功,20261216REF001\t,TB_ORDER_9988\t,\n'
          '2026-12-16 10:00:00,日用百货,淘宝旗舰店,tb@alipay.com,"冬季加绒手套\n黑色均码",支出,59.90,余额宝,交易成功,20261216PAY001\t,TB_ORDER_9988\t,\n'
          '2026-12-16 12:30:00,餐饮美食,瑞幸咖啡,lk@alipay.com,生椰拿铁,支出,9.90,花呗,交易成功,20261216PAY002\t,LK_ORDER_1001\t,\n'
          '2026-12-16 12:30:25,餐饮美食,瑞幸咖啡,lk@alipay.com,生椰拿铁,支出,9.90,花呗,交易成功,20261216PAY003\t,LK_ORDER_1002\t,\n'
          '2026-12-16 19:00:00,投资理财,余额宝,yeb@alipay.com,余额宝-自动转入,不计收支,1000.00,银行卡,交易成功,20261216YEB001\t,YEB_01\t,\n';

      final rows = ExpenseEngine.parseCsv(alipayCsv);
      expect(rows.length, 4); // 1 refund (不计收支+退款成功) + 3 real spends; 余额宝转入 skipped
      expect(rows.first.isRefund, true);
      expect(rows.first.orderId, 'TB_ORDER_9988'); // matched 商家订单号, NOT 交易订单号!

      final res = ExpenseEngine.reconcile(const [], rows);
      expect(res.refundOffsetCount, 1);
      final active = res.records.where((e) => e.amount > 0).toList();
      expect(active.length, 2); // Both 9.90 coffees kept!
      expect(active.fold<double>(0.0, (s, e) => s + e.amount), closeTo(19.80, 0.01));
    });
  });

  group('v3.5 Multi-Region Standards & Full UI/Coordinate Sync', () {
    test('switching region preset syncs city coordinates, minimum wage, and social security bases', () async {
      SharedPreferences.setMockInitialValues({});
      final c = AppController();
      await c.init();

      // Switch to Xiamen (福建厦门)
      await c.setRegionPreset('xiamen');
      expect(c.activeRegion.id, 'xiamen');
      expect(c.activeRegion.code, 'XM');
      expect(c.city, '厦门');
      expect(c.cityInfo.lat, closeTo(24.48, 0.02));
      expect(c.cityInfo.lon, closeTo(118.09, 0.02));
      expect(c.settings.otBase, 2265.0);

      final xmBreak = DeductionCalculator.calculate(6000, c.settings.deduction);
      expect(xmBreak.pensionBase, 4433.0);

      // Switch to Quanzhou (福建泉州)
      await c.setRegionPreset('quanzhou');
      expect(c.activeRegion.code, 'QZ');
      expect(c.city, '泉州');
      expect(c.cityInfo.lat, closeTo(24.87, 0.02));
      expect(c.settings.otBase, 2195.0);

      // Switch to Changsha & Changde (湖南长沙 / 常德)
      await c.setRegionPreset('changsha');
      expect(c.activeRegion.code, 'CS');
      expect(c.city, '长沙');
      expect(c.settings.otBase, 2100.0);

      await c.setRegionPreset('changde');
      expect(c.activeRegion.code, 'CD');
      expect(c.city, '常德');
      expect(c.cityInfo.lat, closeTo(29.03, 0.02));
      expect(c.settings.otBase, 1900.0);

      // Verify international city coordinates (Southern / Western hemispheres)
      final sydney = cityCoords('Sydney');
      expect(sydney.lat, lessThan(0));
      final ny = cityCoords('New York');
      expect(ny.lon, lessThan(0));
    });
  });
}
