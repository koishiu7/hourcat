import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/tokens.dart';
import '../logic/pay.dart';
import '../logic/expense.dart';
import '../logic/finance.dart';
import '../logic/i18n.dart';
import '../widgets/endfield_widgets.dart';
import '../widgets/ef_hub_shell.dart';
import '../widgets/expense_category_badge.dart';
import 'annual_expense_page.dart';
import 'records_page.dart';

/// EndShift v4.1 · 财务中枢（终末地工业切角终端 · 右滑返回 + 日期进度标尺 + 三侧收支天平 + 资产负债表）
class FinanceHubPage extends StatelessWidget {
  final AppController controller;
  const FinanceHubPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = controller;

    final modules = [
      EfHubModuleSpec(
        id: 1,
        code: '01',
        shortLabel: tr.t('Balance', '天平', '天平'),
        fullTitle: tr.t('Balance & Limit', '收支天平与限额', '收支天平與限額'),
      ),
      EfHubModuleSpec(
        id: 2,
        code: '02',
        shortLabel: tr.t('Assets', '资产', '資產'),
        fullTitle: tr.t('Balance Sheet', '资产负债表与银行卡', '資產負債表與銀行卡'),
      ),
      EfHubModuleSpec(
        id: 3,
        code: '03',
        shortLabel: tr.t('Insights', '报表', '報表'),
        fullTitle: tr.t('Spending Insights', '账单收支报表', '帳單收支報表'),
      ),
      EfHubModuleSpec(
        id: 4,
        code: '04',
        shortLabel: tr.t('Ledger', '流水', '流水'),
        fullTitle: tr.t('Ledger & Import', '交易流水与导入', '交易流水與匯入'),
      ),
    ];

    return EfHubShell(
      activeModule: c.financeModule,
      hubTitle: tr.t('Finance Ledger', '财务中枢', '財務中樞'),
      backLabel: tr.t('FINANCE HUB', '财务总览', '財務總覽'),
      modules: modules,
      onSelectModule: c.setFinanceModule,
      hubBody: _buildIndexHub(context, pal, tr, c),
      moduleBuilder: (mod) => _buildModuleBody(context, pal, tr, c, mod),
    );
  }

  Widget _buildIndexHub(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final fs = c.financeSummary;
    final now = DateTime.now();
    final parts = c.state.month.split('-');
    final y = int.tryParse(parts.first) ?? now.year;
    final m = int.tryParse(parts.last) ?? now.month;
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final currentDay = (y == now.year && m == now.month) ? now.day : daysInMonth;
    final dayPaceRatio = (currentDay / daysInMonth).clamp(0.03, 1.0);
    final remainingDays = (daysInMonth - currentDay + 1).clamp(1, 31);
    final dailySafe =
        fs.budgetRemaining > 0 ? fs.budgetRemaining / remainingDays : 0.0;

    final budgetColor = fs.isOverBudget
        ? pal.danger
        : fs.budgetUsageRatio >= dayPaceRatio + 0.12
            ? const Color(0xFFF59E0B)
            : (pal.isDark ? pal.signal : pal.ink);

    final totalFlow = fs.totalIncome + fs.monthlyExpense + fs.monthlyInvestment;
    final incFlex = totalFlow > 0
        ? ((fs.totalIncome / totalFlow) * 100).round().clamp(1, 100)
        : 1;
    final expFlex = totalFlow > 0
        ? ((fs.monthlyExpense / totalFlow) * 100).round().clamp(1, 100)
        : 1;
    final invFlex = totalFlow > 0
        ? ((fs.monthlyInvestment / totalFlow) * 100).round().clamp(1, 100)
        : 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: EfSectionHeader(
                  title: tr.t('Finance Ledger', '财务中枢', '財務中樞'),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: EfChamferButton(
                  label: tr.t('Bank SMS', '银行短信', '銀行簡訊'),
                  icon: Icons.sms_outlined,
                  style: EfActionStyle.secondary,
                  height: 36,
                  onTap: () => _showBankSmsDialog(context, pal, tr, c),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          EfMonthNavigator(controller: c),
          const SizedBox(height: 10),
          // 终末地 Console 财务总览板：深色遥测顶条 + 三侧天平 + 日期进度标尺限额条
          Container(
            decoration: BoxDecoration(
              color: pal.panel,
              border: Border.all(color: pal.rule),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: Ef.commandBar,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Container(width: 6, height: 6, color: pal.signal),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tr.t('3-SIDE BALANCE SCALE', '三侧天平 · 收入 / 开支 / 投资', '三側天平 · 收入 / 開支 / 投資'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EfMono.tag(9.5, weight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr.t(
                          'NET ${Pay.money(fs.netWorth)}',
                          '净资产 ${Pay.money(fs.netWorth)}',
                          '淨資產 ${Pay.money(fs.netWorth)}',
                        ),
                        style: EfMono.num(10, weight: FontWeight.w800, color: pal.signal),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _triCol(
                              pal,
                              tr.t('Income', '收入', '收入'),
                              Pay.money(fs.totalIncome),
                              pal.ink,
                            ),
                          ),
                          Container(width: 1, height: 30, color: pal.rule),
                          Expanded(
                            child: _triCol(
                              pal,
                              tr.t('Expense', '开支', '開支'),
                              Pay.money(fs.monthlyExpense),
                              pal.danger,
                            ),
                          ),
                          Container(width: 1, height: 30, color: pal.rule),
                          Expanded(
                            child: _triCol(
                              pal,
                              tr.t('Invest', '投资', '投資'),
                              Pay.money(fs.monthlyInvestment),
                              const Color(0xFF0EA5E9),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 4,
                        child: Row(
                          children: [
                            Expanded(
                              flex: incFlex,
                              child: Container(color: pal.ink),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              flex: expFlex,
                              child: Container(color: pal.danger),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              flex: invFlex,
                              child: Container(color: const Color(0xFF0EA5E9)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    tr.t(
                                      'Limit ${Pay.money(fs.monthlyBudget)}',
                                      '限额 ${Pay.money(fs.monthlyBudget)}',
                                      '限額 ${Pay.money(fs.monthlyBudget)}',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: pal.ink2),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 1),
                                  color: pal.subPanel,
                                  child: Text(
                                    tr.t(
                                      '${Pay.money(dailySafe)}/d',
                                      '日均 ${Pay.money(dailySafe)}',
                                      '日均 ${Pay.money(dailySafe)}',
                                    ),
                                    style: EfMono.tag(9,
                                        weight: FontWeight.w800, color: pal.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            fs.isOverBudget
                                ? tr.t(
                                    'Over ${Pay.money(-fs.budgetRemaining)}',
                                    '超支 ${Pay.money(-fs.budgetRemaining)}',
                                    '超支 ${Pay.money(-fs.budgetRemaining)}',
                                  )
                                : tr.t(
                                    'Left ${Pay.money(fs.budgetRemaining)}',
                                    '剩 ${Pay.money(fs.budgetRemaining)}',
                                    '剩 ${Pay.money(fs.budgetRemaining)}',
                                  ),
                            style: EfMono.num(10.5,
                                weight: FontWeight.w900, color: budgetColor),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      EfPaceBudgetBar(
                        usageRatio: fs.budgetUsageRatio,
                        dayPaceRatio: dayPaceRatio,
                        fillColor: budgetColor,
                        pal: pal,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '+',
                style: EfMono.tag(11, weight: FontWeight.w900, color: pal.ink),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr.t('MODULES · TAP TO DRILL IN · SWIPE RIGHT TO RETURN', '专项模块 · 点选进入 · 右滑返回', '專項模組 · 點選進入 · 右滑返回'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EfMono.tag(9.5, weight: FontWeight.w700, color: pal.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '01',
                          icon: Icons.balance_sharp,
                          title: tr.t('Balance & Limit', '收支天平与限额', '收支天平與限額'),
                          subtitle: tr.t('Income − Expense, invest & limit', '收入减开支结余、投资与月限额', '收入減開支結餘、投資與月限額'),
                          metric: tr.t(
                            'Surplus ${Pay.money(fs.netCashSurplus)}',
                            '结余 ${Pay.money(fs.netCashSurplus)}',
                            '結餘 ${Pay.money(fs.netCashSurplus)}',
                          ),
                          highlightAction: fs.isOverBudget,
                          onTap: () => c.setFinanceModule(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '02',
                          icon: Icons.account_balance_sharp,
                          title: tr.t('Balance Sheet', '资产负债表', '資產負債表'),
                          subtitle: tr.t('Cards, investments & liabilities', '储蓄卡/投资资产减信用卡负债', '儲蓄卡/投資資產減信用卡負債'),
                          metric: tr.t(
                            '${c.accounts.length} accounts',
                            '${c.accounts.length} 个账户',
                            '${c.accounts.length} 個帳戶',
                          ),
                          onTap: () => c.setFinanceModule(2),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '03',
                          icon: Icons.pie_chart_sharp,
                          title: tr.t('Spending Insights', '账单报表', '帳單報表'),
                          subtitle: tr.t('Week/Month/Year donut & trends', '周/月/年环形图与分类排行', '週/月/年環形圖與分類排行'),
                          metric: tr.t('W · M · Y', '周 · 月 · 年', '週 · 月 · 年'),
                          highlightAction: true,
                          onTap: () => c.setFinanceModule(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '04',
                          icon: Icons.receipt_long_sharp,
                          title: tr.t('Ledger & Import', '交易流水与导入', '交易流水與匯入'),
                          subtitle: tr.t('WeChat/Alipay CSV, filter & edit', '微信/支付宝导入、筛选与收据', '微信/支付寶匯入、篩選與收據'),
                          metric: tr.t(
                            '${c.expenses.length} bills',
                            '${c.expenses.length} 笔账单',
                            '${c.expenses.length} 筆帳單',
                          ),
                          onTap: () => c.setFinanceModule(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _triCol(EndShiftColors pal, String label, String val, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, color: accent),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                    fontSize: 10.5,
                    color: pal.ink2,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              val,
              style: EfMono.num(14, weight: FontWeight.w900, color: pal.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleBody(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    int mod,
  ) {
    switch (mod) {
      case 1:
        return _buildBalanceAndBudgetModule(context, pal, tr, c);
      case 2:
        return _buildBalanceSheetModule(context, pal, tr, c);
      case 3:
        return AnnualExpensePage(
          controller: c,
          embedded: true,
          onSelectCategory: (cat) => _showInPlaceCategorySheet(
            context,
            pal,
            tr,
            c,
            category: cat,
          ),
          onApplyJql: (jql) => _showInPlaceCategorySheet(
            context,
            pal,
            tr,
            c,
            title: jql,
            merchantKeyword:
                jql.contains('~') ? jql.split('"').elementAtOrNull(1) : null,
          ),
        );
      case 4:
        return RecordsPage(controller: c, embedded: true, forcedSubTab: 2);
      default:
        return const SizedBox.shrink();
    }
  }

  /// [01] 收支天平与月度限额专页
  Widget _buildBalanceAndBudgetModule(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final fs = c.financeSummary;
    final now = DateTime.now();
    final parts = c.state.month.split('-');
    final y = int.tryParse(parts.first) ?? now.year;
    final m = int.tryParse(parts.last) ?? now.month;
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final currentDay = (y == now.year && m == now.month) ? now.day : daysInMonth;
    final dayPaceRatio = (currentDay / daysInMonth).clamp(0.03, 1.0);
    final remainingDays = (daysInMonth - currentDay + 1).clamp(1, 31);
    final dailyAllowance =
        fs.budgetRemaining > 0 ? fs.budgetRemaining / remainingDays : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        EfMonthNavigator(controller: c),
        const SizedBox(height: 12),
        EfBox(
          padding: const EdgeInsets.all(14),
          showTopAccent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.t('INCOME − EXPENSE − INVESTMENT', '月度三侧收支核算', '月度三側收支核算'),
                style: EfMono.tag(10, weight: FontWeight.w800, color: pal.ink2),
              ),
              const SizedBox(height: 10),
              _kvRow(pal, tr.t('Net Salary Income', '预计实发收入', '預計實發收入'),
                  Pay.money(fs.totalIncome), pal.ink),
              _kvRow(pal, tr.t('Monthly Expenses', '本月消费开支', '本月消費開支'),
                  '-${Pay.money(fs.monthlyExpense)}', pal.danger),
              _kvRow(pal, tr.t('Monthly Investment', '本月投资流向', '本月投資流向'),
                  Pay.money(fs.monthlyInvestment), const Color(0xFF0EA5E9)),
              Divider(color: pal.rule, height: 18),
              _kvRow(
                pal,
                tr.t('Net Cash Surplus (Income − Expense)', '本月净结余（收入 − 开支）', '本月淨結餘（收入 − 開支）'),
                Pay.money(fs.netCashSurplus),
                fs.netCashSurplus >= 0 ? pal.ink : pal.danger,
                bold: true,
              ),
              _kvRow(
                pal,
                tr.t('Free Cash After Invest', '扣除投资后自由现金流', '扣除投資後自由現金流'),
                Pay.money(fs.freeCashAfterInvest),
                pal.ink,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        EfBox(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    tr.t('MONTHLY SPENDING LIMIT', '月度消费限额与节奏标尺', '月度消費限額與節奏標尺'),
                    style: EfMono.tag(10, weight: FontWeight.w800, color: pal.ink2),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _showBudgetEditDialog(context, pal, tr, c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: ShapeDecoration(
                        color: pal.signal,
                        shape: efCut(br: 5),
                      ),
                      child: Text(
                        tr.t('Edit Limit', '修改限额', '修改限額'),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: pal.onSignal,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                Pay.money(fs.monthlyBudget),
                style: EfMono.num(26, weight: FontWeight.w900, color: pal.ink),
              ),
              const SizedBox(height: 8),
              EfPaceBudgetBar(
                usageRatio: fs.budgetUsageRatio,
                dayPaceRatio: dayPaceRatio,
                fillColor: fs.isOverBudget
                    ? pal.danger
                    : (pal.isDark ? pal.signal : pal.ink),
                pal: pal,
              ),
              const SizedBox(height: 6),
              Text(
                fs.isOverBudget
                    ? tr.t(
                        'Over budget by ${Pay.money(-fs.budgetRemaining)}.',
                        '本月已超出限额 ${Pay.money(-fs.budgetRemaining)}，建议收紧非必要消费。',
                        '本月已超出限額 ${Pay.money(-fs.budgetRemaining)}。',
                      )
                    : tr.t(
                        'Vertical tick = day $currentDay/$daysInMonth. Safe daily allowance: ${Pay.money(dailyAllowance)}/day.',
                        '竖线为本月第 $currentDay/$daysInMonth 天时间标尺；剩余 $remainingDays 天日均安全可用 ${Pay.money(dailyAllowance)}。',
                        '豎線為本月第 $currentDay/$daysInMonth 天標尺；日均安全可用 ${Pay.money(dailyAllowance)}。',
                      ),
                style: TextStyle(fontSize: 11.5, color: pal.ink2, height: 1.35),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [2000.0, 3000.0, 5000.0, 8000.0].map((preset) {
                  final active = (c.monthlyBudget - preset).abs() < 1;
                  return GestureDetector(
                    onTap: () => c.setMonthlyBudget(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: ShapeDecoration(
                        color: active ? pal.signal : pal.subPanel,
                        shape: efCut(
                          br: 6,
                          side: BorderSide(color: active ? pal.signal : pal.rule),
                        ),
                      ),
                      child: Text(
                        Pay.money(preset),
                        style: EfMono.num(
                          11,
                          weight: FontWeight.w800,
                          color: active ? pal.onSignal : pal.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// [02] 资产负债表与银行卡/投资账户专页
  Widget _buildBalanceSheetModule(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final fs = c.financeSummary;
    final liquid = c.accounts.where((a) => a.type.isLiquidAsset).toList();
    final invest = c.accounts.where((a) => a.type.isInvestment).toList();
    final liab = c.accounts.where((a) => a.type.isLiability).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        EfBox(
          padding: const EdgeInsets.all(14),
          showTopAccent: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.t('BALANCE SHEET · NET WORTH', '资产负债表 · 净资产核算', '資產負債表 · 淨資產核算'),
                style: EfMono.tag(10, weight: FontWeight.w800, color: pal.ink2),
              ),
              const SizedBox(height: 6),
              Text(
                Pay.money(fs.netWorth),
                style: EfMono.num(
                  28,
                  weight: FontWeight.w900,
                  color: fs.netWorth >= 0 ? pal.ink : pal.danger,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _triCol(
                      pal,
                      tr.t('Liquid', '流动资产', '流動資產'),
                      Pay.money(fs.liquidAssets),
                      pal.ink,
                    ),
                  ),
                  Container(width: 1, height: 28, color: pal.rule),
                  Expanded(
                    child: _triCol(
                      pal,
                      tr.t('Invest', '投资资产', '投資資產'),
                      Pay.money(fs.investmentAssets),
                      const Color(0xFF0EA5E9),
                    ),
                  ),
                  Container(width: 1, height: 28, color: pal.rule),
                  Expanded(
                    child: _triCol(
                      pal,
                      tr.t('Liabilities', '总负债', '總負債'),
                      '-${Pay.money(fs.totalLiabilities)}',
                      pal.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: EfChamferButton(
                label: tr.t('Add Card / Account', '添加银行卡/账户', '新增銀行卡/帳戶'),
                icon: Icons.add_card_sharp,
                style: EfActionStyle.primary,
                height: 38,
                onTap: () => _showAccountEditorDialog(context, pal, tr, c),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: EfChamferButton(
                label: tr.t('Parse Bank SMS', '识别银行短信', '識別銀行簡訊'),
                icon: Icons.sms_outlined,
                style: EfActionStyle.secondary,
                height: 38,
                onTap: () => _showBankSmsDialog(context, pal, tr, c),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _accountSection(
          context,
          pal,
          tr,
          c,
          title: tr.t('ASSETS · LIQUID (CARDS / WALLETS)', '资产侧 · 流动资产（储蓄卡 / 钱包）', '資產側 · 流動資產'),
          accent: pal.ink,
          items: liquid,
          emptyHint: tr.t('No debit cards or wallets added yet.', '暂未添加储蓄卡或微信/支付宝账户', '暫未新增儲蓄卡或電子錢包'),
        ),
        const SizedBox(height: 10),
        _accountSection(
          context,
          pal,
          tr,
          c,
          title: tr.t('ASSETS · INVESTMENT', '资产侧 · 投资账户（基金 / 股票 / 余额宝）', '資產側 · 投資帳戶'),
          accent: const Color(0xFF0EA5E9),
          items: invest,
          emptyHint: tr.t('No investment accounts added yet.', '暂未添加基金/股票/余额宝账户', '暫未新增投資帳戶'),
        ),
        const SizedBox(height: 10),
        _accountSection(
          context,
          pal,
          tr,
          c,
          title: tr.t('LIABILITIES · CREDIT & LOANS', '负债侧 · 信用卡 / 花呗 / 贷款', '負債側 · 信用卡 / 貸款'),
          accent: pal.danger,
          items: liab,
          emptyHint: tr.t('No credit cards or liabilities.', '暂无负债账户', '暫無負債帳戶'),
        ),
      ],
    );
  }

  Widget _accountSection(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c, {
    required String title,
    required Color accent,
    required List<FinanceAccount> items,
    required String emptyHint,
  }) {
    return EfBox(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 7, height: 7, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: EfMono.tag(9.5, weight: FontWeight.w800, color: pal.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Text(emptyHint, style: TextStyle(fontSize: 11.5, color: pal.ink2))
          else
            ...items.map((acc) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showAccountEditorDialog(
                  context,
                  pal,
                  tr,
                  c,
                  existing: acc,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: pal.rule)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              acc.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: pal.ink,
                              ),
                            ),
                            if (acc.bankName.isNotEmpty || acc.last4.isNotEmpty)
                              Text(
                                '${acc.bankName} ${acc.last4.isNotEmpty ? '••${acc.last4}' : ''}'.trim(),
                                style: EfMono.tag(10, color: pal.ink2),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        acc.type.isLiability
                            ? '-${Pay.money(acc.balance)}'
                            : Pay.money(acc.balance),
                        style: EfMono.num(
                          14,
                          weight: FontWeight.w900,
                          color: acc.type.isLiability ? pal.danger : pal.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right_sharp, size: 15, color: pal.ink2),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  /// 在 [03] 账单报表内原地弹出关联流水抽屉
  void _showInPlaceCategorySheet(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c, {
    ExpenseCategory? category,
    String? title,
    String? merchantKeyword,
  }) {
    final items = c.expenses.where((e) {
      if (category != null && e.effectiveCategory != category) return false;
      if (merchantKeyword != null && merchantKeyword.isNotEmpty) {
        final hay = '${e.title} ${e.counterparty}'.toLowerCase();
        if (!hay.contains(merchantKeyword.toLowerCase())) return false;
      }
      return true;
    }).toList();

    final heading = category != null
        ? (tr.en ? category.enLabel : category.zhLabel)
        : (title ?? tr.t('Transactions', '关联账单明细', '關聯帳單明細'));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: pal.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            children: [
              const EfTriStrip(height: 3),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$heading (${items.length})',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: pal.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_sharp, color: pal.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Text(
                          tr.t('No matching bills.', '暂无匹配账单', '暫無符合帳單'),
                          style: TextStyle(color: pal.ink2),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final e = items[i];
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: pal.subPanel,
                              border: Border.all(color: pal.rule),
                            ),
                            child: Row(
                              children: [
                                ExpenseCategoryIconBox(
                                  category: e.effectiveCategory,
                                  size: 32,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        e.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: pal.ink,
                                        ),
                                      ),
                                      Text(
                                        '${e.date} ${e.time} · ${e.source}',
                                        style: EfMono.tag(10, color: pal.ink2),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '-${Pay.money(e.amount)}',
                                  style: EfMono.num(
                                    13,
                                    weight: FontWeight.w800,
                                    color: pal.ink,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBudgetEditDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final ctrl = TextEditingController(
      text: c.monthlyBudget.toStringAsFixed(0),
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: pal.panel,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text(
          tr.t('Set Monthly Spending Limit', '设置月度消费限额', '設定月度消費限額'),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: pal.ink),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: EfMono.num(16, weight: FontWeight.w800, color: pal.ink),
          decoration: const InputDecoration(
            prefixText: '¥ ',
            border: OutlineInputBorder(borderRadius: BorderRadius.zero),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.cancel, style: TextStyle(color: pal.ink2)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.signal,
              foregroundColor: pal.onSignal,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            ),
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              if (v != null && v > 0) c.setMonthlyBudget(v);
              Navigator.pop(ctx);
            },
            child: Text(tr.save),
          ),
        ],
      ),
    );
  }

  void _showAccountEditorDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c, {
    FinanceAccount? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final bankCtrl = TextEditingController(text: existing?.bankName ?? '');
    final last4Ctrl = TextEditingController(text: existing?.last4 ?? '');
    final balCtrl = TextEditingController(
      text: existing != null ? existing.balance.toStringAsFixed(2) : '',
    );
    var selectedType = existing?.type ?? AccountType.debitCard;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: pal.panel,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          title: Text(
            existing == null
                ? tr.t('Add Card / Account', '添加银行卡 / 账户', '新增銀行卡 / 帳戶')
                : tr.t('Edit Account', '编辑账户', '編輯帳戶'),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: pal.ink),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<AccountType>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: tr.t('Account Type', '账户类型', '帳戶類型'),
                    border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                  ),
                  items: AccountType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(tr.en ? t.enLabel : t.zhLabel),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => selectedType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: tr.t('Name (e.g. CMB Debit)', '账户名称（如 招行工资卡）', '帳戶名稱'),
                    border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: bankCtrl,
                        decoration: InputDecoration(
                          labelText: tr.t('Institution', '银行/平台', '銀行/平台'),
                          border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: last4Ctrl,
                        maxLength: 4,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr.t('Last 4', '尾号', '末四位'),
                          counterText: '',
                          border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: balCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: selectedType.isLiability
                        ? tr.t('Current Debt (¥)', '当前欠款金额 (¥)', '目前欠款金額 (¥)')
                        : tr.t('Current Balance (¥)', '当前余额/市值 (¥)', '目前餘額/市值 (¥)'),
                    border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () {
                  c.deleteAccount(existing.id);
                  Navigator.pop(ctx);
                },
                child: Text(tr.delete, style: TextStyle(color: pal.danger)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr.cancel, style: TextStyle(color: pal.ink2)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.signal,
                foregroundColor: pal.onSignal,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final bal = double.tryParse(balCtrl.text.trim()) ?? 0.0;
                if (name.isEmpty) return;
                c.upsertAccount(FinanceAccount(
                  id: existing?.id ?? 'acc_${DateTime.now().microsecondsSinceEpoch}',
                  name: name,
                  bankName: bankCtrl.text.trim(),
                  last4: last4Ctrl.text.trim(),
                  type: selectedType,
                  balance: bal < 0 ? 0 : bal,
                ));
                Navigator.pop(ctx);
              },
              child: Text(tr.save),
            ),
          ],
        ),
      ),
    );
  }

  void _showBankSmsDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final smsCtrl = TextEditingController();
    var alsoLogExpense = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: pal.panel,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          title: Text(
            tr.t('Local Bank SMS Parser', '银行动账短信本地识别', '銀行動帳簡訊本地識別'),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: pal.ink),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.t(
                  'Paste a bank transaction SMS. EndShift updates your card balance locally without passwords.',
                  '粘贴一条银行消费/入账短信，纯本地自动识别卡尾号与余额并更新账户（无需密码，不联网）。',
                  '貼上一條銀行消費/入帳簡訊，純本地自動識別卡號與餘額。',
                ),
                style: TextStyle(fontSize: 11.5, color: pal.ink2, height: 1.35),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: smsCtrl,
                maxLines: 4,
                style: TextStyle(fontSize: 12, color: pal.ink),
                decoration: InputDecoration(
                  hintText: '例：【招商银行】您尾号8821的储蓄卡12月16日消费人民币68.50元，余额12,340.50元',
                  hintStyle: TextStyle(fontSize: 11, color: pal.ink2),
                  border: const OutlineInputBorder(borderRadius: BorderRadius.zero),
                ),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                value: alsoLogExpense,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  tr.t('Also log into Expenses', '同时记入本月开支流水', '同時記入本月開支流水'),
                  style: TextStyle(fontSize: 12, color: pal.ink),
                ),
                onChanged: (v) => setS(() => alsoLogExpense = v ?? true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr.cancel, style: TextStyle(color: pal.ink2)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: pal.signal,
                foregroundColor: pal.onSignal,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
              ),
              onPressed: () {
                final res = c.importBankSms(
                  smsCtrl.text,
                  recordExpense: alsoLogExpense,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      res == null
                          ? tr.t('Could not recognize bank SMS.', '未能识别为有效银行动账短信', '未能識別為有效銀行動帳簡訊')
                          : tr.t('Updated: ${res.summary}', '已入账并更新余额：${res.summary}', '已入帳：${res.summary}'),
                    ),
                  ),
                );
              },
              child: Text(tr.t('Parse & Apply', '识别并更新', '識別並更新')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kvRow(
    EndShiftColors pal,
    String label,
    String val,
    Color valColor, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: bold ? pal.ink : pal.ink2,
              ),
            ),
          ),
          Text(
            val,
            style: EfMono.num(
              bold ? 14.5 : 13,
              weight: bold ? FontWeight.w900 : FontWeight.w700,
              color: valColor,
            ),
          ),
        ],
      ),
    );
  }
}
