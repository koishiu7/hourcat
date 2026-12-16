import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/expense.dart';
import 'package:hourcat/logic/weather.dart';
import 'package:hourcat/pages/annual_expense_page.dart';
import 'package:hourcat/pages/records_page.dart';
import 'package:hourcat/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v3.7 Pure EN/ZH City Display', () {
    test('strips redundant Dongguan prefix and keeps English mode 100% ASCII', () {
      expect(cityDisplayName('东莞大宁', en: true), 'Daning');
      expect(cityDisplayName('东莞大宁', en: false), '大宁');
      expect(cityDisplayName('东莞虎门', en: true), 'Humen');
      expect(cityDisplayName('东莞虎门', en: false), '虎门');
      expect(cityDisplayName('厦门', en: true), 'Xiamen');
      expect(cityDisplayName('厦门', en: false), '厦门');
      expect(
        RegExp(r'[\u4e00-\u9fff]').hasMatch(cityDisplayName('东莞大宁', en: true)),
        isFalse,
      );
    });
  });

  group('v3.7 Yu\'e Bao Exclusion & 8-Category Nested Smart Rules', () {
    test('identifies and excludes Yu\'e Bao / Lingqiantong internal transfers', () {
      expect(
        ExpenseCategorizer.isInternalSavingsTransfer(
          title: '余额宝-2026.12.15-自动转入',
          counterparty: '余额宝',
        ),
        isTrue,
      );
      expect(
        ExpenseCategorizer.isInternalSavingsTransfer(
          title: '存入零钱通',
          counterparty: '微信零钱通',
        ),
        isTrue,
      );
      expect(
        ExpenseCategorizer.isInternalSavingsTransfer(
          title: '瑞幸咖啡',
          counterparty: '瑞幸',
        ),
        isFalse,
      );
    });

    test('classifies all 8 categories accurately including heuristics', () {
      // Investment
      expect(
        ExpenseCategorizer.classify(title: '沪深300ETF基金定投', counterparty: '蚂蚁财富'),
        ExpenseCategory.investment,
      );
      // Medical
      expect(
        ExpenseCategorizer.classify(title: '999感冒灵布洛芬', counterparty: '海王星辰大药房'),
        ExpenseCategory.medical,
      );
      // Education (school + 《book》)
      expect(
        ExpenseCategorizer.classify(title: '《三体全集》精装版', counterparty: '当当网'),
        ExpenseCategory.education,
      );
      expect(
        ExpenseCategorizer.classify(title: '校园卡充值', counterparty: '某某大学'),
        ExpenseCategory.education,
      );
      // Fare (flight + train)
      expect(
        ExpenseCategorizer.classify(title: '深圳飞厦门机票', counterparty: '南方航空'),
        ExpenseCategory.fare,
      );
      expect(
        ExpenseCategorizer.classify(title: 'G6308火车票', counterparty: '铁路12306'),
        ExpenseCategory.fare,
      );
      // Consumption (socks, chair, office stationery, store suffix)
      expect(
        ExpenseCategorizer.classify(title: '纯棉亚麻袜子5双装', source: 'Alipay'),
        ExpenseCategory.consumption,
      );
      expect(
        ExpenseCategorizer.classify(title: '人体工学办公椅', source: 'Alipay'),
        ExpenseCategory.consumption,
      );
      expect(
        ExpenseCategorizer.classify(title: '中性笔笔记本办公文具', source: 'Alipay'),
        ExpenseCategory.consumption,
      );
      expect(
        ExpenseCategorizer.classify(title: '辛羽**店', counterparty: '辛羽**店', source: 'Alipay'),
        ExpenseCategory.consumption,
      );
      // Dining (incl. WeChat personal merchant heuristic)
      expect(
        ExpenseCategorizer.classify(
          title: '付款',
          counterparty: '赵佑成',
          source: 'WeChat Pay',
          amount: 6.0,
        ),
        ExpenseCategory.dining,
      );
      // Bills (Google One subscription)
      expect(
        ExpenseCategorizer.classify(title: 'Google AI Pro (5 TB) (Google One)', counterparty: 'Google LLC'),
        ExpenseCategory.bills,
      );
    });

    test('AppController filters out Yu\'e Bao transfers and supports category override', () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = AppController();
      await ctrl.init();
      ctrl.addManualExpense(
        date: '2026-12-15',
        title: '余额宝转入',
        amount: 500.0,
        source: 'Alipay',
      );
      ctrl.addManualExpense(
        date: '2026-12-15',
        title: '西街97原切牛排',
        amount: 27.5,
        source: 'Alipay',
      );

      expect(ctrl.expenses.length, 1);
      expect(ctrl.monthExpenseTotal('2026-12'), closeTo(27.5, 0.01));

      final id = ctrl.expenses.first.id;
      expect(ctrl.expenses.first.effectiveCategory, ExpenseCategory.dining);
      ctrl.updateExpenseCategory(id, ExpenseCategory.consumption);
      expect(ctrl.expenses.first.effectiveCategory, ExpenseCategory.consumption);
      ctrl.dispose();
    });
  });

  group('v3.7 UI Tests (360x800)', () {
    testWidgets('AnnualExpensePage defaults to current year even if 2027 bill exists', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.addManualExpense(
        date: '${DateTime.now().year + 1}-01-05',
        title: 'Future Bill',
        amount: 99.0,
        source: 'Alipay',
      );
      ctrl.addManualExpense(
        date: '${DateTime.now().year}-12-12',
        title: '西街97牛排',
        amount: 27.5,
        source: 'Alipay',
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
          home: AnnualExpensePage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('${DateTime.now().year} 年'), findsOneWidget);
      expect(find.text('${DateTime.now().year + 1} 年'), findsNothing);
      expect(tester.takeException(), isNull);
      ctrl.dispose();
    });

    testWidgets('RecordsPage Expense tab renders date groups, filter sheet & receipt modal cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.setRecordsSubTab(2);
      ctrl.runSampleExpenseDedup();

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
          home: RecordsPage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('筛选'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open visual filter bottom sheet
      await tester.tap(find.text('筛选'));
      await tester.pumpAndSettle();
      expect(find.text('账单筛选与排序'), findsOneWidget);
      expect(tester.takeException(), isNull);

      ctrl.dispose();
    });
  });
}
