import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/tokens.dart';
import '../logic/expense.dart';
import '../logic/expense_jql.dart';
import '../logic/i18n.dart';
import '../logic/pay.dart';
import '../theme.dart';
import '../widgets/endfield_widgets.dart';

/// PayPal / Google Pay Activity 风格的年度开支洞察页面（EndShift 终末地瑞士工业美学）
class AnnualExpensePage extends StatefulWidget {
  final AppController controller;
  final ValueChanged<String>? onApplyJql;

  const AnnualExpensePage({
    super.key,
    required this.controller,
    this.onApplyJql,
  });

  @override
  State<AnnualExpensePage> createState() => _AnnualExpensePageState();
}

class _AnnualExpensePageState extends State<AnnualExpensePage> {
  late int _year;
  int? _selectedMonth; // 1..12

  @override
  void initState() {
    super.initState();
    final years = _availableYears();
    _year = years.isNotEmpty ? years.first : DateTime.now().year;
  }

  List<int> _availableYears() {
    final set = <int>{};
    for (final e in widget.controller.expenses) {
      if (e.date.length >= 4) {
        final y = int.tryParse(e.date.substring(0, 4));
        if (y != null) set.add(y);
      }
    }
    if (set.isEmpty) set.add(DateTime.now().year);
    final list = set.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final years = _availableYears();
    final yearPrefix = '$_year-';

    final yearExpenses = widget.controller.expenses
        .where((e) =>
            e.date.startsWith(yearPrefix) &&
            e.status != ExpenseStatus.refunded &&
            e.amount > 0)
        .toList();

    final totalSpend = yearExpenses.fold<double>(0.0, (s, e) => s + e.amount);
    final monthTotals = List<double>.filled(12, 0.0);
    final monthCounts = List<int>.filled(12, 0);
    final catTotals = <ExpenseCategory, double>{};
    final catCounts = <ExpenseCategory, int>{};
    final merchantTotals = <String, double>{};
    final merchantCounts = <String, int>{};

    for (final e in yearExpenses) {
      final m = e.date.length >= 7 ? int.tryParse(e.date.substring(5, 7)) : null;
      if (m != null && m >= 1 && m <= 12) {
        monthTotals[m - 1] += e.amount;
        monthCounts[m - 1] += 1;
      }
      final cat = e.effectiveCategory;
      catTotals[cat] = (catTotals[cat] ?? 0.0) + e.amount;
      catCounts[cat] = (catCounts[cat] ?? 0) + 1;

      final merchant = e.counterparty.isNotEmpty ? e.counterparty : e.title;
      if (merchant.isNotEmpty) {
        merchantTotals[merchant] = (merchantTotals[merchant] ?? 0.0) + e.amount;
        merchantCounts[merchant] = (merchantCounts[merchant] ?? 0) + 1;
      }
    }

    final activeMonths = monthCounts.where((c) => c > 0).length;
    final monthlyAvg = activeMonths > 0 ? totalSpend / activeMonths : 0.0;

    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCat = sortedCats.isNotEmpty ? sortedCats.first.key : null;

    final sortedMerchants = merchantTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topSingle = List<ExpenseRecord>.from(yearExpenses)
      ..sort((a, b) => b.amountCents.compareTo(a.amountCents));

    final maxMonthVal = monthTotals.fold<double>(0.0, math.max);

    return Scaffold(
      backgroundColor: pal.paper,
      body: EfStageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const EfTriStrip(height: 3),
              // Top bar with Back button + Year selector
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 16, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: pal.panel,
                          border: Border.all(color: pal.rule),
                        ),
                        child: Icon(Icons.arrow_back_sharp, size: 18, color: pal.ink),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.t('Annual Spending Report', '年度开支报告', '年度開支報告'),
                            style: EfType.ui(17, weight: 800, color: pal.ink),
                          ),
                          Text(
                            tr.t(
                              'PayPal-style Activity & Category Breakdown',
                              '年度趋势 · 十大分类占比 · 高频商户榜单',
                              '年度趨勢 · 十大分類佔比 · 高頻商戶榜單',
                            ),
                            style: TextStyle(fontSize: 10.5, color: pal.ink2),
                          ),
                        ],
                      ),
                    ),
                    _buildYearSwitcher(pal, years),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    // 1. Hero Annual Total Card
                    _buildHeroCard(
                      pal,
                      tr,
                      totalSpend: totalSpend,
                      monthlyAvg: monthlyAvg,
                      txCount: yearExpenses.length,
                      activeMonths: activeMonths,
                      topCat: topCat,
                    ),
                    const SizedBox(height: 12),

                    // 2. 12-Month Bar Chart (Interactive)
                    _buildMonthlyChartCard(
                      pal,
                      tr,
                      monthTotals,
                      monthCounts,
                      maxMonthVal,
                    ),
                    const SizedBox(height: 12),

                    // 3. Category Breakdown (PayPal / Google Pay Activity style)
                    _buildCategoryBreakdownCard(
                      context,
                      pal,
                      tr,
                      sortedCats,
                      catCounts,
                      totalSpend,
                    ),
                    const SizedBox(height: 12),

                    // 4. Top Merchants
                    if (sortedMerchants.isNotEmpty) ...[
                      _buildTopMerchantsCard(
                        context,
                        pal,
                        tr,
                        sortedMerchants.take(6).toList(),
                        merchantCounts,
                        totalSpend,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 5. Top Single Purchases
                    if (topSingle.isNotEmpty)
                      _buildTopPurchasesCard(
                        pal,
                        tr,
                        topSingle.take(5).toList(),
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

  Widget _buildYearSwitcher(EndShiftColors pal, List<int> years) {
    final idx = years.indexOf(_year);
    final canPrev = idx >= 0 && idx < years.length - 1;
    final canNext = idx > 0;
    return Container(
      decoration: BoxDecoration(
        color: pal.panel,
        border: Border.all(color: pal.rule),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canPrev
                ? () => setState(() {
                      _year = years[idx + 1];
                      _selectedMonth = null;
                    })
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              child: Icon(
                Icons.chevron_left_sharp,
                size: 16,
                color: canPrev ? pal.ink : pal.rule,
              ),
            ),
          ),
          Text(
            '$_year',
            style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canNext
                ? () => setState(() {
                      _year = years[idx - 1];
                      _selectedMonth = null;
                    })
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
              child: Icon(
                Icons.chevron_right_sharp,
                size: 16,
                color: canNext ? pal.ink : pal.rule,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(
    EndShiftColors pal,
    S tr, {
    required double totalSpend,
    required double monthlyAvg,
    required int txCount,
    required int activeMonths,
    required ExpenseCategory? topCat,
  }) {
    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.t('$_year Total Spend', '$_year 年累计净开支', '$_year 年累計淨開支'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: pal.ink2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (topCat != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  color: Color(topCat.colorHex).withValues(alpha: 0.16),
                  child: Text(
                    tr.t(
                      'Top: ${topCat.enLabel}',
                      '最大项 · ${topCat.zhShort}',
                      '最大項 · ${topCat.zhShort}',
                    ),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(topCat.colorHex),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            color: pal.signal,
            child: Text(
              Pay.money(totalSpend),
              style: EfMono.num(30, weight: FontWeight.w900, color: pal.onSignal),
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: pal.rule),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _kpiCell(
                  pal,
                  tr.t('Monthly Avg', '月均开支', '月均開支'),
                  Pay.money(monthlyAvg),
                ),
              ),
              Container(width: 1, height: 28, color: pal.rule),
              Expanded(
                child: _kpiCell(
                  pal,
                  tr.t('Transactions', '有效账单', '有效帳單'),
                  tr.en ? '$txCount' : '$txCount 笔',
                ),
              ),
              Container(width: 1, height: 28, color: pal.rule),
              Expanded(
                child: _kpiCell(
                  pal,
                  tr.t('Active Months', '有账月份', '有帳月份'),
                  tr.en ? '$activeMonths/12' : '$activeMonths 个月',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiCell(EndShiftColors pal, String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: pal.ink2, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyChartCard(
    EndShiftColors pal,
    S tr,
    List<double> monthTotals,
    List<int> monthCounts,
    double maxVal,
  ) {
    final sel = _selectedMonth;
    final selText = sel != null
        ? tr.t(
            'Month $sel: ${Pay.money(monthTotals[sel - 1])} (${monthCounts[sel - 1]} tx)',
            '$sel 月：${Pay.money(monthTotals[sel - 1])} · ${monthCounts[sel - 1]} 笔',
            '$sel 月：${Pay.money(monthTotals[sel - 1])} · ${monthCounts[sel - 1]} 筆',
          )
        : tr.t('Tap any bar for details', '点击柱条查看单月明细', '點擊柱條查看單月明細');

    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(
            title: tr.t('12-Month Trend', '12 个月开支趋势', '12 個月開支趨勢'),
          ),
          const SizedBox(height: 4),
          Text(
            selText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EfMono.num(10.5, weight: FontWeight.w700, color: pal.ink2),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 126,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(12, (idx) {
                final m = idx + 1;
                final val = monthTotals[idx];
                final frac = maxVal > 0 ? (val / maxVal).clamp(0.0, 1.0) : 0.0;
                final isSel = _selectedMonth == m;
                final isPeak = maxVal > 0 && (val - maxVal).abs() < 0.01;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() {
                      _selectedMonth = isSel ? null : m;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (val > 0 && (isSel || isPeak))
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                val >= 1000
                                    ? '${(val / 1000).toStringAsFixed(1)}k'
                                    : val.round().toString(),
                                style: EfMono.num(
                                  9,
                                  weight: FontWeight.w800,
                                  color: pal.ink,
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 12),
                          const SizedBox(height: 3),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: val > 0 ? math.max(0.08, frac) : 0.03,
                                widthFactor: 1.0,
                                child: Container(
                                  color: isSel
                                      ? pal.signal
                                      : isPeak
                                          ? pal.ink
                                          : val > 0
                                              ? pal.ink.withValues(alpha: 0.42)
                                              : pal.rule,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$m',
                            style: EfMono.num(
                              9.5,
                              weight: isSel ? FontWeight.w900 : FontWeight.w600,
                              color: isSel ? pal.ink : pal.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdownCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    List<MapEntry<ExpenseCategory, double>> sortedCats,
    Map<ExpenseCategory, int> catCounts,
    double totalSpend,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(
            title: tr.t('Category Breakdown', '消费分类占比', '消費分類佔比'),
          ),
          const SizedBox(height: 3),
          Text(
            tr.t('Tap any category to filter via JQL', '点击任意分类即可按 JQL 筛选账单', '點擊任意分類即可按 JQL 篩選帳單'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: pal.ink2),
          ),
          const SizedBox(height: 10),
          if (sortedCats.isEmpty)
            Text(
              tr.t('No spending data for $_year.', '$_year 年暂无开支记录。', '$_year 年暫無開支記錄。'),
              style: TextStyle(fontSize: 12, color: pal.ink2),
            )
          else
            for (int i = 0; i < sortedCats.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _buildCategoryRow(
                context,
                pal,
                tr,
                sortedCats[i].key,
                sortedCats[i].value,
                catCounts[sortedCats[i].key] ?? 0,
                totalSpend,
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    ExpenseCategory cat,
    double amount,
    int count,
    double totalSpend,
  ) {
    final pct = totalSpend > 0 ? (amount / totalSpend) : 0.0;
    final catColor = Color(cat.colorHex);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (widget.onApplyJql != null) {
          final q = '${ExpenseJql.buildCategoryQuery(cat)} AND date >= "$_year-01-01" AND date <= "$_year-12-31"';
          widget.onApplyJql!(q);
          Navigator.of(context).pop();
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, color: catColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  tr.en ? cat.enLabel : cat.zhLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pal.ink,
                  ),
                ),
              ),
              Text(
                tr.en ? '$count tx · ' : '$count 笔 · ',
                style: TextStyle(fontSize: 10.5, color: pal.ink2),
              ),
              Text(
                '${(pct * 100).toStringAsFixed(1)}%',
                style: EfMono.num(11, weight: FontWeight.w700, color: pal.ink2),
              ),
              const SizedBox(width: 8),
              Text(
                Pay.money(amount),
                style: EfMono.num(12.5, weight: FontWeight.w800, color: pal.ink),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Container(
            height: 5,
            width: double.infinity,
            color: pal.subPanel,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: pct.clamp(0.02, 1.0),
              child: Container(color: catColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMerchantsCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    List<MapEntry<String, double>> topMerchants,
    Map<String, int> merchantCounts,
    double totalSpend,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(
            title: tr.t('Top Merchants', '年度消费最多商户', '年度消費最多商戶'),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < topMerchants.length; i++) ...[
            if (i > 0) Container(height: 1, color: pal.rule),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (widget.onApplyJql != null) {
                  widget.onApplyJql!(ExpenseJql.buildMerchantQuery(topMerchants[i].key));
                  Navigator.of(context).pop();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '0${i + 1}',
                        style: EfMono.num(
                          11,
                          weight: FontWeight.w800,
                          color: i == 0 ? pal.ink : pal.ink2,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        topMerchants[i].key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: pal.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr.en
                          ? '${merchantCounts[topMerchants[i].key] ?? 0}x'
                          : '${merchantCounts[topMerchants[i].key] ?? 0} 笔',
                      style: TextStyle(fontSize: 10.5, color: pal.ink2),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      Pay.money(topMerchants[i].value),
                      style: EfMono.num(12.5, weight: FontWeight.w800, color: pal.ink),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTopPurchasesCard(
    EndShiftColors pal,
    S tr,
    List<ExpenseRecord> topSingle,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(
            title: tr.t('Largest Single Purchases', '年度单笔最高开支', '年度單筆最高開支'),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < topSingle.length; i++) ...[
            if (i > 0) Container(height: 1, color: pal.rule),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 22,
                    color: Color(topSingle[i].effectiveCategory.colorHex),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topSingle[i].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: pal.ink,
                          ),
                        ),
                        Text(
                          '${topSingle[i].date} · ${tr.en ? topSingle[i].effectiveCategory.enLabel : topSingle[i].effectiveCategory.zhShort}',
                          style: TextStyle(fontSize: 10, color: pal.ink2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Pay.money(topSingle[i].amount),
                    style: EfMono.num(13, weight: FontWeight.w800, color: pal.ink),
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
