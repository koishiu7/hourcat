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
import '../logic/expense_jql.dart';
import 'annual_expense_page.dart';
import '../logic/task.dart';
import '../widgets/endfield_widgets.dart';
import '../widgets/expense_category_badge.dart';

class RecordsPage extends StatefulWidget {
  final AppController controller;
  const RecordsPage({super.key, required this.controller});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  bool _showAllExpenses = false;
  bool _syncingSms = false;
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _jqlCtrl = TextEditingController();
  final Set<ExpenseCategory> _selectedCategories = {};
  String? _selectedSource;
  String _amountRange = 'all'; // all | lt20 | 20_100 | gte100
  String _sortBy = 'date_desc'; // date_desc | amount_desc | amount_asc

  @override
  void dispose() {
    _searchCtrl.dispose();
    _jqlCtrl.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    int n = 0;
    if (_selectedCategories.isNotEmpty) n++;
    if (_selectedSource != null) n++;
    if (_amountRange != 'all') n++;
    if (_sortBy != 'date_desc') n++;
    if (_jqlCtrl.text.trim().isNotEmpty) n++;
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = widget.controller;
    final subTab = c.recordsSubTab;
    final month = c.state.month;
    final monthRecords = c.records.where((r) => r.date.startsWith(month)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final summary = Pay.summarize(
      c.records,
      month,
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );
    final monthTasks = c.tasksForMonth(month);
    final monthExpenses = c.expensesForMonth(month);

    final headerTitle = subTab == 0
        ? tr.logsTitle
        : subTab == 1
            ? tr.t('Tasks & SMS Log', '待办与短信日志', '待辦與簡訊日誌')
            : tr.segExpenses;
    final addLabel = subTab == 0
        ? tr.btnAddLog
        : subTab == 1
            ? tr.t('Add Task', '新增待办', '新增待辦')
            : tr.btnAddExpense;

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
                      child: EfSectionHeader(title: headerTitle),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 108,
                      child: EfChamferButton(
                        label: addLabel,
                        icon: Icons.add_sharp,
                        style: EfActionStyle.primary,
                        height: 38,
                        onTap: () {
                          if (subTab == 0) {
                            showRecordEditorSheet(context, c);
                          } else if (subTab == 1) {
                            _showAddTaskDialog(context, pal, tr, c);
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
                  columns: 3,
                  itemHeight: 36,
                  selected: subTab,
                  options: [
                    (0, tr.segShiftLogs),
                    (1, tr.t('Tasks', '待办', '待辦')),
                    (2, tr.segExpenses),
                  ],
                  onSelected: (v) => c.setRecordsSubTab(v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: EfMonthNavigator(controller: c),
              ),
              if (subTab == 0) ...[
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
              ] else if (subTab == 1) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: _buildTaskStrip(pal, tr, c, monthTasks),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: EfChamferButton(
                          label: _syncingSms
                              ? tr.t('Reading...', '读取中...', '讀取中...')
                              : tr.t('Sync SMS', '读取短信', '讀取簡訊'),
                          icon: Icons.sms_outlined,
                          style: EfActionStyle.primary,
                          height: 38,
                          onTap: _syncingSms
                              ? null
                              : () => _syncDeviceSms(context, tr, c),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: EfChamferButton(
                          label: tr.t('Paste SMS', '粘贴短信', '貼上簡訊'),
                          icon: Icons.content_paste_go_outlined,
                          style: EfActionStyle.secondary,
                          height: 38,
                          onTap: () => _showPasteSmsDialog(context, pal, tr, c),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 102,
                        child: EfChamferButton(
                          label: 'Tasks',
                          icon: Icons.open_in_new_sharp,
                          style: EfActionStyle.secondary,
                          height: 38,
                          onTap: () => NativeBridge.openGoogleTasks(),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: monthTasks.isEmpty
                      ? _buildEmptyTasks(context, pal, tr, c)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: monthTasks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) => _buildTaskRow(
                            context,
                            pal,
                            tr,
                            c,
                            monthTasks[i],
                          ),
                        ),
                ),
              ] else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: _buildExpenseStrip(
                    pal,
                    tr,
                    summary,
                    c.monthExpenseTotal(month),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: EfChamferButton(
                          label: tr.btnImportCsv,
                          icon: Icons.upload_file_outlined,
                          style: EfActionStyle.primary,
                          height: 36,
                          onTap: () => _showCsvImportDialog(context, pal, tr, c),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        flex: 4,
                        child: EfChamferButton(
                          label: tr.t('Yearly', '年度报告', '年度報告'),
                          icon: Icons.insights_sharp,
                          style: EfActionStyle.secondary,
                          height: 36,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AnnualExpensePage(
                                controller: c,
                                onSelectCategory: (cat) {
                                  setState(() {
                                    _showAllExpenses = true;
                                    _selectedCategories
                                      ..clear()
                                      ..add(cat);
                                  });
                                },
                                onApplyJql: (q) {
                                  setState(() {
                                    _showAllExpenses = true;
                                    _selectedCategories.clear();
                                    _jqlCtrl.text = q;
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _runSampleDedup(context, tr, c),
                        child: Container(
                          width: 38,
                          height: 36,
                          decoration: BoxDecoration(
                            color: pal.subPanel,
                            border: Border.all(color: pal.rule),
                          ),
                          child: Icon(
                            Icons.auto_fix_high_outlined,
                            size: 17,
                            color: pal.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (c.expenses.length > monthExpenses.length || _showAllExpenses)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: EfOptionGrid<bool>(
                      columns: 2,
                      itemHeight: 30,
                      selected: _showAllExpenses,
                      options: [
                        (false, tr.t('This Month (${monthExpenses.length})', '本月 (${monthExpenses.length})', '本月 (${monthExpenses.length})')),
                        (true, tr.t('All Months (${c.expenses.length})', '全部月份 (${c.expenses.length})', '全部月份 (${c.expenses.length})')),
                      ],
                      onSelected: (v) => setState(() => _showAllExpenses = v),
                    ),
                  ),
                ..._buildExpenseFilterAndList(context, pal, tr, c, monthExpenses),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildExpenseFilterAndList(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    List<ExpenseRecord> monthExpenses,
  ) {
    final baseList = _showAllExpenses ? c.expenses : monthExpenses;

    // 1. Visual filters (category multi-select, source, amount range, keyword)
    Iterable<ExpenseRecord> filtered = baseList;
    if (_selectedCategories.isNotEmpty) {
      filtered = filtered.where((e) => _selectedCategories.contains(e.effectiveCategory));
    }
    if (_selectedSource != null) {
      filtered = filtered.where((e) => e.source == _selectedSource);
    }
    if (_amountRange == 'lt20') {
      filtered = filtered.where((e) => e.amount < 20.0);
    } else if (_amountRange == '20_100') {
      filtered = filtered.where((e) => e.amount >= 20.0 && e.amount <= 100.0);
    } else if (_amountRange == 'gte100') {
      filtered = filtered.where((e) => e.amount > 100.0);
    }
    final kw = _searchCtrl.text.trim().toLowerCase();
    if (kw.isNotEmpty) {
      filtered = filtered.where((e) {
        final hay = '${e.title} ${e.counterparty} ${e.note} ${e.source} ${e.effectiveCategory.zhLabel} ${e.effectiveCategory.enLabel}'.toLowerCase();
        return hay.contains(kw);
      });
    }

    // 2. Optional Advanced JQL filter
    final jqlText = _jqlCtrl.text.trim();
    final jqlRes = ExpenseJql.query(filtered.toList(), jqlText);
    final displayed = List<ExpenseRecord>.from(jqlRes.items);

    // 3. Sort
    if (_sortBy == 'amount_desc') {
      displayed.sort((a, b) => b.amountCents.compareTo(a.amountCents));
    } else if (_sortBy == 'amount_asc') {
      displayed.sort((a, b) => a.amountCents.compareTo(b.amountCents));
    } else {
      displayed.sort((a, b) {
        final cmp = b.date.compareTo(a.date);
        return cmp != 0 ? cmp : b.time.compareTo(a.time);
      });
    }

    // Count per category in current scope
    final catCounts = <ExpenseCategory, int>{};
    for (final e in baseList) {
      final cat = e.effectiveCategory;
      catCounts[cat] = (catCounts[cat] ?? 0) + 1;
    }
    final activeCats = ExpenseCategory.values
        .where((cat) => (catCounts[cat] ?? 0) > 0 || _selectedCategories.contains(cat))
        .toList();

    final filterCount = _activeFilterCount;

    return [
      // Clean Search + Mobile Visual Filter Button
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: pal.panel,
                      border: Border.all(
                        color: jqlRes.error != null ? pal.danger : pal.rule,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 9),
                        Icon(Icons.search_sharp, size: 16, color: pal.ink2),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(fontSize: 12, color: pal.ink),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 8),
                              hintText: tr.t(
                                'Search merchant, item, or note...',
                                '搜索商户、商品或备注...',
                                '搜尋商戶、商品或備註...',
                              ),
                              hintStyle: TextStyle(fontSize: 11.5, color: pal.ink2),
                            ),
                          ),
                        ),
                        if (_searchCtrl.text.isNotEmpty)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _searchCtrl.clear()),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 7),
                              child: Icon(Icons.close_sharp, size: 15, color: pal.ink2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showExpenseFilterSheet(context, pal, tr, baseList),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: filterCount > 0 ? pal.signal : pal.panel,
                      border: Border.all(
                        color: filterCount > 0 ? pal.ink : pal.rule,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_sharp,
                          size: 15,
                          color: filterCount > 0 ? pal.onSignal : pal.ink,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          filterCount > 0
                              ? '${tr.t('Filter', '筛选', '篩選')} ($filterCount)'
                              : tr.t('Filter', '筛选', '篩選'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: filterCount > 0 ? pal.onSignal : pal.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (jqlRes.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'JQL: ${jqlRes.error}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: pal.danger,
                  ),
                ),
              ),
          ],
        ),
      ),
      // Horizontal Icon-Badged Category Quick Chips
      if (activeCats.isNotEmpty)
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            children: [
              _catChip(
                pal,
                label: tr.t('All (${baseList.length})', '全部 (${baseList.length})', '全部 (${baseList.length})'),
                selected: _selectedCategories.isEmpty,
                accent: pal.signal,
                icon: Icons.apps_sharp,
                onTap: () => setState(() => _selectedCategories.clear()),
              ),
              for (final cat in activeCats) ...[
                const SizedBox(width: 6),
                _catChip(
                  pal,
                  label: '${tr.en ? cat.enLabel : cat.zhShort} (${catCounts[cat] ?? 0})',
                  selected: _selectedCategories.contains(cat),
                  accent: Color(cat.colorHex),
                  icon: expenseCategoryIcon(cat),
                  onTap: () => setState(() {
                    if (_selectedCategories.contains(cat)) {
                      _selectedCategories.remove(cat);
                    } else {
                      _selectedCategories.add(cat);
                    }
                  }),
                ),
              ],
            ],
          ),
        ),
      const SizedBox(height: 4),
      Expanded(
        child: displayed.isEmpty
            ? (baseList.isEmpty
                ? _buildEmptyExpenses(context, pal, tr, c)
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr.t(
                              'No matching bills for current filters.',
                              '当前筛选条件下没有匹配的账单。',
                              '當前篩選條件下沒有符合的帳單。',
                            ),
                            style: TextStyle(fontSize: 12, color: pal.ink2),
                          ),
                          if (filterCount > 0 || _searchCtrl.text.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => setState(() {
                                _searchCtrl.clear();
                                _jqlCtrl.clear();
                                _selectedCategories.clear();
                                _selectedSource = null;
                                _amountRange = 'all';
                                _sortBy = 'date_desc';
                              }),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: pal.panel,
                                  border: Border.all(color: pal.ink),
                                ),
                                child: Text(
                                  tr.t('Reset Filters', '重置全部筛选', '重設全部篩選'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: pal.ink,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ))
            : _sortBy == 'date_desc'
                ? _buildGroupedExpenseList(context, pal, tr, c, displayed)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: displayed.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _buildExpenseRow(
                      context,
                      pal,
                      tr,
                      c,
                      displayed[i],
                    ),
                  ),
      ),
    ];
  }

  Widget _buildGroupedExpenseList(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    List<ExpenseRecord> items,
  ) {
    final groups = <String, List<ExpenseRecord>>{};
    for (final e in items) {
      groups.putIfAbsent(e.date, () => []).add(e);
    }
    final dates = groups.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: dates.length,
      itemBuilder: (context, idx) {
        final dateKey = dates[idx];
        final dayItems = groups[dateKey]!;
        final daySpend = dayItems
            .where((e) => e.status != ExpenseStatus.refunded && e.amount > 0)
            .fold<double>(0.0, (s, e) => s + e.amount);

        return Padding(
          padding: EdgeInsets.only(top: idx == 0 ? 2 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date Group Header (AI记账-inspired adapted to Endfield Swiss-Industrial)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
                child: Row(
                  children: [
                    Container(width: 3, height: 11, color: pal.ink),
                    const SizedBox(width: 6),
                    Text(
                      _formatDateGroupHeader(dateKey, tr),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: pal.ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      tr.en
                          ? 'Out ${Pay.money(daySpend)}'
                          : '支 ${Pay.money(daySpend)}',
                      style: EfMono.num(11, weight: FontWeight.w700, color: pal.ink2),
                    ),
                  ],
                ),
              ),
              for (int i = 0; i < dayItems.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _buildExpenseRow(context, pal, tr, c, dayItems[i]),
              ],
            ],
          ),
        );
      },
    );
  }

  String _formatDateGroupHeader(String dateKey, S tr) {
    final dt = DateTime.tryParse(dateKey);
    if (dt == null) return dateKey;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;

    if (tr.en) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      const wds = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final suffix = diff == 0 ? 'Today' : diff == 1 ? 'Yesterday' : wds[dt.weekday - 1];
      return '${months[dt.month - 1]} ${dt.day} · $suffix';
    }
    const wdsZh = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final suffix = diff == 0 ? '今天' : diff == 1 ? '昨天' : wdsZh[dt.weekday - 1];
    return '${dt.month}月${dt.day}日 $suffix';
  }

  Widget _catChip(
    EndShiftColors pal, {
    required String label,
    required bool selected,
    required Color accent,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? pal.ink : pal.panel,
          border: Border.all(color: selected ? pal.ink : pal.rule),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: selected ? pal.signal : accent),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? pal.panel : pal.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExpenseFilterSheet(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    List<ExpenseRecord> baseList,
  ) {
    final tmpCats = Set<ExpenseCategory>.from(_selectedCategories);
    String? tmpSource = _selectedSource;
    String tmpRange = _amountRange;
    String tmpSort = _sortBy;
    final tmpJqlCtrl = TextEditingController(text: _jqlCtrl.text);
    bool showAdvancedJql = _jqlCtrl.text.trim().isNotEmpty;

    final sources = <String>{
      'WeChat Pay',
      'Alipay',
      for (final e in baseList)
        if (e.source.isNotEmpty) e.source,
    }.toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: pal.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              16 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: EfSectionHeader(
                          title: tr.t('Filter & Sort Bills', '账单筛选与排序', '帳單篩選與排序'),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Icon(Icons.close_sharp, size: 20, color: pal.ink2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 1. Categories (Multi-select with icons)
                  Text(
                    tr.t('Categories (multi-select)', '消费分类（可多选）', '消費分類（可多選）'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pal.ink2),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final cat in ExpenseCategory.values)
                        _catChip(
                          pal,
                          label: tr.en ? cat.enLabel : cat.zhShort,
                          selected: tmpCats.contains(cat),
                          accent: Color(cat.colorHex),
                          icon: expenseCategoryIcon(cat),
                          onTap: () => setSheet(() {
                            if (tmpCats.contains(cat)) {
                              tmpCats.remove(cat);
                            } else {
                              tmpCats.add(cat);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 2. Payment Source
                  Text(
                    tr.t('Payment Platform', '支付平台', '支付平台'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pal.ink2),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _filterPill(
                        pal,
                        label: tr.t('All', '全部', '全部'),
                        selected: tmpSource == null,
                        onTap: () => setSheet(() => tmpSource = null),
                      ),
                      for (final src in sources)
                        _filterPill(
                          pal,
                          label: _localizedSource(tr, src),
                          selected: tmpSource == src,
                          onTap: () => setSheet(() => tmpSource = tmpSource == src ? null : src),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 3. Amount Range
                  Text(
                    tr.t('Amount Range', '金额区间', '金額區間'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pal.ink2),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final item in [
                        ('all', tr.t('Any', '不限', '不限')),
                        ('lt20', '< ¥20'),
                        ('20_100', '¥20 – ¥100'),
                        ('gte100', '> ¥100'),
                      ])
                        _filterPill(
                          pal,
                          label: item.$2,
                          selected: tmpRange == item.$1,
                          onTap: () => setSheet(() => tmpRange = item.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 4. Sort
                  Text(
                    tr.t('Sort Order', '排序方式', '排序方式'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pal.ink2),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final item in [
                        ('date_desc', tr.t('Newest First', '按时间最新', '按時間最新')),
                        ('amount_desc', tr.t('Highest Amount', '金额从高到低', '金額由高到低')),
                        ('amount_asc', tr.t('Lowest Amount', '金额从低到高', '金額由低到高')),
                      ])
                        _filterPill(
                          pal,
                          label: item.$2,
                          selected: tmpSort == item.$1,
                          onTap: () => setSheet(() => tmpSort = item.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 5. Collapsible Advanced JQL
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setSheet(() => showAdvancedJql = !showAdvancedJql),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: pal.subPanel,
                        border: Border.all(color: pal.rule),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.code_sharp, size: 15, color: pal.ink2),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              tr.t('Advanced JQL Query (Optional)', '高级 JQL 语法（可选）', '進階 JQL 語法（可選）'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: pal.ink,
                              ),
                            ),
                          ),
                          Icon(
                            showAdvancedJql ? Icons.expand_less_sharp : Icons.expand_more_sharp,
                            size: 18,
                            color: pal.ink2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showAdvancedJql) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: tmpJqlCtrl,
                      style: EfMono.num(11.5, weight: FontWeight.w600, color: pal.ink),
                      decoration: InputDecoration(
                        hintText: 'category = 餐饮 AND amount >= 20',
                        hintStyle: TextStyle(fontSize: 11, color: pal.ink2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final ex in ExpenseJql.quickExamples)
                          GestureDetector(
                            onTap: () => setSheet(() => tmpJqlCtrl.text = ex),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: pal.subPanel,
                                border: Border.all(color: pal.rule),
                              ),
                              child: Text(
                                ex,
                                style: TextStyle(fontSize: 9.5, color: pal.ink),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: EfChamferButton(
                          label: tr.t('Reset', '重置', '重設'),
                          style: EfActionStyle.secondary,
                          height: 40,
                          onTap: () {
                            setState(() {
                              _selectedCategories.clear();
                              _selectedSource = null;
                              _amountRange = 'all';
                              _sortBy = 'date_desc';
                              _jqlCtrl.clear();
                            });
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: EfChamferButton(
                          label: tr.t('Apply Filters', '应用筛选', '套用篩選'),
                          style: EfActionStyle.primary,
                          height: 40,
                          onTap: () {
                            setState(() {
                              _selectedCategories
                                ..clear()
                                ..addAll(tmpCats);
                              _selectedSource = tmpSource;
                              _amountRange = tmpRange;
                              _sortBy = tmpSort;
                              _jqlCtrl.text = tmpJqlCtrl.text.trim();
                            });
                            Navigator.pop(ctx);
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
      ),
    );
  }

  Widget _filterPill(
    EndShiftColors pal, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? pal.ink : pal.subPanel,
          border: Border.all(color: selected ? pal.ink : pal.rule),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? pal.panel : pal.ink,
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

  Widget _buildTaskStrip(
    EndShiftColors pal,
    S tr,
    AppController c,
    List<TaskItem> monthTasks,
  ) {
    final todayCount = c.todayTasks().where((t) => !t.done).length;
    final pendingCount = monthTasks.where((t) => !t.done).length;
    final doneCount = monthTasks.where((t) => t.done).length;
    final smsCount = monthTasks.where((t) => t.source == 'sms').length;
    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: _stripItem(
              pal,
              tr.t('Today', '今日待办', '今日待辦'),
              '$todayCount',
              todayCount > 0,
            ),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(
              pal,
              tr.t('Pending', '本月未完', '本月未完'),
              '$pendingCount',
              false,
            ),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(
              pal,
              tr.t('Done', '已完成', '已完成'),
              '$doneCount',
              false,
            ),
          ),
          _vRule(pal),
          Expanded(
            child: _stripItem(
              pal,
              tr.t('From SMS', '短信提取', '簡訊提取'),
              '$smsCount',
              false,
            ),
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

  Widget _buildEmptyTasks(BuildContext context, EndShiftColors pal, S tr, AppController c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: EfEmpty(
          text: tr.t('No Tasks This Month', '本月暂无待办事项', '本月暫無待辦事項'),
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                tr.t(
                  'Read on-device SMS to automatically extract parcel pickup codes, train/flight tickets, bills, and appointments — or add tasks manually.',
                  '支持读取本机短信自动提取取件码、车票航班、账单还款与预约提醒（全程本地解析），也可手动新增或粘贴短信提取。',
                  '支援讀取本機簡訊自動提取取件碼、車票航班、帳單還款與預約提醒（全程本地解析），也可手動新增或貼上簡訊提取。',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: pal.ink2, height: 1.45),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 210,
                child: EfChamferButton(
                  label: tr.t('Sync Recent SMS', '读取近 7 天短信', '讀取近 7 天簡訊'),
                  icon: Icons.sms_outlined,
                  style: EfActionStyle.primary,
                  height: 40,
                  onTap: () => _syncDeviceSms(context, tr, c),
                ),
              ),
            ],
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

  Future<void> _syncDeviceSms(BuildContext context, S tr, AppController c) async {
    setState(() => _syncingSms = true);
    final (resp, parsed) = await c.syncTasksFromDeviceSms(days: 7);
    if (mounted) setState(() => _syncingSms = false);
    if (!context.mounted) return;

    String msg;
    if (resp.permissionDenied) {
      msg = tr.t(
        'SMS permission denied. Grant SMS access in system settings or use Paste SMS.',
        '未获得短信读取权限，请在系统设置开启或使用“粘贴短信”提取。',
        '未獲得簡訊讀取權限，請在系統設定開啟或使用「貼上簡訊」提取。',
      );
    } else if (!resp.ok || parsed == null) {
      msg = tr.t(
        'Could not read SMS on this device. Try Paste SMS instead.',
        '当前设备无法直接读取短信，请改用“粘贴短信”提取。',
        '目前裝置無法直接讀取簡訊，請改用「貼上簡訊」提取。',
      );
    } else if (parsed.addedCount == 0) {
      msg = tr.t(
        'Scanned ${parsed.scannedCount} SMS: no new actionable tasks found.',
        '已扫描 ${parsed.scannedCount} 条短信，未发现新的快递/车票/账单/预约待办。',
        '已掃描 ${parsed.scannedCount} 則簡訊，未發現新的快遞/車票/帳單/預約待辦。',
      );
    } else {
      msg = tr.t(
        'Scanned ${parsed.scannedCount} SMS → added ${parsed.addedCount} tasks (${parsed.skippedDuplicateCount} duplicates skipped)',
        '已扫描 ${parsed.scannedCount} 条短信 → 新增 ${parsed.addedCount} 条待办（去重 ${parsed.skippedDuplicateCount} 条）',
        '已掃描 ${parsed.scannedCount} 則簡訊 → 新增 ${parsed.addedCount} 筆待辦（去重 ${parsed.skippedDuplicateCount} 筆）',
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _deleteTaskWithUndo(
    BuildContext context,
    S tr,
    AppController c,
    TaskItem task,
  ) {
    final removed = c.deleteTask(task.id);
    if (removed == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(
            removed.source == 'sms'
                ? tr.t(
                    'Dismissed SMS task (will not rescan)',
                    '已删除并忽略该短信，下次读取不会重复导入',
                    '已刪除並忽略該簡訊，下次讀取不會重複匯入',
                  )
                : tr.t('Task deleted', '已删除待办', '已刪除待辦'),
          ),
          action: SnackBarAction(
            label: tr.t('Undo', '撤销', '復原'),
            onPressed: () => c.restoreTask(removed),
          ),
        ),
      );
  }

  Widget _buildTaskRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    TaskItem task,
  ) {
    final (catLabel, catColor) = _taskCategoryBadge(pal, tr, task.category);
    final dateShort = task.date.length >= 10 ? task.date.substring(5) : task.date;
    return Dismissible(
      key: ValueKey('rec_task_${task.id}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.35},
      onDismissed: (_) => _deleteTaskWithUndo(context, tr, c, task),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: pal.danger,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.delete_outline_sharp, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              task.source == 'sms'
                  ? tr.t('Ignore', '删除并忽略', '刪除並忽略')
                  : tr.t('Delete', '删除', '刪除'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      child: EfBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: () => c.toggleTaskDone(task.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: task.done ? pal.restAccent : Colors.transparent,
                border: Border.all(
                  color: task.done ? pal.restAccent : pal.ink2,
                  width: 1.4,
                ),
              ),
              child: task.done
                  ? const Icon(Icons.check_sharp, size: 13, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: task.done ? pal.ink2 : pal.ink,
                    decoration: task.done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (task.detail.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    task.detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: pal.ink2, height: 1.35),
                  ),
                ],
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _tag(
                      catLabel,
                      catColor.withValues(alpha: 0.14),
                      catColor,
                      catColor.withValues(alpha: 0.55),
                    ),
                    if (task.source == 'sms')
                      _tag(
                        tr.t('SMS', '短信', '簡訊'),
                        pal.subPanel,
                        pal.ink2,
                        pal.rule,
                      ),
                    Text(
                      task.time.isNotEmpty ? '$dateShort ${task.time}' : dateShort,
                      style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => _deleteTaskWithUndo(context, tr, c, task),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_sharp, size: 15, color: pal.ink2),
            ),
          ),
        ],
      ),
      ),
    );
  }

  (String, Color) _taskCategoryBadge(
    EndShiftColors pal,
    S tr,
    TaskCategory cat,
  ) {
    switch (cat) {
      case TaskCategory.pickup:
        return (tr.t('Parcel', '取件', '取件'), pal.weatherSun);
      case TaskCategory.travel:
        return (tr.t('Travel', '出行', '出行'), pal.weatherRain);
      case TaskCategory.bill:
        return (tr.t('Bill', '账单', '帳單'), pal.danger);
      case TaskCategory.schedule:
        return (tr.t('Schedule', '预约', '預約'), pal.restAccent);
      case TaskCategory.general:
        return (tr.t('Task', '待办', '待辦'), pal.ink2);
    }
  }

  void _showAddTaskDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final titleCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    final timeCtrl = TextEditingController();
    String dateStr = Pay.dateKey(DateTime.now());
    TaskCategory category = TaskCategory.general;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Dialog(
          backgroundColor: pal.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: pal.ink),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EfSectionHeader(
                  title: tr.t('Add Daily Task', '新增待办事项', '新增待辦事項'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  style: TextStyle(color: pal.ink, fontSize: 13.5),
                  decoration: InputDecoration(
                    labelText: tr.t('Task Title', '事项标题', '事項標題'),
                    hintText: tr.t(
                      'e.g. Pick up parcel 4-2-1088',
                      '例如：取顺丰快递 4-2-1088 / 晚班交接',
                      '例如：取順豐快遞 4-2-1088 / 晚班交接',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        initialValue: dateStr,
                        style: EfMono.num(13, color: pal.ink),
                        decoration: InputDecoration(labelText: tr.fieldDate),
                        onChanged: (v) => dateStr = v.trim(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: timeCtrl,
                        style: EfMono.num(13, color: pal.ink),
                        decoration: InputDecoration(
                          labelText: tr.t('Time', '时间', '時間'),
                          hintText: '18:30',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: detailCtrl,
                  style: TextStyle(color: pal.ink, fontSize: 12.5),
                  decoration: InputDecoration(
                    labelText: tr.t('Notes (optional)', '备注（可选）', '備註（可選）'),
                  ),
                ),
                const SizedBox(height: 10),
                EfOptionGrid<TaskCategory>(
                  columns: 3,
                  itemHeight: 34,
                  selected: category,
                  options: [
                    (TaskCategory.general, tr.t('Task', '待办', '待辦')),
                    (TaskCategory.pickup, tr.t('Parcel', '取件', '取件')),
                    (TaskCategory.travel, tr.t('Travel', '出行', '出行')),
                    (TaskCategory.bill, tr.t('Bill', '账单', '帳單')),
                    (TaskCategory.schedule, tr.t('Schedule', '预约', '預約')),
                  ],
                  onSelected: (v) => setDlgState(() => category = v),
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
                          final title = titleCtrl.text.trim();
                          final normDate = AppController.normalizeDateKey(dateStr) ??
                              Pay.dateKey(DateTime.now());
                          if (title.isNotEmpty) {
                            c.addTask(
                              title: title,
                              detail: detailCtrl.text.trim(),
                              date: normDate,
                              time: timeCtrl.text.trim(),
                              category: category,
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

  void _showPasteSmsDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final smsCtrl = TextEditingController();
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
                title: tr.t('Extract Tasks from SMS', '粘贴短信提取待办', '貼上簡訊提取待辦'),
              ),
              const SizedBox(height: 8),
              Text(
                tr.t(
                  'Paste one or more SMS messages (parcel pickup codes, 12306/flight alerts, bills, appointments). Verification codes are automatically ignored.',
                  '粘贴一条或多条短信（快递取件码、12306/航班、账单还款、预约提醒），验证码会自动忽略。',
                  '貼上一則或多則簡訊（快遞取件碼、12306/航班、帳單還款、預約提醒），驗證碼會自動忽略。',
                ),
                style: TextStyle(fontSize: 11, color: pal.ink2, height: 1.4),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: smsCtrl,
                maxLines: 6,
                style: TextStyle(fontSize: 12, color: pal.ink, height: 1.4),
                decoration: InputDecoration(
                  hintText: tr.t(
                    'e.g. [Cainiao] Parcel arrived, pickup code 4-2-1088',
                    '例如：【菜鸟驿站】您的包裹已到站，请凭取件码 4-2-1088 领取',
                    '例如：【菜鳥驛站】您的包裹已到站，請憑取件碼 4-2-1088 領取',
                  ),
                  hintStyle: TextStyle(fontSize: 11, color: pal.ink2),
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
                        if (clip?.text != null) smsCtrl.text = clip!.text!;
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
                        final res = c.importTasksFromText(smsCtrl.text);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.addedCount > 0
                                  ? tr.t(
                                      'Extracted ${res.addedCount} tasks (${res.skippedDuplicateCount} duplicates skipped)',
                                      '已提取 ${res.addedCount} 条待办（跳过重复 ${res.skippedDuplicateCount} 条）',
                                      '已提取 ${res.addedCount} 筆待辦（略過重複 ${res.skippedDuplicateCount} 筆）',
                                    )
                                  : tr.t(
                                      'No actionable task detected in the pasted text.',
                                      '未在粘贴内容中识别到可执行的待办（取件码/行程/账单/预约）。',
                                      '未在貼上內容中識別到可執行的待辦（取件碼/行程/帳單/預約）。',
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

  String _localizedSource(S tr, String raw) {
    if (tr.en) return raw;
    switch (raw) {
      case 'WeChat Pay':
        return tr.t('WeChat Pay', '微信支付', '微信支付');
      case 'Alipay':
        return tr.t('Alipay', '支付宝', '支付寶');
      case 'UnionPay':
        return tr.t('UnionPay', '云闪付', '雲閃付');
      case 'Douyin':
        return tr.t('Douyin', '抖音', '抖音');
      case 'Taobao':
        return tr.t('Taobao', '淘宝', '淘寶');
      case 'Manual':
        return tr.t('Manual', '手动', '手動');
      default:
        return raw;
    }
  }

  Widget _buildExpenseRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    ExpenseRecord exp,
  ) {
    final isRefunded = exp.status == ExpenseStatus.refunded;
    final isMerged = exp.status == ExpenseStatus.merged;
    final isRepurchase = exp.status == ExpenseStatus.repurchase;
    final cat = exp.effectiveCategory;
    final catColor = Color(cat.colorHex);

    String statusTag = '';
    if (isMerged) statusTag = tr.t('Merged', '跨平台合并', '跨平台合併');
    if (isRefunded) statusTag = tr.t('Refunded', '已退款冲销', '已退款沖銷');
    if (isRepurchase) statusTag = tr.t('Repurchase', '退款后重购', '退款後重購');

    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => _showExpenseDetailSheet(context, pal, tr, c, exp),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ExpenseCategoryIconBox(
            category: cat,
            size: 38,
            iconSize: 19,
          ),
          const SizedBox(width: 11),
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
                    _tag(
                      tr.en ? cat.enLabel : cat.zhShort,
                      catColor.withValues(alpha: 0.14),
                      catColor,
                      catColor.withValues(alpha: 0.45),
                    ),
                    _tag(
                      _localizedSource(tr, exp.source),
                      pal.subPanel,
                      pal.ink2,
                      pal.rule,
                    ),
                    if (statusTag.isNotEmpty)
                      _tag(
                        statusTag,
                        isRefunded ? pal.subPanel : pal.signal,
                        isRefunded ? pal.ink2 : pal.onSignal,
                        isRefunded ? pal.rule : pal.signal,
                      ),
                    if (exp.time.isNotEmpty)
                      Text(
                        exp.time,
                        style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                      ),
                  ],
                ),
                if (exp.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    exp.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: pal.restAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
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
                  14.5,
                  weight: FontWeight.w900,
                  color: isRefunded ? pal.ink2 : pal.ink,
                ),
              ),
              if (isRefunded && exp.originalAmount > 0)
                Text(
                  '${tr.t('Orig', '原价', '原價')} ${Pay.money(exp.originalAmount)}',
                  style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 0.2),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Google Pay 风格收据详情弹窗（终末地工业化改造 + 1 键改分类）
  void _showExpenseDetailSheet(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    ExpenseRecord exp,
  ) {
    ExpenseCategory currentCat = exp.effectiveCategory;
    final isRefunded = exp.status == ExpenseStatus.refunded;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: pal.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr.t('TRANSACTION RECEIPT', '账单收据详情', '帳單收據詳情'),
                        style: EfMono.tag(10.5, weight: FontWeight.w800, color: pal.ink2),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Icon(Icons.close_sharp, size: 20, color: pal.ink2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Centered Hero Emblem + Merchant + Big Amount (Google Pay style)
                  Center(
                    child: ExpenseCategoryIconBox(
                      category: currentCat,
                      size: 56,
                      iconSize: 28,
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    exp.counterparty.isNotEmpty ? exp.counterparty : exp.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: pal.ink,
                    ),
                  ),
                  if (exp.counterparty.isNotEmpty && exp.counterparty != exp.title) ...[
                    const SizedBox(height: 3),
                    Text(
                      exp.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: pal.ink2),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      isRefunded ? '¥0.00' : '-${Pay.money(exp.amount)}',
                      style: EfMono.num(
                        32,
                        weight: FontWeight.w900,
                        color: isRefunded ? pal.ink2 : pal.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      '${exp.date}${exp.time.isNotEmpty ? ' · ${exp.time}' : ''}',
                      style: EfMono.num(11.5, weight: FontWeight.w600, color: pal.ink2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Structured Receipt Breakdown Card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pal.subPanel,
                      border: Border.all(color: pal.rule),
                    ),
                    child: Column(
                      children: [
                        _receiptMetaRow(
                          pal,
                          tr.t('Platform', '支付渠道', '支付管道'),
                          _localizedSource(tr, exp.source),
                        ),
                        if (exp.orderId.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          _receiptMetaRow(
                            pal,
                            tr.t('Order No.', '交易单号', '交易單號'),
                            exp.orderId,
                          ),
                        ],
                        if (exp.note.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          _receiptMetaRow(
                            pal,
                            tr.t('Note', '对账备注', '對帳備註'),
                            exp.note,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // 1-Tap Category Override Grid (All 8 categories with icons & colors)
                  Text(
                    tr.t('Tap to Reassign Category', '点击一键修改分类', '點擊一鍵修改分類'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: pal.ink2),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 1.55,
                    children: [
                      for (final cat in ExpenseCategory.values)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setSheet(() => currentCat = cat);
                            c.updateExpenseCategory(exp.id, cat);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: currentCat == cat
                                  ? Color(cat.colorHex).withValues(alpha: 0.18)
                                  : pal.subPanel,
                              border: Border.all(
                                color: currentCat == cat
                                    ? Color(cat.colorHex)
                                    : pal.rule,
                                width: currentCat == cat ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  expenseCategoryIcon(cat),
                                  size: 16,
                                  color: Color(cat.colorHex),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tr.en ? cat.enLabel : cat.zhShort,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: currentCat == cat
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                    color: pal.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: EfChamferButton(
                          label: tr.t('Delete Bill', '删除账单', '刪除帳單'),
                          icon: Icons.delete_outline_sharp,
                          style: EfActionStyle.secondary,
                          height: 40,
                          onTap: () {
                            c.deleteExpense(exp.id);
                            Navigator.pop(ctx);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: EfChamferButton(
                          label: tr.t('Done', '完成', '完成'),
                          style: EfActionStyle.primary,
                          height: 40,
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _receiptMetaRow(EndShiftColors pal, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(fontSize: 11, color: pal.ink2, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: EfMono.num(11, weight: FontWeight.w700, color: pal.ink),
          ),
        ),
      ],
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
                  '${tr.t('OT', '加班', '加班')} +${Pay.durationText(calc.otMinutes)}',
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
    String? pickedName;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Dialog(
          backgroundColor: pal.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: pal.ink),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EfSectionHeader(title: tr.btnImportCsv),
                const SizedBox(height: 8),
                Text(
                  tr.t(
                    'Pick a CSV file from storage (auto-decodes UTF-8 / GB18030) or paste WeChat Pay, Alipay, UnionPay, Douyin, or Taobao CSV rows.',
                    '支持直接选择手机里的 CSV 账单文件（自动兼容微信/支付宝 UTF-8 与 GBK 编码），或粘贴账单文本自动去重与退款冲销。',
                    '支援直接選擇手機裡的 CSV 帳單檔案（自動相容微信/支付寶 UTF-8 與 GBK 編碼），或貼上帳單文字自動去重與退款沖銷。',
                  ),
                  style: TextStyle(fontSize: 11, color: pal.ink2, height: 1.4),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: EfChamferButton(
                        label: tr.t('Pick File', '选择文件', '選擇檔案'),
                        icon: Icons.folder_open_outlined,
                        style: EfActionStyle.secondary,
                        height: 36,
                        onTap: () async {
                          final picked = await NativeBridge.pickTextFile();
                          if (picked.ok && picked.content.isNotEmpty) {
                            csvCtrl.text = picked.content;
                            setDlgState(() => pickedName = picked.name);
                          } else if (!picked.cancelled && ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  picked.error ??
                                      tr.t('Failed to read file', '文件读取失败', '檔案讀取失敗'),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EfChamferButton(
                        label: tr.t('Paste', '粘贴剪贴板', '貼上剪貼簿'),
                        icon: Icons.content_paste_outlined,
                        style: EfActionStyle.secondary,
                        height: 36,
                        onTap: () async {
                          final clip = await Clipboard.getData(Clipboard.kTextPlain);
                          if (clip?.text != null) {
                            csvCtrl.text = clip!.text!;
                            setDlgState(() => pickedName = null);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (pickedName != null && pickedName!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${tr.t('Selected', '已选文件', '已選檔案')}: $pickedName',
                    style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: csvCtrl,
                  maxLines: 5,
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
                        label: tr.cancel,
                        style: EfActionStyle.secondary,
                        height: 40,
                        onTap: () => Navigator.pop(ctx),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EfChamferButton(
                        label: tr.confirm,
                        style: EfActionStyle.primary,
                        height: 40,
                        onTap: () {
                          final text = csvCtrl.text.trim();
                          if (text.isEmpty) return;
                          final res = c.importExpensesCsv(text);
                          Navigator.pop(ctx);
                          final totalTouched = res.addedCount +
                              res.crossMergedCount +
                              res.duplicateSkippedCount +
                              res.refundOffsetCount +
                              res.repurchaseKeptCount;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                totalTouched == 0
                                    ? tr.t(
                                        'No valid CSV rows recognized. Check date/amount columns.',
                                        '未识别到有效账单行，请确认 CSV 包含时间与金额列。',
                                        '未識別到有效帳單列，請確認 CSV 包含時間與金額欄。',
                                      )
                                    : tr.t(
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
                EfSectionHeader(title: tr.btnAddExpense),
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
                  options: [
                    for (final s in sources) (s, _localizedSource(tr, s)),
                  ],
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
