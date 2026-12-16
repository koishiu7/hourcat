import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';
import '../widgets/endfield_widgets.dart';
import '../widgets/calendar_card.dart';
import '../widgets/hours_chart_card.dart';
import 'annual_expense_page.dart';

class StatsPage extends StatefulWidget {
  final AppController controller;
  final bool embeddedPayrollOnly;
  const StatsPage({
    super.key,
    required this.controller,
    this.embeddedPayrollOnly = false,
  });

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  bool _deductionExpanded = true;

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = widget.controller;
    final month = c.state.month;
    final summary = Pay.summarize(
      c.records,
      month,
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );
    final s = c.settings;

    if (widget.embeddedPayrollOnly) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
        children: [
          EfMonthNavigator(controller: c),
          const SizedBox(height: 12),
          _buildPayAndDeductionPanel(pal, tr, c, summary),
          const SizedBox(height: 12),
          HoursDistributionCard(summary: summary),
          const SizedBox(height: 12),
          DailyHoursChartCard(summary: summary),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.subPanel,
              border: Border.all(color: pal.rule),
            ),
            child: Text(
              tr.t(
                'OT Rate: ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/h · For estimation only.',
                '加班口径：${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/时；五险一金与个税结果仅供估算参考。',
                '加班口徑：${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/時；五險一金與個稅結果僅供估算參考。',
              ),
              style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: pal.paper,
      body: EfStageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const EfTriStrip(height: 3),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: EfSectionHeader(
                        title: c.statsSubTab == 0
                            ? tr.statsTitle
                            : tr.t('Spending Insights', '账单收支报表', '帳單收支報表'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (c.statsSubTab == 0)
                      SizedBox(
                        width: 112,
                        child: EfChamferButton(
                          label: tr.dgDeductShortcut,
                          icon: Icons.tune_sharp,
                          style: EfActionStyle.secondary,
                          height: 36,
                          onTap: () => c.setTab(3),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: EfOptionGrid<int>(
                  columns: 2,
                  itemHeight: 36,
                  selected: c.statsSubTab,
                  options: [
                    (0, tr.t('Payroll & Hours', '工时薪资', '工時薪資')),
                    (1, tr.t('Spending Report', '账单报表', '帳單報表')),
                  ],
                  onSelected: (v) => c.setStatsSubTab(v),
                ),
              ),
              if (c.statsSubTab == 1)
                Expanded(
                  child: AnnualExpensePage(
                    controller: c,
                    embedded: true,
                    onSelectCategory: (cat) => c.openExpensesFiltered(category: cat),
                    onApplyJql: (q) => c.openExpensesFiltered(jql: q),
                  ),
                )
              else
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                    children: [
                      EfMonthNavigator(controller: c),
                    const SizedBox(height: 12),
                    _buildPayAndDeductionPanel(pal, tr, c, summary),
                    const SizedBox(height: 12),
                    HoursDistributionCard(summary: summary),
                    const SizedBox(height: 12),
                    DailyHoursChartCard(summary: summary),
                    const SizedBox(height: 12),
                    CalendarCard(controller: c),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: pal.subPanel,
                        border: Border.all(color: pal.rule),
                      ),
                      child: Text(
                        tr.t(
                          'OT Rate: ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/h · For estimation only.',
                          '加班口径：${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/时；五险一金与个税结果仅供估算参考。',
                          '加班口徑：${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/時；五險一金與個稅結果僅供估算參考。',
                        ),
                        style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayAndDeductionPanel(
    EndShiftColors pal,
    S tr,
    AppController c,
    Summary summary,
  ) {
    final t = summary.totals;
    final d = summary.deduction;
    final dedCfg = c.settings.deduction;
    final baseWord = tr.t('Base', '基数', '基數');

    final payRows = <(String label, String value, bool highlight, bool isDanger)>[
      (tr.baseSalaryRow, Pay.money(c.settings.baseSalary), false, false),
      (
        '${tr.weekdayOtRow} ${Pay.durationText(t.workdayOtMinutes)}',
        Pay.money(t.workdayPay),
        false,
        false,
      ),
      (
        '${tr.weekendOtRow} ${Pay.durationText(t.weekendMinutes)}',
        Pay.money(t.weekendPay),
        false,
        false,
      ),
      (
        '${tr.holidayOtRow} ${Pay.durationText(t.holidayMinutes)}',
        Pay.money(t.holidayPay),
        false,
        false,
      ),
      if (d.monthlyAllowance > 0)
        (tr.allowanceRow, '+${Pay.money(d.monthlyAllowance)}', false, false),
      if (t.leaveMinutes > 0)
        (
          '${tr.leaveDeductRow} ${Pay.durationText(t.leaveMinutes)}',
          '-${Pay.money(t.leaveDeduction)}',
          false,
          true,
        ),
      (tr.grossSubtotal, Pay.money(summary.totalGross), !d.enabled, false),
    ];

    final dedRows = <(String title, String sub, String amt, bool isDanger)>[
      if (dedCfg.enableSocialInsurance) ...[
        (
          tr.pensionLabel,
          '$baseWord ${d.pensionBase.round()}',
          '-${Pay.money(d.pension)}',
          true,
        ),
        (
          '${tr.medicalLabel} ${(d.medicalRate * 100).toStringAsFixed(1)}%',
          '${tr.medicalPlanLabel(dedCfg.medicalPlan)} · $baseWord ${d.medicalBase.round()}',
          '-${Pay.money(d.medical)}',
          true,
        ),
        (
          tr.unempLabel,
          '$baseWord ${d.unemploymentBase.round()}',
          '-${Pay.money(d.unemployment)}',
          true,
        ),
      ],
      if (dedCfg.enableHousingFund)
        (
          '${tr.housingFundLabel} ${(d.housingFundRate * 100).round()}%',
          tr.t(
            'Base ${d.housingFundBase.round()} · Credit ${Pay.money(d.housingFundMonthlyCredit)}',
            '基数 ${d.housingFundBase.round()} · 双边入账 ${Pay.money(d.housingFundMonthlyCredit)}',
            '基數 ${d.housingFundBase.round()} · 雙邊入帳 ${Pay.money(d.housingFundMonthlyCredit)}',
          ),
          '-${Pay.money(d.housingFund)}',
          true,
        ),
      if (dedCfg.enableIncomeTax)
        (
          tr.incomeTaxLabel,
          d.incomeTax > 0
              ? tr.t(
                  'Taxable ${d.taxableIncome.round()} · Rate ${(d.taxRate * 100).round()}%',
                  '应税 ${d.taxableIncome.round()} · 税率 ${(d.taxRate * 100).round()}%',
                  '應稅 ${d.taxableIncome.round()} · 稅率 ${(d.taxRate * 100).round()}%',
                )
              : d.specialAdditionalDeduction > 0
                  ? tr.t(
                      'Tax-free (special ${d.specialAdditionalDeduction.round()})',
                      '免税（含专项附加扣除 ${d.specialAdditionalDeduction.round()}）',
                      '免稅（含專項附加扣除 ${d.specialAdditionalDeduction.round()}）',
                    )
                  : tr.t(
                      'Below 5,000 threshold',
                      '未达 5,000 起征点免税',
                      '未達 5,000 起徵點免稅',
                    ),
          d.incomeTax > 0 ? '-${Pay.money(d.incomeTax)}' : '¥0.00',
          d.incomeTax > 0,
        ),
      if (d.otherDeduction > 0)
        (
          tr.otherDeductLabel,
          tr.otherDeductSub,
          '-${Pay.money(d.otherDeduction)}',
          true,
        ),
    ];

    return EfBox(
      showTopAccent: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.enabled ? tr.netPayHero : tr.grossPayHero,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: pal.ink2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        color: pal.signal,
                        child: Text(
                          Pay.money(d.enabled ? summary.netPay : summary.totalGross),
                          style: EfMono.num(
                            32,
                            weight: FontWeight.w900,
                            color: pal.onSignal,
                            height: 1.05,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (d.enabled) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: pal.subPanel,
                    border: Border.all(color: pal.rule),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        tr.grossBadge,
                        style: TextStyle(fontSize: 10, color: pal.ink2),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Pay.money(summary.totalGross),
                        style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          for (int i = 0; i < payRows.length; i++)
            EfIndexedRow(
              index: i + 1,
              label: payRows[i].$1,
              value: payRows[i].$2,
              highlight: payRows[i].$3,
              isDanger: payRows[i].$4,
            ),
          if (d.enabled) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: pal.subPanel,
                border: Border.all(color: pal.rule),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        setState(() => _deductionExpanded = !_deductionExpanded),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_outlined,
                            size: 15,
                            color: pal.ink,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${tr.dgDeductTitle} (${tr.baseModeLabel(dedCfg.baseMode)})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: pal.ink,
                              ),
                            ),
                          ),
                          Text(
                            '-${Pay.money(d.totalDeductions)}',
                            style: EfMono.num(
                              13,
                              weight: FontWeight.w800,
                              color: pal.danger,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _deductionExpanded
                                ? Icons.keyboard_arrow_up_sharp
                                : Icons.keyboard_arrow_down_sharp,
                            size: 18,
                            color: pal.ink2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_deductionExpanded)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Column(
                        children: [
                          for (int i = 0; i < dedRows.length; i++)
                            EfIndexedRow(
                              index: i + 1,
                              label: dedRows[i].$1,
                              subtitle: dedRows[i].$2,
                              value: dedRows[i].$3,
                              isDanger: dedRows[i].$4,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: pal.subPanel,
                border: Border.all(color: pal.ink, width: 1.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tr.netPayTotal,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: pal.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Pay.money(summary.netPay),
                    style: EfMono.num(18, weight: FontWeight.w900, color: pal.ink),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
