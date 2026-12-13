import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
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
      body: SeasideBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '薪资与统计',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                  InkWell(
                    onTap: () => c.setTab(3),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.ink, width: 1.3),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.tune, size: 14, color: AppColors.sea),
                          SizedBox(width: 4),
                          Text(
                            '东莞扣款设置',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              MonthNavigator(controller: c),
              const SizedBox(height: 12),
              _buildPayAndDeductionCard(c, summary),
              const SizedBox(height: 12),
              HoursDistributionCard(summary: summary),
              const SizedBox(height: 12),
              DailyHoursChartCard(summary: summary),
              const SizedBox(height: 12),
              CalendarCard(controller: c),
              const SizedBox(height: 12),
              WeatherCard(controller: c),
              const SizedBox(height: 10),
              Text(
                '按 ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/时 计加班；'
                '东莞社保/公积金口径参考 2026 现行标准，结果仅供估算参考。',
                style: const TextStyle(fontSize: 11, color: AppColors.inkSoft, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayAndDeductionCard(AppController c, Summary summary) {
    final t = summary.totals;
    final d = summary.deduction;
    final dedCfg = c.settings.deduction;

    return SeasideCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部实发 / 应发总览
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.enabled ? '本月预计到手实发' : '本月预估税前应发',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Pay.money(d.enabled ? summary.netPay : summary.totalGross),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: d.enabled ? AppColors.mint : AppColors.ink,
                      height: 1.05,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (d.enabled)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.paperTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        '税前应发',
                        style: TextStyle(fontSize: 10, color: AppColors.inkSoft),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Pay.money(summary.totalGross),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 10),
          // 收入构成
          _payRow('底薪（全月）', Pay.money(c.settings.baseSalary)),
          _payRow(
            '平日加班 ${Pay.durationText(t.workdayOtMinutes)}',
            Pay.money(t.workdayPay),
          ),
          _payRow(
            '周末加班 ${Pay.durationText(t.weekendMinutes)}',
            Pay.money(t.weekendPay),
          ),
          _payRow(
            '节假日 ${Pay.durationText(t.holidayMinutes)}',
            Pay.money(t.holidayPay),
          ),
          if (d.monthlyAllowance > 0)
            _payRow('月度固定补贴', '+${Pay.money(d.monthlyAllowance)}', isGain: true),
          if (t.leaveMinutes > 0)
            _payRow(
              '请假扣款 ${Pay.durationText(t.leaveMinutes)}',
              '-${Pay.money(t.leaveDeduction)}',
              isDeduct: true,
            ),
          const SizedBox(height: 4),
          _payRow('应发小计', Pay.money(summary.totalGross), isTotal: !d.enabled),

          // 东莞五险一金 + 个税明细区
          if (d.enabled) ...[
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.paperTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => setState(() => _deductionExpanded = !_deductionExpanded),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          const Icon(Icons.account_balance_outlined,
                              size: 16, color: AppColors.sea),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '东莞五险一金与个税（${dedCfg.baseMode.label}）',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            '-${Pay.money(d.totalDeductions)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.danger,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _deductionExpanded
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 18,
                            color: AppColors.inkSoft,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_deductionExpanded) ...[
                    const Divider(height: 1, color: AppColors.line),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                      child: Column(
                        children: [
                          if (dedCfg.enableSocialInsurance) ...[
                            _subDeductRow(
                              '养老保险 8%',
                              '基数 ${d.pensionBase.round()}',
                              '-${Pay.money(d.pension)}',
                            ),
                            _subDeductRow(
                              '医疗保险 ${(d.medicalRate * 100).toStringAsFixed(1)}%',
                              '${dedCfg.medicalPlan == DongguanMedicalPlan.singlePool ? '单建' : '统账'} · 基数 ${d.medicalBase.round()}',
                              '-${Pay.money(d.medical)}',
                            ),
                            _subDeductRow(
                              '失业保险 0.2%',
                              '基数 ${d.unemploymentBase.round()}',
                              '-${Pay.money(d.unemployment)}',
                            ),
                          ],
                          if (dedCfg.enableHousingFund) ...[
                            _subDeductRow(
                              '住房公积金 ${(d.housingFundRate * 100).round()}%',
                              '基数 ${d.housingFundBase.round()} · 双边入账 ${Pay.money(d.housingFundMonthlyCredit)}',
                              '-${Pay.money(d.housingFund)}',
                            ),
                          ],
                          if (dedCfg.enableIncomeTax)
                            _subDeductRow(
                              '个人所得税',
                              d.incomeTax > 0
                                  ? '应税 ${d.taxableIncome.round()} · 税率 ${(d.taxRate * 100).round()}%'
                                  : d.specialAdditionalDeduction > 0
                                      ? '免税（含专项附加扣除 ${d.specialAdditionalDeduction.round()}）'
                                      : '未达 5,000 起征点免税',
                              d.incomeTax > 0 ? '-${Pay.money(d.incomeTax)}' : '¥0.00',
                              muted: d.incomeTax == 0,
                            ),
                          if (d.otherDeduction > 0)
                            _subDeductRow(
                              '其他扣款',
                              '水电 / 食堂等固定扣款',
                              '-${Pay.money(d.otherDeduction)}',
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '预计到手实发',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  Pay.money(summary.netPay),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.mint,
                    fontFeatures: [FontFeature.tabularFigures()],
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
    String label,
    String value, {
    bool isDeduct = false,
    bool isGain = false,
    bool isTotal = false,
  }) {
    final valueColor = isDeduct
        ? AppColors.danger
        : isGain
            ? AppColors.mint
            : AppColors.ink;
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
              color: isDeduct ? AppColors.danger : AppColors.inkSoft,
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
    String title,
    String subtitle,
    String amount, {
    bool muted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: muted ? AppColors.inkSoft : AppColors.danger,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
