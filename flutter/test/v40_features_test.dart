import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hourcat/app_controller.dart';
import 'package:hourcat/logic/pay.dart';
import 'package:hourcat/logic/finance.dart';
import 'package:hourcat/logic/store.dart';
import 'package:hourcat/pages/finance_hub_page.dart';
import 'package:hourcat/pages/work_hub_page.dart';
import 'package:flutter/physics.dart';
import 'package:hourcat/ef/niri_motion.dart';
import 'package:hourcat/theme.dart';
import 'package:hourcat/widgets/ef_hub_shell.dart';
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

      // 1. WorkHubPage center-outward main screen (Calendar visible directly, zero 2x2 boxes)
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
      expect(find.text('工时'), findsOneWidget);
      expect(find.text('五险一金拆解 ↗'), findsOneWidget);
      expect(find.text('No.01'), findsNothing);
      expect(tester.takeException(), isNull);

      // 2. FinanceHubPage center-outward main screen (3-side scale + editable Invest + breakdown, zero 2x2 boxes)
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
      expect(find.text('财务'), findsOneWidget);
      expect(find.text('投资 ✎'), findsOneWidget);
      expect(find.text('周/月/年报表'), findsOneWidget);
      expect(find.text('No.01'), findsNothing);
      expect(tester.takeException(), isNull);

      ctrl.dispose();
    });

    testWidgets('FinanceHubPage supports smooth 2-layer parallax swipe-to-return and sibling quick-switch', (tester) async {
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
      expect(find.text('02'), findsOneWidget);

      // Sibling quick-switch to [02] Assets
      await tester.tap(find.text('02'));
      await tester.pumpAndSettle();
      expect(ctrl.financeModule, 2);

      // Rightward swipe gesture smoothly slides detail layer out to Finance main view (0)
      await tester.fling(find.byType(FinanceHubPage), const Offset(220, 0), 900);
      await tester.pumpAndSettle();
      expect(ctrl.financeModule, 0);
      expect(find.text('财务'), findsOneWidget);
      expect(tester.takeException(), isNull);
      ctrl.dispose();
    });

    test('v4.2 checkAutoClockIn triggers at/after 07:50 on workday and skips before 07:50', () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = AppController();
      await ctrl.init();

      // Use a future Thursday workday so ctrl.init()'s own today check doesn't collide
      final beforeShift = DateTime(2026, 12, 24, 7, 45);
      expect(ctrl.checkAutoClockIn(beforeShift), isFalse);
      expect(ctrl.recordForDate('2026-12-24'), isNull);

      final atShift = DateTime(2026, 12, 24, 7, 50);
      expect(ctrl.checkAutoClockIn(atShift), isTrue);
      final rec = ctrl.recordForDate('2026-12-24');
      expect(rec, isNotNull);
      expect(rec!.inTime, '07:50');
      expect(rec.auto, isTrue);

      // Idempotent if called again later
      expect(ctrl.checkAutoClockIn(DateTime(2026, 12, 24, 8, 5)), isFalse);
      ctrl.dispose();
    });

    test('v4.2 manual monthly investment overrides scale and round-trips through backup JSON', () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = AppController();
      await ctrl.init();
      final m = ctrl.state.month;
      ctrl.setMonthlyInvestment(m, 1500.0);
      expect(ctrl.financeSummary.monthlyInvestment, 1500.0);

      final jsonStr = Store.encodeBackupJson(ctrl.state);
      final parsed = Store.parseBackupJson(jsonStr);
      expect(parsed, isNotNull);
      expect(parsed!.manualInvestments[m], 1500.0);
      ctrl.dispose();
    });

    test('v4.4 NiriSpring mobile curve settles smoothly and rubberBand is non-linear', () {
      final sim = SpringSimulation(
        NiriSpring.overlay,
        0.0,
        1.0,
        0.0,
        tolerance: NiriSpring.tolerance,
      );
      // Mobile-calibrated response (~0.35s): reaches >85% around 240ms and settles cleanly
      expect(sim.x(0.24), greaterThan(0.85));
      expect(sim.isDone(0.85), isTrue);
      expect(sim.x(0.85), closeTo(1.0, 0.002));
      // Apple WWDC pow(x, 0.7) non-linear rubber-band resists progressively
      final smallPull = NiriSpring.rubberBand(0.05);
      final bigPull = NiriSpring.rubberBand(0.30);
      expect(smallPull, greaterThan(0.0));
      expect(bigPull, greaterThan(smallPull));
      expect(bigPull / 0.30, lessThan(smallPull / 0.05));
    });

    testWidgets('v4.3 NiriViewportStrip swipes between tabs and respects swipeEnabled lock',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int activeIdx = 0;
      final pos = ValueNotifier<double>(0.0);
      addTearDown(pos.dispose);

      Widget buildStrip(bool swipeEnabled) => MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) => Scaffold(
                body: NiriViewportStrip(
                  index: activeIdx,
                  swipeEnabled: swipeEnabled,
                  positionNotifier: pos,
                  onIndexChanged: (next) => setState(() => activeIdx = next),
                  children: const [
                    Center(child: Text('TAB_0')),
                    Center(child: Text('TAB_1')),
                    Center(child: Text('TAB_2')),
                  ],
                ),
              ),
            ),
          );

      await tester.pumpWidget(buildStrip(true));
      await tester.pumpAndSettle();
      expect(activeIdx, 0);

      // Leftward fling advances smoothly to TAB_1
      await tester.fling(find.byType(NiriViewportStrip), const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expect(activeIdx, 1);
      expect(pos.value, closeTo(1.0, 0.01));

      // When swipeEnabled is false (inside sub-module), horizontal fling does not switch tab
      await tester.pumpWidget(buildStrip(false));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(NiriViewportStrip), const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expect(activeIdx, 1);
    });

    test('v4.5 UIScrollView rubberBand round-trips via inverseRubberBand and glide is smooth', () {
      for (final raw in [-0.4, -0.1, 0.05, 0.25, 0.6]) {
        final shown = NiriSpring.rubberBand(raw);
        expect(shown.abs(), lessThanOrEqualTo(raw.abs() * NiriSpring.rubberBandCoefficient + 1e-9));
        expect(NiriSpring.inverseRubberBand(shown), closeTo(raw, 1e-6));
      }
      expect(NiriSpring.glide(0.0), closeTo(0.0, 1e-9));
      expect(NiriSpring.glide(0.5), closeTo(1.0, 1e-9));
      expect(NiriSpring.glide(1.0), closeTo(0.0, 1e-9));
    });

    test('v4.5 AppController.dataRevision stays unchanged on pure tab/module navigation', () async {
      SharedPreferences.setMockInitialValues({});
      final ctrl = AppController();
      await ctrl.init();

      final baseRev = ctrl.dataRevision;
      ctrl.setTab(1);
      ctrl.setWorkModule(3);
      ctrl.setTab(2);
      ctrl.setFinanceModule(2);
      expect(ctrl.dataRevision, baseRev);

      ctrl.setMonthlyInvestment(ctrl.state.month, 888.0);
      expect(ctrl.dataRevision, greaterThan(baseRev));
      ctrl.dispose();
    });

    testWidgets('v4.5 NiriViewportStrip keeps child State mounted across full swipe (zero remount)',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int mounts0 = 0;
      int mounts1 = 0;
      int activeIdx = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: NiriViewportStrip(
                index: activeIdx,
                onIndexChanged: (next) => setState(() => activeIdx = next),
                children: [
                  _MountCounter(onMount: () => mounts0++, label: 'P0'),
                  _MountCounter(onMount: () => mounts1++, label: 'P1'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(mounts0, 1);
      expect(mounts1, 1);

      await tester.fling(find.byType(NiriViewportStrip), const Offset(-200, 0), 800);
      await tester.pumpAndSettle();
      expect(activeIdx, 1);
      // ClipRRect never toggled widget types, so neither page was ever remounted
      expect(mounts0, 1);
      expect(mounts1, 1);
    });

    testWidgets('v4.5 EfHubShell preserves module State across drag-cancel & respects isActive',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int activeMod = 1;
      int moduleMounts = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.standard,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: EfHubShell(
                activeModule: activeMod,
                isActive: true,
                hubTitle: 'Hub',
                backLabel: 'BACK',
                modules: const [
                  EfHubModuleSpec(id: 1, code: '01', shortLabel: 'M1', fullTitle: 'Module 1'),
                ],
                onSelectModule: (m) => setState(() => activeMod = m),
                hubBody: const Center(child: Text('HUB_BODY')),
                moduleBuilder: (_) => _MountCounter(onMount: () => moduleMounts++, label: 'MOD_1'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(moduleMounts, 1);

      // Small rightward drag (< 35%) springs back without remounting the overlay child
      await tester.drag(find.text('MOD_1'), const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(activeMod, 1);
      expect(moduleMounts, 1);
    });

    testWidgets('v4.5 EfHubShell respects top status bar SafeArea on both hub and overlay',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.standard,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 800),
              padding: EdgeInsets.only(top: 44),
            ),
            child: Scaffold(
              body: EfHubShell(
                activeModule: 1,
                isActive: true,
                hubTitle: 'Work',
                backLabel: 'BACK',
                modules: const [
                  EfHubModuleSpec(id: 1, code: '01', shortLabel: 'Payroll', fullTitle: 'Payroll'),
                ],
                onSelectModule: (_) {},
                hubBody: const Align(
                  alignment: Alignment.topLeft,
                  child: Text('HUB_TOP'),
                ),
                moduleBuilder: (_) => const Align(
                  alignment: Alignment.topLeft,
                  child: Text('MOD_TOP'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both the hub header and overlay command bar + module content must sit below the 44px status bar
      expect(tester.getTopLeft(find.text('HUB_TOP')).dy, greaterThanOrEqualTo(44.0));
      expect(tester.getTopLeft(find.text('BACK')).dy, greaterThanOrEqualTo(44.0));
      expect(tester.getTopLeft(find.text('MOD_TOP')).dy, greaterThanOrEqualTo(88.0));
    });
  });
}

class _MountCounter extends StatefulWidget {
  final VoidCallback onMount;
  final String label;
  const _MountCounter({required this.onMount, required this.label});

  @override
  State<_MountCounter> createState() => _MountCounterState();
}

class _MountCounterState extends State<_MountCounter> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => Center(child: Text(widget.label));
}
