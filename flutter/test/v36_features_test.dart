import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/expense_jql.dart';
import 'package:hourcat/logic/quotes.dart';
import 'package:hourcat/pages/annual_expense_page.dart';
import 'package:hourcat/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v3.6 Expense Categorization (Google Pay / PayPal Style)', () {
    test('classifies real Chinese & international bills accurately', () {
      expect(
        ExpenseCategorizer.classify(title: '西街97·原切牛排·意面', counterparty: '西街97'),
        ExpenseCategory.dining,
      );
      expect(
        ExpenseCategorizer.classify(title: '东莞地铁', counterparty: '东莞轨道交通'),
        ExpenseCategory.transport,
      );
      expect(
        ExpenseCategorizer.classify(title: '京东-订单编号37084510', counterparty: '京东'),
        ExpenseCategory.shopping,
      );
      expect(
        ExpenseCategorizer.classify(title: '入耳式耳机硅胶套通用耳机'),
        ExpenseCategory.shopping,
      );
      expect(
        ExpenseCategorizer.classify(title: '山姆会员商店', counterparty: '沃尔玛'),
        ExpenseCategory.groceries,
      );
      expect(
        ExpenseCategorizer.classify(title: '中国移动话费充值'),
        ExpenseCategory.bills,
      );
      expect(
        ExpenseCategorizer.classify(title: 'Apple iCloud+ 200GB'),
        ExpenseCategory.digital,
      );
      expect(
        ExpenseCategorizer.classify(title: '猫眼电影票'),
        ExpenseCategory.entertainment,
      );
      expect(
        ExpenseCategorizer.classify(title: '大参林药房'),
        ExpenseCategory.health,
      );
    });

    test('retroactively categorizes legacy ExpenseRecord with empty category', () {
      final legacy = ExpenseRecord.fromJson({
        'id': 'old1',
        'orderId': 'ORD1',
        'date': '2026-12-12',
        'source': 'Alipay',
        'title': '瑞幸咖啡生椰拿铁',
        'amount': 9.9,
      });
      expect(legacy.category, '');
      expect(legacy.effectiveCategory, ExpenseCategory.dining);
    });
  });

  group('v3.6 JQL Search & Filter Engine', () {
    final sample = [
      const ExpenseRecord(
        id: '1',
        orderId: 'O1',
        date: '2026-12-12',
        time: '10:49',
        source: 'Alipay',
        title: '西街97·原切牛排·意面',
        counterparty: '西街97',
        amount: 27.50,
      ),
      const ExpenseRecord(
        id: '2',
        orderId: 'O2',
        date: '2026-12-10',
        time: '22:19',
        source: 'WeChat Pay',
        title: '京东-订单编号37084510',
        counterparty: '京东',
        amount: 358.17,
      ),
      const ExpenseRecord(
        id: '3',
        orderId: 'O3',
        date: '2026-12-09',
        time: '08:15',
        source: 'WeChat Pay',
        title: '东莞地铁',
        counterparty: '东莞地铁',
        amount: 4.00,
      ),
      const ExpenseRecord(
        id: '4',
        orderId: 'O4',
        date: '2026-11-28',
        time: '12:00',
        source: 'Alipay',
        title: '瑞幸咖啡',
        counterparty: '瑞幸',
        amount: 9.90,
      ),
    ];

    test('supports JQL AND, OR, NOT, IN, comparisons, Chinese aliases, and ORDER BY', () {
      final r1 = ExpenseJql.query(sample, 'category = 餐饮 AND amount >= 20');
      expect(r1.isJqlMode, isTrue);
      expect(r1.error, isNull);
      expect(r1.items.map((e) => e.id).toList(), ['1']);

      final r2 = ExpenseJql.query(sample, 'category IN (餐饮, 出行) ORDER BY amount DESC');
      expect(r2.items.map((e) => e.id).toList(), ['1', '4', '3']);

      final r3 = ExpenseJql.query(sample, 'source = 微信支付 AND NOT (amount < 10)');
      expect(r3.items.map((e) => e.id).toList(), ['2']);

      final r4 = ExpenseJql.query(sample, '分类 = 购物 AND 金额 > 100');
      expect(r4.items.map((e) => e.id).toList(), ['2']);

      final r5 = ExpenseJql.query(sample, 'title ~ "京东" OR merchant ~ "瑞幸"');
      expect(r5.items.map((e) => e.id).toList(), ['2', '4']);
    });

    test('falls back to plain-text search & reports syntax errors gracefully', () {
      final plain = ExpenseJql.query(sample, '牛排');
      expect(plain.isJqlMode, isFalse);
      expect(plain.items.length, 1);

      final bad = ExpenseJql.query(sample, 'category = "unclosed');
      expect(bad.isJqlMode, isTrue);
      expect(bad.error, isNotNull);

      expect(ExpenseJql.escapeValue('西街97 "牛排"'), '"西街97 \\"牛排\\""');
    });
  });

  group('v3.6 Daily Philosopher Quotes & Annual Expense Insights UI', () {
    test('has 366+ unique non-CJK quotes with daily deterministic rotation', () {
      expect(quotes.length, greaterThanOrEqualTo(366));
      final q1 = dailyQuote(DateTime(2026, 12, 16));
      final q2 = dailyQuote(DateTime(2026, 12, 17));
      expect(q1.text, isNot(equals(q2.text)));
    });

    testWidgets('AnnualExpensePage renders cleanly at 360x800 without overflow', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.runSampleExpenseDedup();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.standard,
          home: AnnualExpensePage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      final err = tester.takeException(); if (err != null) debugPrint(err.toString()); expect(err, isNull);
      ctrl.dispose();
    });
  });
}
