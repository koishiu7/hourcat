/// EndShift v3.2 · 终末地工业风互动式农历月历组件
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import 'endfield_widgets.dart';

class CalendarCard extends StatelessWidget {
  final AppController controller;
  const CalendarCard({super.key, required this.controller});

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

    final weekdays = tr.calendarWeekdays;

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(
            en: 'LUNAR CALENDAR',
            title: tr.calendarTitle,
            trailing: Text(
              tr.calendarHint,
              style: EfMono.tag(9.5, color: c.ink2, letterSpacing: 0.4),
            ),
          ),
          const SizedBox(height: 12),
          EfMonthNavigator(controller: controller, compact: true),
          const SizedBox(height: 10),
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
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 0.74,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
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
              final calc = (rec != null && rec.outTime != null)
                  ? Pay.calcRecord(rec, controller.settings,
                      dayTypeResolver: CalendarData.typeOf)
                  : null;

              Color bg = c.subPanel;
              if (type == DayType.holiday || type == DayType.weekend) {
                bg = c.chip;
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

              final primaryFg = isToday ? c.onSignal : c.ink;
              final secondaryFg =
                  isToday ? c.onSignal.withValues(alpha: 0.78) : c.ink2;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showDayDetailSheet(context, dateStr, lunar, rec, calc),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    border: Border.all(
                      color: isToday
                          ? c.signal
                          : rec != null
                              ? c.ink
                              : c.rule,
                      width: isToday ? 1.5 : 1.0,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                  child: Stack(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$dayNum',
                            style: EfMono.num(
                              12.5,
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
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                              color: secondaryFg,
                              height: 1.05,
                            ),
                          ),
                          if (calc != null && calc.minutes > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 3, vertical: 0.5),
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
                              style: EfMono.tag(
                                8,
                                weight: FontWeight.w800,
                                color: secondaryFg,
                                letterSpacing: 0,
                              ),
                            )
                          else
                            const SizedBox(height: 9),
                        ],
                      ),
                      if (badge.isNotEmpty)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 2, vertical: 0.5),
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendItem(c.signal, tr.en ? 'Today / OT' : '今日 / 含加班', c),
              _LegendItem(c.ink, tr.en ? 'Worked' : '已出勤', c),
              _LegendItem(c.chip, tr.en ? 'Wknd / Hol' : '周末 / 节假', c),
              _LegendItem(c.danger, tr.en ? '3× Stat.' : '法定(×3)', c),
            ],
          ),
        ],
      ),
    );
  }

  void _showDayDetailSheet(
    BuildContext context,
    String dateStr,
    LunarText lunar,
    WorkRecord? rec,
    RecordCalc? calc,
  ) {
    final c = EndShiftColors.of(context);
    final tr = S.of(context);
    final d = DateTime.parse(dateStr);
    final isRest = controller.isRestDay(dateStr);
    final desc = tr.calendarDesc(dateStr);

    showModalBottomSheet(
      context: context,
      backgroundColor: c.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: c.rule, width: 1.0),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                      en: 'DATE // $dateStr ${tr.weekdayShort(d.weekday)}',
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
              const SizedBox(height: 6),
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
              if (rec != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.subPanel,
                    border: Border.all(
                      color: (calc != null && calc.otMinutes > 0) ? c.signal : c.ink,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            rec.outTime != null
                                ? '${rec.inTime} → ${rec.outTime}'
                                : '${rec.inTime} ${tr.ongoingLabel}',
                            style: EfMono.num(15, weight: FontWeight.w800, color: c.ink),
                          ),
                          if (calc != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              color: calc.otMinutes > 0 ? c.signal : c.chip,
                              child: Text(
                                calc.otMinutes > 0
                                    ? Pay.money(calc.pay)
                                    : tr.normalLabel,
                                style: EfMono.num(
                                  13.5,
                                  weight: FontWeight.w800,
                                  color: calc.otMinutes > 0 ? c.onSignal : c.ink,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (calc != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${tr.stripHours} ${Pay.durationText(calc.minutes)} · ${tr.stripOt} ${Pay.durationText(calc.otMinutes)} · ${tr.en ? 'Break' : '休息'} ${rec.breakMin ?? controller.settings.breakMin}m',
                          style: EfMono.tag(10.5, color: c.ink2, letterSpacing: 0.3),
                        ),
                      ],
                      if (rec.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${tr.fieldNote}：${rec.note}',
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
                    border: Border.all(color: c.rule),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    isRest
                        ? (tr.en ? 'Marked as a personal rest day' : '这一天已标记为个人休息日')
                        : (tr.en ? 'No shift logged for this day' : '这一天还没有工时记录'),
                    style: TextStyle(fontSize: 12.5, color: c.ink2),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: EfChamferButton(
                      label: isRest
                          ? (tr.en ? 'Unmark Rest' : '取消休息')
                          : (tr.en ? 'Mark Rest' : '标记休息'),
                      style: EfActionStyle.secondary,
                      height: 44,
                      onTap: () {
                        controller.toggleRestDay(dateStr);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: EfChamferButton(
                      label: rec == null
                          ? (tr.en ? 'Backfill' : '补记工时')
                          : (tr.en ? 'Edit Shift' : '修改记录'),
                      style: EfActionStyle.primary,
                      height: 44,
                      onTap: () {
                        Navigator.pop(ctx);
                        showRecordEditorSheet(
                          context,
                          controller,
                          record: rec,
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
