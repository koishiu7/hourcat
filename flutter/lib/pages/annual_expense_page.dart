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
import '../widgets/expense_category_badge.dart';

enum ExpenseReportPeriod { week, month, year }

/// EndShift v3.7 · 周/月/年多维账单洞察报告（终末地瑞士工业风 + 环形图 + 专属分类图标）
class AnnualExpensePage extends StatefulWidget {
  final AppController controller;
  final ValueChanged<String>? onApplyJql;
  final ValueChanged<ExpenseCategory>? onSelectCategory;
  final ExpenseReportPeriod initialPeriod;
  final bool embedded;

  const AnnualExpensePage({
    super.key,
    required this.controller,
    this.onApplyJql,
    this.onSelectCategory,
    this.initialPeriod = ExpenseReportPeriod.year,
    this.embedded = false,
  });

  @override
  State<AnnualExpensePage> createState() => _AnnualExpensePageState();
}

class _AnnualExpensePageState extends State<AnnualExpensePage> {
  late ExpenseReportPeriod _period;
  late int _year;
  late int _month;
  late DateTime _weekStart; // Monday of current selected week
  int? _selectedBarIndex;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _period = widget.initialPeriod;
    // 默认严格锁定当前自然年（如 2026），绝不因误导入未来日期账单而跳到 2027
    _year = now.year;
    _month = now.month;
    final today = DateTime(now.year, now.month, now.day);
    _weekStart = today.subtract(Duration(days: today.weekday - 1));
  }

  List<int> _availableYears() {
    final nowYear = DateTime.now().year;
    final set = <int>{nowYear};
    for (final e in widget.controller.expenses) {
      if (e.date.length >= 4) {
        final y = int.tryParse(e.date.substring(0, 4));
        if (y != null && y >= 2000 && y <= nowYear + 1) set.add(y);
      }
    }
    final list = set.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<ExpenseRecord> _filterPeriodExpenses() {
    final all = widget.controller.expenses
        .where((e) => e.status != ExpenseStatus.refunded && e.amount > 0);
    switch (_period) {
      case ExpenseReportPeriod.year:
        final prefix = '$_year-';
        return all.where((e) => e.date.startsWith(prefix)).toList();
      case ExpenseReportPeriod.month:
        final prefix = '$_year-${_month.toString().padLeft(2, '0')}-';
        return all.where((e) => e.date.startsWith(prefix)).toList();
      case ExpenseReportPeriod.week:
        final startKey = _dateStr(_weekStart);
        final endKey = _dateStr(_weekStart.add(const Duration(days: 6)));
        return all
            .where((e) => e.date.compareTo(startKey) >= 0 && e.date.compareTo(endKey) <= 0)
            .toList();
    }
  }

  void _stepPeriod(int delta, List<int> years) {
    setState(() {
      _selectedBarIndex = null;
      switch (_period) {
        case ExpenseReportPeriod.year:
          final idx = years.indexOf(_year);
          if (delta < 0) {
            if (idx >= 0 && idx < years.length - 1) {
              _year = years[idx + 1];
            } else {
              _year -= 1;
            }
          } else {
            if (idx > 0) {
              _year = years[idx - 1];
            } else if (_year < DateTime.now().year) {
              _year += 1;
            }
          }
          break;
        case ExpenseReportPeriod.month:
          final dt = DateTime(_year, _month + delta, 1);
          _year = dt.year;
          _month = dt.month;
          break;
        case ExpenseReportPeriod.week:
          _weekStart = _weekStart.add(Duration(days: 7 * delta));
          break;
      }
    });
  }

  String _periodLabel(S tr) {
    switch (_period) {
      case ExpenseReportPeriod.year:
        return tr.en ? '$_year' : '$_year 年';
      case ExpenseReportPeriod.month:
        return tr.en
            ? '$_year-${_month.toString().padLeft(2, '0')}'
            : '$_year 年 $_month 月';
      case ExpenseReportPeriod.week:
        final end = _weekStart.add(const Duration(days: 6));
        final s = '${_weekStart.month}.${_weekStart.day.toString().padLeft(2, '0')}';
        final e = '${end.month}.${end.day.toString().padLeft(2, '0')}';
        return '$s – $e';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final years = _availableYears();

    final periodExpenses = _filterPeriodExpenses();
    final totalSpend = periodExpenses.fold<double>(0.0, (s, e) => s + e.amount);

    final catTotals = <ExpenseCategory, double>{};
    final catCounts = <ExpenseCategory, int>{};
    final merchantTotals = <String, double>{};
    final merchantCounts = <String, int>{};
    final merchantCat = <String, ExpenseCategory>{};

    final monthTotals = List<double>.filled(12, 0.0);
    final monthCounts = List<int>.filled(12, 0);
    final weekDayTotals = List<double>.filled(7, 0.0);
    final weekDayCounts = List<int>.filled(7, 0);

    for (final e in periodExpenses) {
      final cat = e.effectiveCategory;
      catTotals[cat] = (catTotals[cat] ?? 0.0) + e.amount;
      catCounts[cat] = (catCounts[cat] ?? 0) + 1;

      final merchant = e.counterparty.isNotEmpty ? e.counterparty : e.title;
      if (merchant.isNotEmpty) {
        merchantTotals[merchant] = (merchantTotals[merchant] ?? 0.0) + e.amount;
        merchantCounts[merchant] = (merchantCounts[merchant] ?? 0) + 1;
        merchantCat.putIfAbsent(merchant, () => cat);
      }

      if (_period == ExpenseReportPeriod.year && e.date.length >= 7) {
        final m = int.tryParse(e.date.substring(5, 7));
        if (m != null && m >= 1 && m <= 12) {
          monthTotals[m - 1] += e.amount;
          monthCounts[m - 1] += 1;
        }
      } else if (_period == ExpenseReportPeriod.week) {
        final dt = DateTime.tryParse(e.date);
        if (dt != null) {
          final diff = dt.difference(_weekStart).inDays;
          if (diff >= 0 && diff < 7) {
            weekDayTotals[diff] += e.amount;
            weekDayCounts[diff] += 1;
          }
        }
      }
    }

    final activeMonths = monthCounts.where((c) => c > 0).length;
    final avgValue = _period == ExpenseReportPeriod.year
        ? (activeMonths > 0 ? totalSpend / activeMonths : 0.0)
        : _period == ExpenseReportPeriod.month
            ? totalSpend / DateTime(_year, _month + 1, 0).day
            : totalSpend / 7.0;

    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCat = sortedCats.isNotEmpty ? sortedCats.first.key : null;

    final sortedMerchants = merchantTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topSingle = List<ExpenseRecord>.from(periodExpenses)
      ..sort((a, b) => b.amountCents.compareTo(a.amountCents));

    final donutSlices = [
      for (final entry in sortedCats)
        ExpenseDonutSlice(
          category: entry.key,
          amount: entry.value,
          color: Color(entry.key.colorHex),
        ),
    ];

    final contentColumn = Column(
      children: [
        if (!widget.embedded) ...[
          const EfTriStrip(height: 3),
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
                        tr.t('Spending Insights', '账单收支报表', '帳單收支報表'),
                        style: EfType.ui(17, weight: 800, color: pal.ink),
                      ),
                      Text(
                        tr.t(
                          'Category Donut · Trend · Top Merchants',
                          '分类环形占比 · 周期趋势 · 消费排行',
                          '分類環形佔比 · 週期趨勢 · 消費排行',
                        ),
                        style: TextStyle(fontSize: 10.5, color: pal.ink2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
              // Period Switcher: 周 / 月 / 年
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: EfOptionGrid<ExpenseReportPeriod>(
                  columns: 3,
                  itemHeight: 34,
                  selected: _period,
                  options: [
                    (ExpenseReportPeriod.week, tr.t('Week', '周', '週')),
                    (ExpenseReportPeriod.month, tr.t('Month', '月', '月')),
                    (ExpenseReportPeriod.year, tr.t('Year', '年', '年')),
                  ],
                  onSelected: (p) => setState(() {
                    _period = p;
                    _selectedBarIndex = null;
                  }),
                ),
              ),
              // Period Navigator (< 2026 年 >)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: pal.panel,
                    border: Border.all(color: pal.rule),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _stepPeriod(-1, years),
                        child: SizedBox(
                          width: 44,
                          height: 36,
                          child: Icon(Icons.chevron_left_sharp, size: 18, color: pal.ink),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _periodLabel(tr),
                            style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
                          ),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _stepPeriod(1, years),
                        child: SizedBox(
                          width: 44,
                          height: 36,
                          child: Icon(Icons.chevron_right_sharp, size: 18, color: pal.ink),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    // 1. Donut Chart + Summary KPIs
                    _buildDonutOverviewCard(
                      pal,
                      tr,
                      slices: donutSlices,
                      totalSpend: totalSpend,
                      avgValue: avgValue,
                      txCount: periodExpenses.length,
                      topCat: topCat,
                    ),
                    const SizedBox(height: 12),

                    // 2. Category Breakdown Ranking (Distinct Icons + Colors)
                    _buildCategoryBreakdownCard(
                      context,
                      pal,
                      tr,
                      sortedCats,
                      catCounts,
                      totalSpend,
                    ),
                    const SizedBox(height: 12),

                    // 3. Trend Bar Chart (12-Month in Year mode, 7-Day in Week mode)
                    if (_period == ExpenseReportPeriod.year) ...[
                      _buildBarTrendCard(
                        pal,
                        tr,
                        title: tr.t('12-Month Trend', '12 个月开支趋势', '12 個月開支趨勢'),
                        labels: const ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12'],
                        values: monthTotals,
                        counts: monthCounts,
                        unitPrefix: (i) => tr.en ? 'Month ${i + 1}' : '${i + 1} 月',
                      ),
                      const SizedBox(height: 12),
                    ] else if (_period == ExpenseReportPeriod.week) ...[
                      _buildBarTrendCard(
                        pal,
                        tr,
                        title: tr.t('Daily Trend', '本周每日开支', '本週每日開支'),
                        labels: tr.en
                            ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                            : const ['一', '二', '三', '四', '五', '六', '日'],
                        values: weekDayTotals,
                        counts: weekDayCounts,
                        unitPrefix: (i) {
                          final d = _weekStart.add(Duration(days: i));
                          return '${d.month}.${d.day.toString().padLeft(2, '0')}';
                        },
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 4. Top Merchants
                    if (sortedMerchants.isNotEmpty) ...[
                      _buildTopMerchantsCard(
                        context,
                        pal,
                        tr,
                        sortedMerchants.take(6).toList(),
                        merchantCounts,
                        merchantCat,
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
    );

    if (widget.embedded) return contentColumn;

    return Scaffold(
      backgroundColor: pal.paper,
      body: EfStageBackground(
        child: SafeArea(
          bottom: false,
          child: contentColumn,
        ),
      ),
    );
  }

  Widget _buildDonutOverviewCard(
    EndShiftColors pal,
    S tr, {
    required List<ExpenseDonutSlice> slices,
    required double totalSpend,
    required double avgValue,
    required int txCount,
    required ExpenseCategory? topCat,
  }) {
    final avgLabel = _period == ExpenseReportPeriod.year
        ? tr.t('Monthly Avg', '月均开支', '月均開支')
        : tr.t('Daily Avg', '日均开支', '日均開支');

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ExpenseDonutChart(
            slices: slices,
            total: totalSpend,
            size: 184,
            strokeWidth: 22,
            centerTitle: tr.t('Net Spend', '净支出', '淨支出'),
            centerAmount: Pay.money(totalSpend),
            centerSub: tr.en ? '$txCount tx' : '共 $txCount 笔',
          ),
          if (slices.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final s in slices.take(6))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, color: s.color),
                      const SizedBox(width: 4),
                      Text(
                        '${tr.en ? s.category.enLabel : s.category.zhShort} '
                        '${totalSpend > 0 ? (s.amount / totalSpend * 100).round() : 0}%',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: pal.ink2,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: pal.rule),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _kpiCell(pal, avgLabel, Pay.money(avgValue))),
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
                  tr.t('Top Category', '最大类目', '最大類目'),
                  topCat == null
                      ? '--'
                      : (tr.en ? topCat.enLabel : topCat.zhShort),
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: pal.ink2, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: EfMono.num(13, weight: FontWeight.w800, color: pal.ink),
          ),
        ),
      ],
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
            title: tr.t('Category Ranking', '支出分类排行', '支出分類排行'),
          ),
          const SizedBox(height: 3),
          Text(
            tr.t('Tap any category to view matching bills', '点击任意分类直接筛选对应账单', '點擊任意分類直接篩選對應帳單'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: pal.ink2),
          ),
          const SizedBox(height: 12),
          if (sortedCats.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                tr.t('No spending records in this period.', '当前周期暂无开支记录。', '當前週期暫無開支記錄。'),
                style: TextStyle(fontSize: 12, color: pal.ink2),
              ),
            )
          else
            for (int i = 0; i < sortedCats.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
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
    final pctStr = pct > 0 && pct < 0.01 ? '<1%' : '${(pct * 100).toStringAsFixed(1)}%';
    final catColor = Color(cat.colorHex);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (widget.onSelectCategory != null) {
          widget.onSelectCategory!(cat);
          if (!widget.embedded) Navigator.of(context).pop();
        } else if (widget.onApplyJql != null) {
          widget.onApplyJql!(ExpenseJql.buildCategoryQuery(cat));
          if (!widget.embedded) Navigator.of(context).pop();
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExpenseCategoryIconBox(category: cat, size: 36, iconSize: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr.en ? cat.enLabel : cat.zhLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                      ),
                    ),
                    Text(
                      tr.en ? '$count tx · $pctStr' : '$count 笔 · $pctStr',
                      style: EfMono.num(10.5, weight: FontWeight.w700, color: pal.ink2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Pay.money(amount),
                      style: EfMono.num(13, weight: FontWeight.w900, color: pal.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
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
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_sharp, size: 16, color: pal.ink2),
        ],
      ),
    );
  }

  Widget _buildBarTrendCard(
    EndShiftColors pal,
    S tr, {
    required String title,
    required List<String> labels,
    required List<double> values,
    required List<int> counts,
    required String Function(int) unitPrefix,
  }) {
    final maxVal = values.fold<double>(0.0, math.max);
    final sel = _selectedBarIndex;
    final selText = (sel != null && sel >= 0 && sel < values.length)
        ? tr.t(
            '${unitPrefix(sel)}: ${Pay.money(values[sel])} (${counts[sel]} tx)',
            '${unitPrefix(sel)}：${Pay.money(values[sel])} · ${counts[sel]} 笔',
            '${unitPrefix(sel)}：${Pay.money(values[sel])} · ${counts[sel]} 筆',
          )
        : tr.t('Tap any bar for details', '点击柱条查看明细', '點擊柱條查看明細');

    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(title: title),
          const SizedBox(height: 4),
          Text(
            selText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EfMono.num(10.5, weight: FontWeight.w700, color: pal.ink2),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 122,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (idx) {
                final val = values[idx];
                final frac = maxVal > 0 ? (val / maxVal).clamp(0.0, 1.0) : 0.0;
                final isSel = _selectedBarIndex == idx;
                final isPeak = maxVal > 0 && (val - maxVal).abs() < 0.01;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() {
                      _selectedBarIndex = isSel ? null : idx;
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
                                style: EfMono.num(9, weight: FontWeight.w800, color: pal.ink),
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
                            labels[idx],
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

  Widget _buildTopMerchantsCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    List<MapEntry<String, double>> topMerchants,
    Map<String, int> merchantCounts,
    Map<String, ExpenseCategory> merchantCat,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EfSectionHeader(
            title: tr.t('Top Merchants', '消费最多商户', '消費最多商戶'),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < topMerchants.length; i++) ...[
            if (i > 0) Container(height: 1, color: pal.rule),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (widget.onApplyJql != null) {
                  widget.onApplyJql!(ExpenseJql.buildMerchantQuery(topMerchants[i].key));
                  if (!widget.embedded) Navigator.of(context).pop();
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    ExpenseCategoryIconBox(
                      category: merchantCat[topMerchants[i].key] ?? ExpenseCategory.other,
                      size: 30,
                      iconSize: 15,
                    ),
                    const SizedBox(width: 10),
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
            title: tr.t('Largest Single Purchases', '单笔最高开支', '單筆最高開支'),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < topSingle.length; i++) ...[
            if (i > 0) Container(height: 1, color: pal.rule),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ExpenseCategoryIconBox(
                    category: topSingle[i].effectiveCategory,
                    size: 32,
                    iconSize: 16,
                  ),
                  const SizedBox(width: 10),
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
