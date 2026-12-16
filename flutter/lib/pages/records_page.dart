import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/widgets.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import '../logic/expense.dart';
import '../widgets/endfield_widgets.dart';

class RecordsPage extends StatefulWidget {
  final AppController controller;
  const RecordsPage({super.key, required this.controller});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  int _subTab = 0; // 0 = Shift Logs, 1 = Expense Ledger

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = widget.controller;
    final month = c.state.month;
    final monthRecords = c.records.where((r) => r.date.startsWith(month)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final summary = Pay.summarize(
      c.records,
      month,
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );
    final monthExpenses = c.expensesForMonth(month);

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
                        en: _subTab == 0 ? 'SHIFT LOGS // 24H' : 'EXPENSE LEDGER // DEDUP',
                        title: _subTab == 0 ? tr.logsTitle : tr.segExpenses,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 104,
                      child: EfChamferButton(
                        label: _subTab == 0 ? tr.btnAddLog : tr.btnAddExpense,
                        icon: Icons.add_sharp,
                        style: EfActionStyle.primary,
                        height: 38,
                        onTap: () {
                          if (_subTab == 0) {
                            showRecordEditorSheet(context, c);
                          } else {
                            _showAddExpenseDialog(context, pal, tr, c);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: EfOptionGrid<int>(
                  columns: 2,
                  itemHeight: 36,
                  selected: _subTab,
                  options: [
                    (0, tr.segShiftLogs),
                    (1, tr.segExpenses),
                  ],
                  onSelected: (v) => setState(() => _subTab = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: EfMonthNavigator(controller: c),
              ),
              if (_subTab == 0) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: _buildMonthStrip(pal, tr, summary),
                ),
                Expanded(
                  child: monthRecords.isEmpty
                      ? _buildEmptyLogs(context, pal, tr, c)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: monthRecords.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => _buildRecordRow(
                            context,
                            pal,
                            tr,
                            c,
                            monthRecords[i],
                            i + 1,
                          ),
                        ),
                ),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: _buildExpenseStrip(pal, tr, summary, c.monthExpenseTotal(month)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: EfChamferButton(
                          label: tr.btnImportCsv,
                          icon: Icons.upload_file_outlined,
                          style: EfActionStyle.primary,
                          height: 38,
                          onTap: () => _showCsvImportDialog(context, pal, tr, c),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: EfChamferButton(
                          label: tr.btnDemoDedup,
                          icon: Icons.auto_fix_high_outlined,
                          style: EfActionStyle.secondary,
                          height: 38,
                          onTap: () => _runSampleDedup(context, tr, c),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: monthExpenses.isEmpty
                      ? _buildEmptyExpenses(context, pal, tr, c)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: monthExpenses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => _buildExpenseRow(
                            context,
                            pal,
                            tr,
                            c,
                            monthExpenses[i],
                            i + 1,
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthStrip(EndShiftColors pal, S tr, Summary summary) {
    final t = summary.totals;
    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: _stripItem(
              pal,
              tr.stripDays,
              tr.en ? '${t.days}d' : '${t.days}天',
              false,
            ),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(pal, tr.stripHours, Pay.durationText(t.minutes), false),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(
              pal,
              tr.stripOt,
              Pay.durationText(t.otMinutes),
              t.otMinutes > 0,
            ),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(pal, tr.stripOtPay, Pay.money(t.pay), t.pay > 0),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseStrip(
    EndShiftColors pal,
    S tr,
    Summary summary,
    double totalSpent,
  ) {
    final income = summary.netPay > 0 ? summary.netPay : summary.totalGross;
    final netSave = income - totalSpent;
    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: _stripItem(pal, tr.expIncome, Pay.money(income), false),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(pal, tr.expSpent, Pay.money(totalSpent), totalSpent > 0),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(pal, tr.expNetSave, Pay.money(netSave), false),
          ),
        ],
      ),
    );
  }

  Widget _vRule(EndShiftColors pal) =>
      Container(width: 1, height: 26, color: pal.rule);

  Widget _stripItem(EndShiftColors pal, String label, String value, bool accent) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: pal.ink2, fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: accent
                ? const EdgeInsets.symmetric(horizontal: 4, vertical: 1)
                : EdgeInsets.zero,
            color: accent ? pal.signal : null,
            child: Text(
              value,
              style: EfMono.num(
                12.5,
                weight: FontWeight.w800,
                color: accent ? pal.onSignal : pal.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyLogs(BuildContext context, EndShiftColors pal, S tr, AppController c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: EfEmpty(
          text: tr.emptyLogsTitle,
          action: SizedBox(
            width: 180,
            child: EfChamferButton(
              label: tr.btnBackfillOne,
              icon: Icons.edit_calendar_outlined,
              style: EfActionStyle.primary,
              height: 42,
              onTap: () => showRecordEditorSheet(context, c),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyExpenses(BuildContext context, EndShiftColors pal, S tr, AppController c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: EfEmpty(
          text: tr.emptyExpTitle,
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr.emptyExpSub,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: pal.ink2, height: 1.45),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 210,
                child: EfChamferButton(
                  label: tr.btnDemoDedup,
                  icon: Icons.auto_fix_high_outlined,
                  style: EfActionStyle.primary,
                  height: 40,
                  onTap: () => _runSampleDedup(context, tr, c),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _runSampleDedup(BuildContext context, S tr, AppController c) {
    final res = c.runSampleExpenseDedup();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr.t(
            'Reconciled 8 bills → +${res.addedCount} kept, ${res.crossMergedCount} cross-merged, ${res.duplicateSkippedCount} dup skipped, ${res.refundOffsetCount} refunded, ${res.repurchaseKeptCount} repurchase',
            '8 笔跨平台账单已对账 → 保留 ${res.addedCount} 笔，合并 ${res.crossMergedCount} 笔，去重 ${res.duplicateSkippedCount} 笔，退款冲销 ${res.refundOffsetCount} 笔，重购保留 ${res.repurchaseKeptCount} 笔',
            '8 筆跨平台帳單已對帳 → 保留 ${res.addedCount} 筆，合併 ${res.crossMergedCount} 筆，去重 ${res.duplicateSkippedCount} 筆，退款沖銷 ${res.refundOffsetCount} 筆，重購保留 ${res.repurchaseKeptCount} 筆',
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    ExpenseRecord exp,
    int index,
  ) {
    final idxStr = index.toString().padLeft(2, '0');
    final isRefunded = exp.status == ExpenseStatus.refunded;
    final isMerged = exp.status == ExpenseStatus.merged;
    final isRepurchase = exp.status == ExpenseStatus.repurchase;

    String statusTag = '';
    if (isMerged) statusTag = tr.t('MERGED', '跨平台合并', '跨平台合併');
    if (isRefunded) statusTag = tr.t('REFUNDED', '已退款冲销', '已退款沖銷');
    if (isRepurchase) statusTag = tr.t('REPURCHASE', '退款后重购', '退款後重購');

    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 26,
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: isMerged || isRepurchase ? pal.signal : pal.chip,
            alignment: Alignment.center,
            child: Text(
              idxStr,
              style: EfMono.tag(
                10,
                weight: FontWeight.w800,
                color: isMerged || isRepurchase ? pal.onSignal : pal.ink2,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exp.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isRefunded ? pal.ink2 : pal.ink,
                    decoration: isRefunded ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _tag(exp.source, pal.subPanel, pal.ink, pal.rule),
                    if (statusTag.isNotEmpty)
                      _tag(
                        statusTag,
                        isRefunded ? pal.subPanel : pal.signal,
                        isRefunded ? pal.ink2 : pal.onSignal,
                        isRefunded ? pal.rule : pal.signal,
                      ),
                    Text(
                      '${exp.date.substring(5)} ${exp.time}',
                      style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.2),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                isRefunded ? '¥0.00' : '-${Pay.money(exp.amount)}',
                style: EfMono.num(
                  14,
                  weight: FontWeight.w900,
                  color: isRefunded ? pal.ink2 : pal.ink,
                ),
              ),
              if (isRefunded && exp.originalAmount > 0)
                Text(
                  'ORIG ${Pay.money(exp.originalAmount)}',
                  style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 0.2),
                ),
            ],
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => c.deleteExpense(exp.id),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_sharp, size: 15, color: pal.ink2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    WorkRecord rec,
    int index,
  ) {
    final calc = Pay.calcRecord(rec, c.settings, dayTypeResolver: CalendarData.typeOf);
    final d = DateTime.tryParse(rec.date) ?? DateTime.now();
    final lunar = Lunar.lunarText(d.year, d.month, d.day);
    final stdMin = Pay.shiftDuration(c.settings);
    final leaveMin =
        (rec.outTime != null && calc.type == DayType.workday && calc.normalMinutes < stdMin)
            ? stdMin - calc.normalMinutes
            : 0;
    final hasOt = calc.otMinutes > 0;
    final idxStr = index.toString().padLeft(2, '0');

    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: () => showRecordEditorSheet(context, c, record: rec),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 26,
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: hasOt ? pal.signal : pal.chip,
            alignment: Alignment.center,
            child: Text(
              idxStr,
              style: EfMono.tag(
                10.5,
                weight: FontWeight.w800,
                color: hasOt ? pal.onSignal : pal.ink2,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 42,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: pal.subPanel,
              border: Border.all(color: pal.rule),
            ),
            child: Column(
              children: [
                Text(
                  Pay.pad2(d.day),
                  style: EfMono.num(15, weight: FontWeight.w900, color: pal.ink, height: 1.0),
                ),
                const SizedBox(height: 2),
                Text(
                  tr.weekdayShort(d.weekday),
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: pal.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rec.outTime != null
                      ? '${rec.inTime} → ${rec.outTime}'
                      : '${rec.inTime} ${tr.ongoingLabel}',
                  style: EfMono.num(14.5, weight: FontWeight.w800, color: pal.ink),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _tag(tr.dayTypeLabel(calc.type), pal.subPanel, pal.ink, pal.rule),
                    if (rec.auto)
                      _tag(tr.autoTag, pal.subPanel, pal.ink2, pal.rule),
                    if (leaveMin > 0)
                      _tag(
                        '${tr.t('Leave', '缺勤', '缺勤')} ${Pay.durationText(leaveMin)}',
                        pal.danger.withValues(alpha: 0.12),
                        pal.danger,
                        pal.danger,
                      ),
                    if (!tr.en)
                      Text(
                        lunar.displayLabel,
                        style: TextStyle(fontSize: 10, color: pal.ink2),
                      ),
                  ],
                ),
                if (rec.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    rec.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: pal.ink2),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: hasOt
                    ? const EdgeInsets.symmetric(horizontal: 5, vertical: 1)
                    : EdgeInsets.zero,
                color: hasOt ? pal.signal : null,
                child: Text(
                  hasOt ? Pay.money(calc.pay) : tr.normalLabel,
                  style: EfMono.num(
                    14,
                    weight: FontWeight.w900,
                    color: hasOt ? pal.onSignal : pal.ink,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                rec.outTime != null
                    ? Pay.durationText(calc.minutes)
                    : tr.ongoingLabel,
                style: EfMono.tag(10, color: pal.ink2, letterSpacing: 0.2),
              ),
              if (hasOt)
                Text(
                  'OT +${Pay.durationText(calc.otMinutes)}',
                  style: EfMono.tag(
                    9.5,
                    weight: FontWeight.w800,
                    color: pal.isDark ? pal.signal : pal.ink,
                    letterSpacing: 0.2,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color bg, Color fg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border, width: 0.8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  void _showCsvImportDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final csvCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: pal.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: pal.ink),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EfSectionHeader(
                en: 'IMPORT // MULTI-PLATFORM CSV',
                title: tr.btnImportCsv,
              ),
              const SizedBox(height: 8),
              Text(
                tr.t(
                  'Paste WeChat Pay, Alipay, UnionPay, Douyin, or Taobao CSV rows. Same order IDs merge automatically and refunds offset net total.',
                  '粘贴微信、支付宝、云闪付、抖音或淘宝导出的 CSV 账单内容，系统将自动识别平台并执行跨平台去重与退款冲销。',
                  '貼上微信、支付寶、雲閃付、抖音或淘寶匯出的 CSV 帳單內容，系統將自動識別平台並執行跨平台去重與退款沖銷。',
                ),
                style: TextStyle(fontSize: 11, color: pal.ink2, height: 1.4),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: csvCtrl,
                maxLines: 6,
                style: EfMono.num(11, weight: FontWeight.w500, color: pal.ink),
                decoration: InputDecoration(
                  hintText: '交易时间,商品说明,收/支,金额(元),当前状态,商户单号\n2026-12-16 12:15,午餐,支出,28.50,支付成功,WX123456',
                  hintStyle: TextStyle(fontSize: 10.5, color: pal.ink2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: EfChamferButton(
                      label: tr.t('Paste', '粘贴剪贴板', '貼上剪貼簿'),
                      style: EfActionStyle.secondary,
                      height: 40,
                      onTap: () async {
                        final clip = await Clipboard.getData(Clipboard.kTextPlain);
                        if (clip?.text != null) csvCtrl.text = clip!.text!;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: EfChamferButton(
                      label: tr.confirm,
                      style: EfActionStyle.primary,
                      height: 40,
                      onTap: () {
                        final res = c.importExpensesCsv(csvCtrl.text);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              tr.t(
                                'Imported +${res.addedCount} · Merged ${res.crossMergedCount} · Skipped ${res.duplicateSkippedCount} · Refunded ${res.refundOffsetCount}',
                                '已导入 +${res.addedCount} 笔 · 合并 ${res.crossMergedCount} · 去重 ${res.duplicateSkippedCount} · 退款冲销 ${res.refundOffsetCount}',
                                '已匯入 +${res.addedCount} 筆 · 合併 ${res.crossMergedCount} · 去重 ${res.duplicateSkippedCount} · 退款沖銷 ${res.refundOffsetCount}',
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddExpenseDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    String source = 'WeChat Pay';
    const sources = ['WeChat Pay', 'Alipay', 'UnionPay', 'Douyin', 'Taobao', 'Manual'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Dialog(
          backgroundColor: pal.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: pal.ink),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EfSectionHeader(
                  en: 'EXPENSE // MANUAL ENTRY',
                  title: tr.btnAddExpense,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  style: TextStyle(color: pal.ink, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: tr.t('Item / Merchant', '消费项目 / 商户', '消費項目 / 商戶'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: EfMono.num(15, color: pal.ink),
                  decoration: InputDecoration(
                    labelText: tr.t('Amount (CNY)', '金额（元）', '金額（元）'),
                    prefixText: '¥ ',
                  ),
                ),
                const SizedBox(height: 10),
                EfOptionGrid<String>(
                  columns: 3,
                  itemHeight: 34,
                  selected: source,
                  options: [for (final s in sources) (s, s)],
                  onSelected: (v) => setDlgState(() => source = v),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: EfChamferButton(
                        label: tr.cancel,
                        style: EfActionStyle.secondary,
                        height: 40,
                        onTap: () => Navigator.pop(ctx),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EfChamferButton(
                        label: tr.save,
                        style: EfActionStyle.primary,
                        height: 40,
                        onTap: () {
                          final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                          if (titleCtrl.text.trim().isNotEmpty && amt > 0) {
                            c.addManualExpense(
                              title: titleCtrl.text.trim(),
                              amount: amt,
                              source: source,
                            );
                            Navigator.pop(ctx);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
