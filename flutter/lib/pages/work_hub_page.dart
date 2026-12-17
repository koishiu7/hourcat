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

/// EndShift v4.2 · 「工时」一屏完整终端（中心扩散月历 + 边角探索 + 真视差右滑返回）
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
        shortLabel: tr.t('Logs', '明细', '明細'),
        fullTitle: tr.t('Shift Logs', '逐日工时明细', '逐日工時明細'),
      ),
      EfHubModuleSpec(
        id: 3,
        code: '02',
        shortLabel: tr.t('Tasks', '待办', '待辦'),
        fullTitle: tr.t('Tasks & SMS Log', '每日待办与短信', '每日待辦與簡訊'),
      ),
      EfHubModuleSpec(
        id: 4,
        code: '03',
        shortLabel: tr.t('Payroll', '薪资', '薪資'),
        fullTitle: tr.t('Payroll & Tax', '薪资与五险一金拆解', '薪資與五險一金拆解'),
      ),
    ];

    return EfHubShell(
      activeModule: c.workModule == 2 ? 0 : c.workModule,
      isActive: c.tabIndex == 1,
      hubTitle: tr.t('Work', '工时', '工時'),
      backLabel: tr.t('WORK', '返回工时', '返回工時'),
      modules: modules,
      onSelectModule: c.setWorkModule,
      hubBody: _buildMainScreen(context, pal, tr, c),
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
      case 3:
        return RecordsPage(controller: c, embedded: true, forcedSubTab: 1);
      case 4:
        return StatsPage(controller: c, embeddedPayrollOnly: true);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMainScreen(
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
      children: [
        // 顶栏：左侧主标题，右上角克制边角探索入口
        Row(
          children: [
            Expanded(
              child: EfSectionHeader(
                title: tr.t('Work', '工时', '工時'),
              ),
            ),
            EfCornerAnchor(
              label: tr.t(
                'Tasks ($pendingTasks)',
                '待办 ($pendingTasks)',
                '待辦 ($pendingTasks)',
              ),
              onTap: () => c.setWorkModule(3),
            ),
            const SizedBox(width: 6),
            EfCornerAnchor(
              label: tr.btnAddLog,
              icon: Icons.add_sharp,
              accent: true,
              onTap: () => showRecordEditorSheet(context, c),
            ),
          ],
        ),
        const SizedBox(height: 8),
        EfMonthNavigator(controller: c),
        const SizedBox(height: 10),

        // 中央核心焦点：本月预计税后实发 + 工时/加班遥测（点击可钻入五险一金与个税拆解）
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => c.setWorkModule(4),
          child: Container(
            decoration: BoxDecoration(
              color: pal.panel,
              border: Border.all(color: pal.rule),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: Ef.commandBar,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Container(width: 6, height: 6, color: pal.signal),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tr.t(
                            'EST. NET PAY · $month',
                            '本月预计税后实发 · $month',
                            '本月預計稅後實發 · $month',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: EfMono.tag(
                            9.5,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr.t('TAX & DEDUCTIONS ↗', '五险一金拆解 ↗', '五險一金拆解 ↗'),
                        style: EfMono.tag(
                          9.5,
                          weight: FontWeight.w800,
                          color: pal.signal,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            color: pal.signal,
                            child: Text(
                              Pay.money(summary.netPay),
                              style: EfMono.num(
                                22,
                                weight: FontWeight.w900,
                                color: pal.onSignal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr.t(
                                'Gross ${Pay.money(summary.gross)}',
                                '税前应发 ${Pay.money(summary.gross)}',
                                '稅前應發 ${Pay.money(summary.gross)}',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: EfMono.num(
                                11.5,
                                weight: FontWeight.w700,
                                color: pal.ink2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(height: 1, color: pal.rule),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _inlineKpi(
                              pal,
                              tr.t('Shifts', '出勤', '出勤'),
                              tr.t('${monthRecords.length}d',
                                  '${monthRecords.length} 天',
                                  '${monthRecords.length} 天'),
                            ),
                          ),
                          Expanded(
                            child: _inlineKpi(
                              pal,
                              tr.t('Hours', '总工时', '總工時'),
                              Pay.durationText(t.minutes),
                            ),
                          ),
                          Expanded(
                            child: _inlineKpi(
                              pal,
                              tr.t('Overtime', '加班', '加班'),
                              Pay.durationText(t.otMinutes),
                              accent: t.otMinutes > 0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 中央主视觉：交互月历直接呈现，点击日期即可记工时或设休息
        CalendarCard(controller: c),
        const SizedBox(height: 10),

        // 底部边角探索条：克制退居角落，按需点进逐日明细或薪资图表
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: pal.panel,
            border: Border.all(color: pal.rule),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr.t(
                    'Tap any day to edit · Explore details',
                    '点日期直接记工时 · 角落按需探索',
                    '點日期直接記工時 · 角落按需探索',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: pal.ink2),
                ),
              ),
              const SizedBox(width: 8),
              EfCornerAnchor(
                label: tr.t(
                  'Logs (${monthRecords.length})',
                  '明细 (${monthRecords.length})',
                  '明細 (${monthRecords.length})',
                ),
                onTap: () => c.setWorkModule(1),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _inlineKpi(
    EndShiftColors pal,
    String label,
    String value, {
    bool accent = false,
  }) {
    return Row(
      children: [
        Text(
          '$label ',
          style: TextStyle(
            fontSize: 11,
            color: pal.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: EfMono.num(
              13,
              weight: FontWeight.w800,
              color: accent
                  ? (pal.isDark ? pal.signal : pal.danger)
                  : pal.ink,
            ),
          ),
        ),
      ],
    );
  }
}
