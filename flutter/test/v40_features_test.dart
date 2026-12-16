import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/finance.dart';
import 'package:hourcat/logic/store.dart';
import 'package:hourcat/pages/finance_hub_page.dart';
import 'package:hourcat/pages/work_hub_page.dart';
import 'package:hourcat/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('v4.0 Finance Balance Scale, Balance Sheet & Bank SMS Parser', () {
    test('BankSmsParser extracts bank, last4, amount, balance and rejects OTP', () {
      final res = BankSmsParser.parse(
        '【招商银行】您尾号8821的储蓄卡12月16日消费人民币68.50元，余额12,340.50元。',
      );
      expect(res, isNotNull);
      expect(res!.bankName, '招商银行');
      expect(res.last4, '8821');
      expect(res.isIncome, isFalse);
      expect(res.amount, closeTo(68.50, 0.01));
      expect(res.balanceAfter, closeTo(12340.50, 0.01));

      final otp = BankSmsParser.parse('【招商银行】验证码 482910，5分钟内有效。');
      expect(otp, isNull);
    });

    test('Store Schema v2.4 round-trips accounts and monthlyBudget', () {
      final state = AppState(
        settings: const PaySettings(),
        records: [],
        month: '2026-12',
        restDays: {},
        monthlyBudget: 4500.0,
        accounts: const [
          FinanceAccount(
            id: 'a1',
            name: '招行储蓄卡',
            bankName: '招商银行',
            last4: '8821',
            type: AccountType.debitCard,
            balance: 15000.0,
          ),
          FinanceAccount(
            id: 'a2',
            name: '广发信用卡',
            bankName: '广发银行',
            last4: '1024',
            type: AccountType.creditCard,
            balance: 2200.0,
          ),
        ],
      );
      final encoded = Store.encodeBackupJson(state);
      final decoded = Store.parseBackupJson(encoded);
      expect(decoded, isNotNull);
      expect(decoded!.monthlyBudget, closeTo(4500.0, 0.01));
      expect(decoded.accounts.length, 2);
      expect(decoded.accounts.first.last4, '8821');
    });

    test('AppController importBankSms updates card balance & computes netWorth', () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = AppController();
      await ctrl.init();
      ctrl.upsertAccount(const FinanceAccount(
        id: 'acc-1',
        name: '招行储蓄卡',
        bankName: '招商银行',
        last4: '8821',
        type: AccountType.debitCard,
        balance: 10000.0,
      ));
      ctrl.upsertAccount(const FinanceAccount(
        id: 'acc-2',
        name: '基金定投',
        type: AccountType.investment,
        balance: 5000.0,
      ));
      ctrl.upsertAccount(const FinanceAccount(
        id: 'acc-3',
        name: '信用卡',
        type: AccountType.creditCard,
        balance: 1200.0,
      ));

      final parsed = ctrl.importBankSms(
        '【招商银行】您尾号8821的储蓄卡12月16日消费人民币100.00元，余额9,900.00元。',
      );
      expect(parsed, isNotNull);
      final fs = ctrl.financeSummary;
      expect(fs.liquidAssets, closeTo(9900.0, 0.01));
      expect(fs.investmentAssets, closeTo(5000.0, 0.01));
      expect(fs.totalLiabilities, closeTo(1200.0, 0.01));
      expect(fs.netWorth, closeTo(13700.0, 0.01));
      expect(ctrl.expenses.any((e) => e.amount == 100.0), isTrue);
      ctrl.dispose();
    });
  });

  group('v4.0 WorkHubPage & FinanceHubPage UI (360x800)', () {
    testWidgets('WorkHubPage & FinanceHubPage render cleanly and drill down in-place', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.runSampleExpenseDedup();

      // 1. WorkHubPage index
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
          home: WorkHubPage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('工时中枢'), findsOneWidget);
      expect(find.text('No.01'), findsOneWidget);
      expect(find.text('No.04'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. FinanceHubPage index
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
          home: FinanceHubPage(controller: ctrl),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('财务中枢'), findsOneWidget);
      expect(find.text('收支天平与限额'), findsOneWidget);
      expect(find.text('资产负债表'), findsOneWidget);
      expect(find.text('账单报表'), findsOneWidget);
      expect(find.text('交易流水与导入'), findsOneWidget);
      expect(tester.takeException(), isNull);

      ctrl.dispose();
    });

    testWidgets('FinanceHubPage supports interactive rightward swipe-to-return and sibling quick-switch', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = AppController();
      await ctrl.init();
      ctrl.setFinanceModule(1); // Open [01] Balance & Limit

      await tester.pumpWidget(
        AnimatedBuilder(
          animation: ctrl,
          builder: (_, _) => MaterialApp(
            locale: const Locale('zh'),
            supportedLocales: const [Locale('zh'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.standard,
            home: FinanceHubPage(controller: ctrl),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('SWIPE'), findsOneWidget);
      expect(find.text('资产'), findsOneWidget);

      // Sibling quick-switch to [02] Assets
      await tester.tap(find.text('资产'));
      await tester.pumpAndSettle();
      expect(ctrl.financeModule, 2);

      // Rightward swipe gesture returns to Finance Hub Index (0)
      await tester.fling(find.byType(FinanceHubPage), const Offset(220, 0), 900);
      await tester.pumpAndSettle();
      expect(ctrl.financeModule, 0);
      expect(find.text('财务中枢'), findsOneWidget);
      expect(tester.takeException(), isNull);
      ctrl.dispose();
    });
  });
}

