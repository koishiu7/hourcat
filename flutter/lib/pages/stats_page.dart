import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';
import '../widgets/seaside_widgets.dart';
import '../widgets/calendar_card.dart';
import '../widgets/weather_card.dart';
import '../widgets/hours_chart_card.dart';

class StatsPage extends StatefulWidget {
  final AppController controller;
  const StatsPage({super.key, required this.controller});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  bool _deductionExpanded = true;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassStageBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PAYROLL & ANALYTICS',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: p.inkSoft,
                        ),
                      ),
                      Text(
                        tr.statsTitle,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => c.setTab(3),
                    child: GlassCard(
                      radius: 999,
                      blur: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.tune_rounded, size: 14, color: p.primary),
                          const SizedBox(width: 5),
                          Text(
                            tr.dgDeductShortcut,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              MonthNavigator(controller: c),
              const SizedBox(height: 12),
              _buildPayAndDeductionCard(p, tr, c, summary),
              const SizedBox(height: 12),
              HoursDistributionCard(summary: summary),
              const SizedBox(height: 12),
              DailyHoursChartCard(summary: summary),
              const SizedBox(height: 12),
              CalendarCard(controller: c),
              const SizedBox(height: 12),
              WeatherCard(controller: c),
              const SizedBox(height: 12),
              Text(
                tr.en
                    ? 'OT rate: ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/h · Dongguan 2026 standards for estimation only.'
                    : '按 ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/时 计加班；东莞五险一金口径参考 2026 现行标准，结果仅供估算参考。',
                style: TextStyle(fontSize: 11, color: p.inkSoft, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayAndDeductionCard(
    GlassPalette p,
    S tr,
    AppController c,
    Summary summary,
  ) {
    final t = summary.totals;
    final d = summary.deduction;
    final dedCfg = c.settings.deduction;

    return GlassCard(
      radius: 26,
      blur: 20,
      padding: const EdgeInsets.all(18),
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
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        Pay.money(d.enabled ? summary.netPay : summary.totalGross),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: d.enabled ? p.mintAccent : p.ink,
                          height: 1.0,
                          letterSpacing: -0.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (d.enabled) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.glassSubFill,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.glassBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(tr.grossBadge, style: TextStyle(fontSize: 10, color: p.inkSoft)),
                      const SizedBox(height: 2),
                      Text(
                        Pay.money(summary.totalGross),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: p.divider),
          const SizedBox(height: 10),
          _payRow(p, tr.baseSalaryRow, Pay.money(c.settings.baseSalary)),
          _payRow(p, '${tr.weekdayOtRow} ${Pay.durationText(t.workdayOtMinutes)}', Pay.money(t.workdayPay)),
          _payRow(p, '${tr.weekendOtRow} ${Pay.durationText(t.weekendMinutes)}', Pay.money(t.weekendPay)),
          _payRow(p, '${tr.holidayOtRow} ${Pay.durationText(t.holidayMinutes)}', Pay.money(t.holidayPay)),
          if (d.monthlyAllowance > 0)
            _payRow(p, tr.allowanceRow, '+${Pay.money(d.monthlyAllowance)}', isGain: true),
          if (t.leaveMinutes > 0)
            _payRow(
              p,
              '${tr.leaveDeductRow} ${Pay.durationText(t.leaveMinutes)}',
              '-${Pay.money(t.leaveDeduction)}',
              isDeduct: true,
            ),
          const SizedBox(height: 4),
          _payRow(p, tr.grossSubtotal, Pay.money(summary.totalGross), isTotal: !d.enabled),

          if (d.enabled) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: p.glassSubFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.glassBorder),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _deductionExpanded = !_deductionExpanded),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      child: Row(
                        children: [
                          Icon(Icons.account_balance_outlined, size: 16, color: p.primary),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${tr.dgDeductTitle} (${tr.baseModeLabel(dedCfg.baseMode)})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: p.ink,
                              ),
                            ),
                          ),
                          Text(
                            '-${Pay.money(d.totalDeductions)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: p.dangerAccent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _deductionExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: p.inkSoft,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_deductionExpanded) ...[
                    Divider(height: 1, color: p.divider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(13, 8, 13, 12),
                      child: Column(
                        children: [
                          if (dedCfg.enableSocialInsurance) ...[
                            _subDeductRow(
                              p,
                              tr.pensionLabel,
                              '${tr.en ? 'Base' : '基数'} ${d.pensionBase.round()}',
                              '-${Pay.money(d.pension)}',
                            ),
                            _subDeductRow(
                              p,
                              '${tr.medicalLabel} ${(d.medicalRate * 100).toStringAsFixed(1)}%',
                              '${tr.medicalPlanLabel(dedCfg.medicalPlan)} · ${tr.en ? 'Base' : '基数'} ${d.medicalBase.round()}',
                              '-${Pay.money(d.medical)}',
                            ),
                            _subDeductRow(
                              p,
                              tr.unempLabel,
                              '${tr.en ? 'Base' : '基数'} ${d.unemploymentBase.round()}',
                              '-${Pay.money(d.unemployment)}',
                            ),
                          ],
                          if (dedCfg.enableHousingFund)
                            _subDeductRow(
                              p,
                              '${tr.housingFundLabel} ${(d.housingFundRate * 100).round()}%',
                              tr.en
                                  ? 'Base ${d.housingFundBase.round()} · Total credit ${Pay.money(d.housingFundMonthlyCredit)}'
                                  : '基数 ${d.housingFundBase.round()} · 双边入账 ${Pay.money(d.housingFundMonthlyCredit)}',
                              '-${Pay.money(d.housingFund)}',
                            ),
                          if (dedCfg.enableIncomeTax)
                            _subDeductRow(
                              p,
                              tr.incomeTaxLabel,
                              d.incomeTax > 0
                                  ? (tr.en
                                      ? 'Taxable ${d.taxableIncome.round()} · Rate ${(d.taxRate * 100).round()}%'
                                      : '应税 ${d.taxableIncome.round()} · 税率 ${(d.taxRate * 100).round()}%')
                                  : d.specialAdditionalDeduction > 0
                                      ? (tr.en
                                          ? 'Tax-free (incl. special deduct ${d.specialAdditionalDeduction.round()})'
                                          : '免税（含专项附加扣除 ${d.specialAdditionalDeduction.round()}）')
                                      : (tr.en
                                          ? 'Below 5,000 threshold (tax-free)'
                                          : '未达 5,000 起征点免税'),
                              d.incomeTax > 0 ? '-${Pay.money(d.incomeTax)}' : '¥0.00',
                              muted: d.incomeTax == 0,
                            ),
                          if (d.otherDeduction > 0)
                            _subDeductRow(
                              p,
                              tr.otherDeductLabel,
                              tr.otherDeductSub,
                              '-${Pay.money(d.otherDeduction)}',
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.netPayTotal,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: p.ink,
                  ),
                ),
                Text(
                  Pay.money(summary.netPay),
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: p.mintAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _payRow(
    GlassPalette p,
    String label,
    String value, {
    bool isDeduct = false,
    bool isGain = false,
    bool isTotal = false,
  }) {
    final valueColor = isDeduct
        ? p.dangerAccent
        : isGain
            ? p.mintAccent
            : p.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 14 : 13,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
              color: isDeduct ? p.dangerAccent : p.inkSoft,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w700,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subDeductRow(
    GlassPalette p,
    String title,
    String subtitle,
    String amount, {
    bool muted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10.5, color: p.inkSoft),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: muted ? p.inkSoft : p.dangerAccent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
