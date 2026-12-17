/// EndShift v3.3 · Interactive Expandable Lunar Calendar + Integrated Daily Tasks
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/niri_motion.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import '../logic/task.dart';
import 'endfield_widgets.dart';

class CalendarCard extends StatelessWidget {
  final AppController controller;
  const CalendarCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final tr = S.of(context);

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(
            title: tr.calendarTitle,
            trailing: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => showExpandedCalendarSheet(context, controller),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: c.subPanel,
                  border: Border.all(color: c.rule),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.open_in_full_sharp, size: 12, color: c.ink),
                    const SizedBox(width: 4),
                    Text(
                      tr.expandCalendar,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          EfMonthNavigator(controller: controller, compact: true),
          const SizedBox(height: 10),
          _CalendarMonthGrid(
            controller: controller,
            expandedMode: false,
            onDayTap: (dateStr, lunar, rec, calc) =>
                _showDayDetailSheet(context, controller, dateStr, lunar, rec, calc),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendItem(c.signal, tr.t('Today / OT', '今日 / 加班', '今日 / 加班'), c),
              _LegendItem(c.ink, tr.t('Worked', '已出勤', '已出勤'), c),
              _LegendItem(c.restAccent, tr.t('Rest', '休息日', '休息日'), c),
              _LegendItem(c.weatherRain, tr.t('Task', '含待办', '含待辦'), c),
              _LegendItem(c.danger, tr.t('3× Holiday', '法定(×3)', '法定(×3)'), c),
            ],
          ),
        ],
      ),
    );
  }
}

/// 全屏放大日历弹层：大格清晰展示农历、班次工时、休息色块与每日待办预览
Future<void> showExpandedCalendarSheet(
  BuildContext context,
  AppController controller,
) {
  final pal = EndShiftColors.of(context);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: NiriTransitions.sheet,
    backgroundColor: pal.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: pal.rule, width: 1.0),
    ),
    builder: (ctx) => AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) {
        final c = EndShiftColors.of(ctx);
        final tr = S.of(ctx);
        final monthTasks = controller.tasksForMonth(controller.state.month);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.94,
          minChildSize: 0.70,
          maxChildSize: 0.98,
          builder: (_, scrollCtrl) => SafeArea(
            top: false,
            child: Column(
              children: [
                const EfTriStrip(height: 3),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Row(
                    children: [
                      Expanded(child: EfSectionHeader(title: tr.calendarTitle)),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c.panel,
                            border: Border.all(color: c.rule),
                          ),
                          child: Icon(Icons.close_sharp, size: 17, color: c.ink),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: c.rule),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    children: [
                      EfMonthNavigator(controller: controller),
                      const SizedBox(height: 10),
                      _CalendarMonthGrid(
                        controller: controller,
                        expandedMode: true,
                        onDayTap: (dateStr, lunar, rec, calc) =>
                            _showDayDetailSheet(ctx, controller, dateStr, lunar, rec, calc),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _LegendItem(c.signal, tr.t('Today / OT', '今日 / 加班', '今日 / 加班'), c),
                          _LegendItem(c.ink, tr.t('Worked', '已出勤', '已出勤'), c),
                          _LegendItem(c.restAccent, tr.t('Rest', '休息日', '休息日'), c),
                          _LegendItem(c.weatherRain, tr.t('Task', '含待办', '含待辦'), c),
                          _LegendItem(c.danger, tr.t('3× Holiday', '法定(×3)', '法定(×3)'), c),
                        ],
                      ),
                      const SizedBox(height: 16),
                      EfBox(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EfSectionHeader(
                              title: tr.t(
                                'Monthly Tasks (${monthTasks.length})',
                                '本月待办日程（${monthTasks.length}）',
                                '本月待辦日程（${monthTasks.length}）',
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (monthTasks.isEmpty)
                              Text(
                                tr.t(
                                  'Tap any date above to add tasks or sync SMS reminders.',
                                  '点击上方任意日期即可添加待办或同步短信日程。',
                                  '點擊上方任意日期即可新增待辦或同步簡訊日程。',
                                ),
                                style: TextStyle(fontSize: 12, color: c.ink2),
                              )
                            else
                              for (int i = 0; i < monthTasks.length; i++)
                                _CalendarTaskRow(
                                  pal: c,
                                  tr: tr,
                                  task: monthTasks[i],
                                  showBorder: i > 0,
                                  onToggle: () => controller.toggleTaskDone(monthTasks[i].id),
                                  onDelete: () => controller.deleteTask(monthTasks[i].id),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _CalendarMonthGrid extends StatelessWidget {
  final AppController controller;
  final bool expandedMode;
  final void Function(String dateStr, LunarText lunar, WorkRecord? rec, RecordCalc? calc) onDayTap;

  const _CalendarMonthGrid({
    required this.controller,
    required this.expandedMode,
    required this.onDayTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = EndShiftColors.of(context);
    final tr = S.of(context);
    final month = controller.state.month;
    final parts = month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    final first = DateTime(year, mon, 1);
    final startDow = first.weekday;
    final daysInMonth = DateTime(year, mon + 1, 0).day;
    final today = Pay.dateKey(DateTime.now());

    final recMap = <String, WorkRecord>{};
    for (final r in controller.records) {
      if (r.date.startsWith(month)) recMap[r.date] = r;
    }
    final tasksByDate = <String, List<TaskItem>>{};
    for (final t in controller.tasks) {
      if (t.date.startsWith(month)) {
        (tasksByDate[t.date] ??= []).add(t);
      }
    }

    final weekdays = tr.calendarWeekdays;

    return Column(
      children: [
        Row(
          children: List.generate(7, (idx) {
            final isWknd = idx >= 5;
            return Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.rule)),
                ),
                alignment: Alignment.center,
                child: Text(
                  weekdays[idx],
                  style: EfMono.tag(
                    10.5,
                    weight: FontWeight.w800,
                    color: isWknd ? c.ink : c.ink2,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: expandedMode ? 0.56 : 0.72,
            mainAxisSpacing: expandedMode ? 4 : 3,
            crossAxisSpacing: expandedMode ? 4 : 3,
          ),
          itemCount: (startDow - 1) + daysInMonth,
          itemBuilder: (context, i) {
            final dayNum = i - (startDow - 1) + 1;
            if (dayNum < 1) return const SizedBox.shrink();
            final dateStr = '$month-${Pay.pad2(dayNum)}';
            final type = CalendarData.typeOf(dateStr);
            final lunar = Lunar.lunarText(year, mon, dayNum);
            final isToday = dateStr == today;
            final isRest = controller.isRestDay(dateStr);
            final rec = recMap[dateStr];
            final dayTasks = tasksByDate[dateStr] ?? const <TaskItem>[];
            final pendingTasks = dayTasks.where((t) => !t.done).length;
            final calc = (rec != null && rec.outTime != null)
                ? Pay.calcRecord(rec, controller.settings,
                    dayTypeResolver: CalendarData.typeOf)
                : null;

            Color bg = c.subPanel;
            if (type == DayType.holiday || type == DayType.weekend) {
              bg = c.chip;
            }
            if (isRest) {
              bg = c.restBg;
            }
            if (isToday) {
              bg = c.signal;
            }

            final badge = CalendarData.badgeOf(dateStr);
            final holidayName = CalendarData.nameOf(dateStr);
            final subLabel = holidayName.isNotEmpty && type == DayType.holiday
                ? holidayName.replaceAll('节', '')
                : lunar.displayLabel;
            final isStatTriple = CalendarData.isStatutoryTriplePay(dateStr);

            final primaryFg = isToday
                ? c.onSignal
                : (isRest ? c.restAccent : c.ink);
            final secondaryFg = isToday
                ? c.onSignal.withValues(alpha: 0.78)
                : (isRest ? c.restAccent.withValues(alpha: 0.85) : c.ink2);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onDayTap(dateStr, lunar, rec, calc),
              child: Container(
                decoration: BoxDecoration(
                  color: bg,
                  border: Border.all(
                    color: isToday
                        ? c.signal
                        : isRest
                            ? c.restAccent
                            : rec != null
                                ? c.ink
                                : dayTasks.isNotEmpty
                                    ? c.weatherRain
                                    : c.rule,
                    width: isToday ? 1.5 : 1.0,
                  ),
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: expandedMode ? 3 : 2,
                  vertical: expandedMode ? 4 : 3,
                ),
                child: Stack(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$dayNum',
                          style: EfMono.num(
                            expandedMode ? 13.5 : 12.5,
                            weight: FontWeight.w800,
                            color: primaryFg,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          subLabel,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: expandedMode ? 9 : 8.5,
                            fontWeight: FontWeight.w600,
                            color: secondaryFg,
                            height: 1.05,
                          ),
                        ),
                        if (calc != null && calc.minutes > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
                            color: calc.otMinutes > 0
                                ? (isToday ? c.onSignal : c.signal)
                                : (isToday ? c.onSignal : c.ink),
                            child: Text(
                              '${(calc.minutes / 60).toStringAsFixed(calc.minutes % 60 == 0 ? 0 : 1)}h',
                              style: EfMono.tag(
                                7.5,
                                weight: FontWeight.w800,
                                color: calc.otMinutes > 0
                                    ? (isToday ? c.signal : c.onSignal)
                                    : (isToday ? c.signal : c.paper),
                                letterSpacing: 0,
                              ),
                            ),
                          )
                        else if (rec != null)
                          Container(
                            width: 5,
                            height: 5,
                            color: isToday ? c.onSignal : c.signal,
                          )
                        else if (isRest)
                          Text(
                            tr.en ? 'OFF' : '休',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: isToday ? c.onSignal : c.restAccent,
                            ),
                          )
                        else
                          const SizedBox(height: 8),
                        if (expandedMode && dayTasks.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                            color: isToday
                                ? c.onSignal.withValues(alpha: 0.16)
                                : c.weatherRain.withValues(alpha: 0.16),
                            child: Text(
                              dayTasks.first.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                color: isToday ? c.onSignal : c.weatherRain,
                              ),
                            ),
                          )
                        else if (dayTasks.isNotEmpty)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: pendingTasks > 0
                                      ? (isToday ? c.onSignal : c.weatherRain)
                                      : c.restAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (dayTasks.length > 1) ...[
                                const SizedBox(width: 2),
                                Text(
                                  '${dayTasks.length}',
                                  style: EfMono.tag(
                                    7,
                                    color: isToday ? c.onSignal : c.weatherRain,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ],
                            ],
                          ),
                      ],
                    ),
                    if (badge.isNotEmpty)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
                          color: isStatTriple
                              ? c.danger
                              : (isToday ? c.onSignal : c.ink),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 6.5,
                              color: isStatTriple
                                  ? c.onDanger
                                  : (isToday ? c.signal : c.paper),
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

void _showDayDetailSheet(
  BuildContext context,
  AppController controller,
  String dateStr,
  LunarText lunar,
  WorkRecord? rec,
  RecordCalc? calc,
) {
  final pal = EndShiftColors.of(context);
  final d = DateTime.parse(dateStr);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: NiriTransitions.sheet,
    backgroundColor: pal.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.zero,
      side: BorderSide(color: pal.rule, width: 1.0),
    ),
    builder: (ctx) => AnimatedBuilder(
      animation: controller,
      builder: (ctx, _) {
        final c = EndShiftColors.of(ctx);
        final tr = S.of(ctx);
        final isRest = controller.isRestDay(dateStr);
        final desc = tr.calendarDesc(dateStr);
        final liveRec = controller.recordForDate(dateStr);
        final liveCalc = (liveRec != null && liveRec.outTime != null)
            ? Pay.calcRecord(liveRec, controller.settings,
                dayTypeResolver: CalendarData.typeOf)
            : null;
        final dayTasks = controller.tasksForDate(dateStr);

        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 12,
                  child: EfHatch(
                    child: Center(
                      child: Container(width: 40, height: 3, color: c.ink),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: EfSectionHeader(
                        title: tr.en
                            ? '$dateStr · ${tr.weekdayShort(d.weekday)}'
                            : '${d.year}年${d.month}月${d.day}日 · ${tr.weekdayShort(d.weekday)}',
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_sharp, color: c.ink2),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${lunar.fullDate}'
                  '${lunar.term.isNotEmpty ? ' · ${tr.en ? 'Solar term' : '节气'}：${lunar.term}' : ''}'
                  '${lunar.festival.isNotEmpty && lunar.festival != lunar.term ? ' · ${lunar.festival}' : ''}',
                  style: TextStyle(fontSize: 12, color: c.ink2),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: c.subPanel,
                    border: Border.all(color: c.rule),
                  ),
                  child: Text(
                    desc,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (liveRec != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.subPanel,
                      border: Border.all(
                        color: (liveCalc != null && liveCalc.otMinutes > 0) ? c.signal : c.ink,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              liveRec.outTime != null
                                  ? '${liveRec.inTime} → ${liveRec.outTime}'
                                  : '${liveRec.inTime} ${tr.ongoingLabel}',
                              style: EfMono.num(15, weight: FontWeight.w800, color: c.ink),
                            ),
                            if (liveCalc != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                color: liveCalc.otMinutes > 0 ? c.signal : c.chip,
                                child: Text(
                                  liveCalc.otMinutes > 0
                                      ? Pay.money(liveCalc.pay)
                                      : tr.normalLabel,
                                  style: EfMono.num(
                                    13.5,
                                    weight: FontWeight.w800,
                                    color: liveCalc.otMinutes > 0 ? c.onSignal : c.ink,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (liveCalc != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            '${tr.stripHours} ${Pay.durationText(liveCalc.minutes)} · ${tr.stripOt} ${Pay.durationText(liveCalc.otMinutes)} · ${tr.en ? 'Break' : '休息'} ${liveRec.breakMin ?? controller.settings.breakMin}m',
                            style: TextStyle(fontSize: 11, color: c.ink2),
                          ),
                        ],
                        if (liveRec.note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${tr.fieldNote}：${liveRec.note}',
                            style: TextStyle(fontSize: 12, color: c.ink),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isRest ? c.restBg : null,
                      border: Border.all(color: isRest ? c.restAccent : c.rule),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isRest
                          ? tr.t('Marked as a personal rest day', '这一天已标记为个人休息日', '這一天已標記為個人休息日')
                          : tr.t('No shift logged for this day', '这一天还没有工时记录', '這一天還沒有工時記錄'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isRest ? c.restAccent : c.ink2,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                // Integrated Daily Tasks section
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.subPanel,
                    border: Border.all(color: c.rule),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${tr.segTasks} (${dayTasks.length})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _showAddDayTaskDialog(ctx, c, tr, controller, dateStr),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: c.panel,
                                border: Border.all(color: c.rule),
                              ),
                              child: Text(
                                '+ ${tr.btnAddTask}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.ink,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (dayTasks.isEmpty)
                        Text(
                          tr.t('No tasks for this date', '当天暂无待办事项', '當天暫無待辦事項'),
                          style: TextStyle(fontSize: 11.5, color: c.ink2),
                        )
                      else
                        for (int i = 0; i < dayTasks.length; i++)
                          _CalendarTaskRow(
                            pal: c,
                            tr: tr,
                            task: dayTasks[i],
                            showBorder: i > 0,
                            onToggle: () => controller.toggleTaskDone(dayTasks[i].id),
                            onDelete: () => controller.deleteTask(dayTasks[i].id),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: EfChamferButton(
                        label: isRest
                            ? tr.t('Unmark Rest', '取消休息', '取消休息')
                            : tr.t('Mark Rest', '标记休息', '標記休息'),
                        style: EfActionStyle.rest,
                        height: 44,
                        onTap: () => controller.toggleRestDay(dateStr),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: EfChamferButton(
                        label: liveRec == null
                            ? tr.t('Backfill', '补记工时', '補記工時')
                            : tr.t('Edit Shift', '修改记录', '修改記錄'),
                        style: EfActionStyle.primary,
                        height: 44,
                        onTap: () {
                          Navigator.pop(ctx);
                          showRecordEditorSheet(
                            context,
                            controller,
                            record: liveRec,
                            initialDate: dateStr,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

void _showAddDayTaskDialog(
  BuildContext context,
  EndShiftColors pal,
  S tr,
  AppController c,
  String dateStr,
) {
  final titleCtrl = TextEditingController();
  final timeCtrl = TextEditingController();
  showNiriDialog(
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
            EfSectionHeader(title: '${tr.btnAddTask} · $dateStr'),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              autofocus: true,
              style: TextStyle(color: pal.ink, fontSize: 13.5),
              decoration: InputDecoration(
                labelText: tr.t('Task title', '待办内容', '待辦內容'),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: timeCtrl,
              style: EfMono.num(13.5, color: pal.ink),
              decoration: InputDecoration(
                labelText: tr.t('Time (optional, e.g. 18:30)', '时间（选填，如 18:30）', '時間（選填，如 18:30）'),
              ),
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
                      if (titleCtrl.text.trim().isNotEmpty) {
                        c.addTask(
                          title: titleCtrl.text.trim(),
                          date: dateStr,
                          time: timeCtrl.text.trim(),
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
  );
}

class _CalendarTaskRow extends StatelessWidget {
  final EndShiftColors pal;
  final S tr;
  final TaskItem task;
  final bool showBorder;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _CalendarTaskRow({
    required this.pal,
    required this.tr,
    required this.task,
    required this.showBorder,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: showBorder ? Border(top: BorderSide(color: pal.rule)) : null,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onToggle,
            child: Icon(
              task.done
                  ? Icons.check_box_sharp
                  : Icons.check_box_outline_blank_sharp,
              size: 18,
              color: task.done ? pal.restAccent : pal.ink,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onToggle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: task.done ? pal.ink2 : pal.ink,
                      decoration: task.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (task.time.isNotEmpty || task.detail.isNotEmpty)
                    Text(
                      [
                        if (task.time.isNotEmpty) task.time,
                        tr.taskCategoryLabel(task.category),
                        if (task.source == 'sms') tr.t('SMS', '短信', '簡訊'),
                      ].join(' · '),
                      style: TextStyle(fontSize: 10, color: pal.ink2),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_sharp, size: 16, color: pal.ink2),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final EndShiftColors c;
  const _LegendItem(this.color, this.label, this.c);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: c.rule, width: 0.6),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10, color: c.ink2)),
      ],
    );
  }
}
