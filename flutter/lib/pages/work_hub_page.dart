import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/tokens.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';
import '../widgets/endfield_widgets.dart';
import '../widgets/ef_hub_shell.dart';
import '../widgets/calendar_card.dart';
import 'records_page.dart';
import 'stats_page.dart';

/// EndShift v4.1 · 工时中枢（终末地工业切角终端 · 支持右滑/系统返回手势 + 兄弟模块横切）
class WorkHubPage extends StatelessWidget {
  final AppController controller;
  const WorkHubPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = controller;

    final modules = [
      EfHubModuleSpec(
        id: 1,
        code: '01',
        shortLabel: tr.t('Logs', '工时', '工時'),
        fullTitle: tr.t('Shift Logs', '工时明细', '工時明細'),
      ),
      EfHubModuleSpec(
        id: 2,
        code: '02',
        shortLabel: tr.t('Calendar', '月历', '月曆'),
        fullTitle: tr.t('Calendar & Roster', '月历与排班', '月曆與排班'),
      ),
      EfHubModuleSpec(
        id: 3,
        code: '03',
        shortLabel: tr.t('Tasks', '待办', '待辦'),
        fullTitle: tr.t('Tasks & SMS Log', '每日待办与短信', '每日待辦與簡訊'),
      ),
      EfHubModuleSpec(
        id: 4,
        code: '04',
        shortLabel: tr.t('Payroll', '薪资', '薪資'),
        fullTitle: tr.t('Payroll & Tax', '薪资与五险一金', '薪資與五險一金'),
      ),
    ];

    return EfHubShell(
      activeModule: c.workModule,
      hubTitle: tr.t('Work Terminal', '工时中枢', '工時中樞'),
      backLabel: tr.t('WORK HUB', '工时总览', '工時總覽'),
      modules: modules,
      onSelectModule: c.setWorkModule,
      hubBody: _buildIndexHub(context, pal, tr, c),
      moduleBuilder: (mod) => _buildModuleBody(context, pal, tr, c, mod),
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
        return RecordsPage(controller: c, embedded: true, forcedSubTab: 0);
      case 2:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          children: [
            EfMonthNavigator(controller: c),
            const SizedBox(height: 12),
            CalendarCard(controller: c),
          ],
        );
      case 3:
        return RecordsPage(controller: c, embedded: true, forcedSubTab: 1);
      case 4:
        return StatsPage(controller: c, embeddedPayrollOnly: true);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildIndexHub(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final month = c.state.month;
    final monthRecords =
        c.records.where((r) => r.date.startsWith(month)).toList();
    final summary = Pay.summarize(
      c.records,
      month,
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );
    final t = summary.totals;
    final pendingTasks =
        c.tasksForMonth(month).where((task) => !task.done).length;
    final restCount =
        c.state.restDays.where((d) => d.startsWith(month)).length;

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
                  title: tr.t('Work Terminal', '工时中枢', '工時中樞'),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 112,
                child: EfChamferButton(
                  label: tr.btnAddLog,
                  icon: Icons.add_sharp,
                  style: EfActionStyle.primary,
                  height: 36,
                  onTap: () => showRecordEditorSheet(context, c),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          EfMonthNavigator(controller: c),
          const SizedBox(height: 10),
          // 终末地 Console 摘要板：常驻深色顶条 + 高对比度等宽 KPI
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
                          tr.t('WORK TELEMETRY · $month', '考勤与薪资遥测 · $month', '考勤與薪資遙測 · $month'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EfMono.tag(9.5, weight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr.t('${monthRecords.length} SHIFTS', '${monthRecords.length} 班次', '${monthRecords.length} 班次'),
                        style: EfMono.tag(9.5, weight: FontWeight.w800, color: pal.signal),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: _hudMetric(
                          pal,
                          tr.t('Est. Net Pay', '预计实发', '預計實發'),
                          Pay.money(summary.netPay),
                          highlight: true,
                        ),
                      ),
                      Container(width: 1, height: 34, color: pal.rule),
                      Expanded(
                        child: _hudMetric(
                          pal,
                          tr.t('Total Hours', '总工时', '總工時'),
                          Pay.durationText(t.minutes),
                        ),
                      ),
                      Container(width: 1, height: 34, color: pal.rule),
                      Expanded(
                        child: _hudMetric(
                          pal,
                          tr.t('Overtime', '加班合计', '加班合計'),
                          Pay.durationText(t.otMinutes),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                          icon: Icons.access_time_filled_sharp,
                          title: tr.t('Shift Logs', '工时明细', '工時明細'),
                          subtitle: tr.t('Daily clock-in/out & OT edits', '逐日上下班打卡与加班核对', '逐日上下班打卡與加班核對'),
                          metric: tr.t('${monthRecords.length} logs', '${monthRecords.length} 条记录', '${monthRecords.length} 條記錄'),
                          highlightAction: true,
                          onTap: () => c.setWorkModule(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '02',
                          icon: Icons.calendar_month_sharp,
                          title: tr.t('Calendar & Roster', '月历与排班', '月曆與排班'),
                          subtitle: tr.t('Lunar, holidays & rest days', '农历节假、休息日与全屏日历', '農曆節假、休息日與全螢幕日曆'),
                          metric: tr.t('$restCount rest days', '$restCount 天休息', '$restCount 天休息'),
                          onTap: () => c.setWorkModule(2),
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
                          icon: Icons.checklist_rtl_sharp,
                          title: tr.t('Tasks & SMS', '每日待办', '每日待辦'),
                          subtitle: tr.t('Action items & SMS task sync', '取件/行程待办与短信提取', '取件/行程待辦與簡訊擷取'),
                          metric: tr.t('$pendingTasks pending', '$pendingTasks 项待办', '$pendingTasks 項待辦'),
                          highlightAction: pendingTasks > 0,
                          onTap: () => c.setWorkModule(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EfChamferModuleTile(
                          pal: pal,
                          code: '04',
                          icon: Icons.account_balance_wallet_sharp,
                          title: tr.t('Payroll & Tax', '薪资与五险一金', '薪資與五險一金'),
                          subtitle: tr.t('5-insurance, tax & hours chart', '个税/社保扣除与工时分布图', '個稅/社保扣除與工時分佈圖'),
                          metric: Pay.money(summary.netPay),
                          onTap: () => c.setWorkModule(4),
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

  Widget _hudMetric(
    EndShiftColors pal,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: pal.ink2, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Container(
            padding: highlight ? const EdgeInsets.symmetric(horizontal: 5, vertical: 1) : EdgeInsets.zero,
            color: highlight ? pal.signal : Colors.transparent,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: EfMono.num(
                  15,
                  weight: FontWeight.w900,
                  color: highlight ? pal.onSignal : pal.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
