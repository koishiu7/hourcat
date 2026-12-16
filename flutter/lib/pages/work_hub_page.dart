import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/i18n.dart';
import '../widgets/endfield_widgets.dart';
import '../widgets/calendar_card.dart';
import 'records_page.dart';
import 'stats_page.dart';

/// EndShift v4.0 · 工时中枢（Arch Wiki / FRS 模块化下钻：一点进一件事，告别混杂长滑）
class WorkHubPage extends StatelessWidget {
  final AppController controller;
  const WorkHubPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = controller;
    final mod = c.workModule;

    return Scaffold(
      backgroundColor: pal.paper,
      body: EfStageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const EfTriStrip(height: 3),
              if (mod == 0)
                Expanded(child: _buildIndexHub(context, pal, tr, c))
              else ...[
                _buildBreadcrumbBar(pal, tr, c, mod),
                Expanded(child: _buildModuleBody(context, pal, tr, c, mod)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumbBar(
    EndShiftColors pal,
    S tr,
    AppController c,
    int mod,
  ) {
    final titles = {
      1: tr.t('[01] SHIFT LOGS', '[01] 工时明细', '[01] 工時明細'),
      2: tr.t('[02] CALENDAR & ROSTER', '[02] 月历与排班', '[02] 月曆與排班'),
      3: tr.t('[03] TASKS & SMS LOG', '[03] 每日待办与短信', '[03] 每日待辦與簡訊'),
      4: tr.t('[04] PAYROLL & TAX', '[04] 薪资与五险一金', '[04] 薪資與五險一金'),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: pal.panel,
        border: Border(bottom: BorderSide(color: pal.rule)),
      ),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => c.setWorkModule(0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: pal.subPanel,
                border: Border.all(color: pal.rule),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_sharp, size: 13, color: pal.ink),
                  const SizedBox(width: 4),
                  Text(
                    tr.t('Work Hub', '返回工时总览', '返回工時總覽'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: pal.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              titles[mod] ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EfMono.tag(11, weight: FontWeight.w800, color: pal.ink),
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
          const SizedBox(height: 10),
          EfMonthNavigator(controller: c),
          const SizedBox(height: 10),
          // 上半部：本月工时与薪资核心摘要卡
          EfBox(
            padding: const EdgeInsets.all(14),
            showTopAccent: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      tr.t('MONTHLY WORK & PAYROLL', '本月考勤与薪资快照', '本月考勤與薪資快照'),
                      style: EfMono.tag(10, weight: FontWeight.w800, color: pal.ink2),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      color: pal.subPanel,
                      child: Text(
                        tr.t('${monthRecords.length} shifts', '${monthRecords.length} 班次', '${monthRecords.length} 班次'),
                        style: EfMono.tag(9.5, weight: FontWeight.w700, color: pal.ink),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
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
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr.t('MODULES · SELECT ONE TO OPEN', '专项模块 · 点选进入单一视图', '專項模組 · 點選進入單一檢視'),
            style: EfMono.tag(10, weight: FontWeight.w700, color: pal.ink2),
          ),
          const SizedBox(height: 8),
          // 下半部：2×2 FRS 专项模块网格
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _FrsModuleTile(
                          pal: pal,
                          code: '01',
                          icon: Icons.access_time_filled_sharp,
                          accent: pal.signal,
                          title: tr.t('Shift Logs', '工时明细', '工時明細'),
                          subtitle: tr.t('Daily clock-in/out & OT edits', '逐日上下班打卡与加班核对', '逐日上下班打卡與加班核對'),
                          badge: tr.t('${monthRecords.length} logs', '${monthRecords.length} 条', '${monthRecords.length} 條'),
                          onTap: () => c.setWorkModule(1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _FrsModuleTile(
                          pal: pal,
                          code: '02',
                          icon: Icons.calendar_month_sharp,
                          accent: const Color(0xFF0EA5E9),
                          title: tr.t('Calendar & Roster', '月历与排班', '月曆與排班'),
                          subtitle: tr.t('Lunar, holidays & rest days', '农历节假、休息日与全屏日历', '農曆節假、休息日與全螢幕日曆'),
                          badge: tr.t('$restCount rest', '$restCount 天休', '$restCount 天休'),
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
                        child: _FrsModuleTile(
                          pal: pal,
                          code: '03',
                          icon: Icons.checklist_rtl_sharp,
                          accent: const Color(0xFF8B5CF6),
                          title: tr.t('Tasks & SMS', '每日待办', '每日待辦'),
                          subtitle: tr.t('Action items & SMS task sync', '取件/行程待办与短信提取', '取件/行程待辦與簡訊擷取'),
                          badge: tr.t('$pendingTasks open', '$pendingTasks 待办', '$pendingTasks 待辦'),
                          onTap: () => c.setWorkModule(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _FrsModuleTile(
                          pal: pal,
                          code: '04',
                          icon: Icons.account_balance_wallet_sharp,
                          accent: const Color(0xFF10B981),
                          title: tr.t('Payroll & Tax', '薪资与五险一金', '薪資與五險一金'),
                          subtitle: tr.t('5-insurance, tax & hours chart', '个税/社保扣除与工时分布图', '個稅/社保扣除與工時分佈圖'),
                          badge: Pay.money(summary.netPay),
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

class _FrsModuleTile extends StatelessWidget {
  final EndShiftColors pal;
  final String code;
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  const _FrsModuleTile({
    required this.pal,
    required this.code,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return EfBox(
      padding: const EdgeInsets.all(12),
      showTopAccent: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                color: pal.subPanel,
                child: Text(
                  '[$code]',
                  style: EfMono.tag(9.5, weight: FontWeight.w800, color: pal.ink),
                ),
              ),
              const Spacer(),
              Icon(icon, size: 17, color: accent),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: pal.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              color: pal.ink2,
              height: 1.25,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  badge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: EfMono.num(11.5, weight: FontWeight.w800, color: pal.ink),
                ),
              ),
              Icon(Icons.chevron_right_sharp, size: 16, color: pal.ink2),
            ],
          ),
        ],
      ),
    );
  }
}
