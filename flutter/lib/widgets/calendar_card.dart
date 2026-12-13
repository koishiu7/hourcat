/// 工时娘 v3.0 · 玻璃风互动式农历月历组件
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import 'seaside_widgets.dart';

class CalendarCard extends StatelessWidget {
  final AppController controller;
  const CalendarCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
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

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(
            title: tr.calendarTitle,
            code: 'CALENDAR',
            trailing: Text(
              tr.calendarHint,
              style: TextStyle(fontSize: 10.5, color: p.inkSoft),
            ),
          ),
          const SizedBox(height: 12),
          MonthNavigator(controller: controller, compact: true),
          const SizedBox(height: 12),
          Row(
            children: List.generate(7, (idx) {
              final isWknd = idx >= 5;
              return Expanded(
                child: Center(
                  child: Text(
                    weekdays[idx],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isWknd ? p.primary : p.inkSoft,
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
              childAspectRatio: 0.72,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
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

              Color bg = p.glassSubFill;
              Color numColor = p.ink;
              final badge = CalendarData.badgeOf(dateStr);
              Color badgeColor = Colors.transparent;

              if (type == DayType.holiday) {
                bg = p.holidayFill;
                numColor = p.otAccent;
                badgeColor = CalendarData.isStatutoryTriplePay(dateStr)
                    ? p.dangerAccent
                    : p.otAccent;
              } else if (type == DayType.weekend) {
                bg = p.weekendFill;
                badgeColor = p.primary;
              } else if (CalendarData.isWorkday(dateStr)) {
                bg = p.makeupFill;
                badgeColor = p.goldAccent;
              }

              final holidayName = CalendarData.nameOf(dateStr);
              final subLabel = holidayName.isNotEmpty && type == DayType.holiday
                  ? holidayName.replaceAll('节', '')
                  : lunar.displayLabel;
              final highlightSub = lunar.festival.isNotEmpty ||
                  (holidayName.isNotEmpty && type == DayType.holiday);

              return InkWell(
                onTap: () => _showDayDetailSheet(context, dateStr, lunar, rec, calc),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isToday
                          ? p.primary
                          : rec != null
                              ? p.primary.withValues(alpha: 0.45)
                              : p.glassBorder,
                      width: isToday ? 1.8 : 0.8,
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
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isToday ? p.primary : numColor,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            subLabel,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: highlightSub ? FontWeight.w700 : FontWeight.w500,
                              color: highlightSub ? p.otAccent : p.inkSoft,
                              height: 1.1,
                            ),
                          ),
                          if (calc != null && calc.minutes > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 0.5),
                              decoration: BoxDecoration(
                                color: calc.otMinutes > 0 ? p.otAccent : p.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${(calc.minutes / 60).toStringAsFixed(calc.minutes % 60 == 0 ? 0 : 1)}h',
                                style: const TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                            )
                          else if (rec != null)
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: p.mintAccent,
                                shape: BoxShape.circle,
                              ),
                            )
                          else if (isRest)
                            Text(
                              '调休',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                color: p.mintAccent,
                                height: 1.1,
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
                            padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 0.5),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badge,
                              style: const TextStyle(
                                fontSize: 6.5,
                                color: Colors.white,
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _LegendDot(p.weekendFill, tr.en ? 'Weekend' : '周末', p),
              _LegendDot(p.holidayFill, tr.en ? 'Holiday' : '节假日', p),
              _LegendDot(p.dangerAccent, tr.en ? '3× Stat.' : '法(×3)', p),
              _LegendDot(p.goldAccent, tr.en ? 'Makeup' : '补班', p),
              _LegendDot(p.primary, tr.en ? 'Worked' : '已出勤', p),
              _LegendDot(p.otAccent, tr.en ? 'OT' : '含加班', p),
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
    final p = GlassPalette.of(context);
    final tr = S.of(context);
    final d = DateTime.parse(dateStr);
    final isRest = controller.isRestDay(dateStr);
    final desc = tr.calendarDesc(dateStr);

    showModalBottomSheet(
      context: context,
      backgroundColor: p.sheetBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: p.glassBorder),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr.en
                            ? '$dateStr · ${tr.weekdayShort(d.weekday)}'
                            : '${d.year}年${d.month}月${d.day}日 · ${tr.weekdayShort(d.weekday)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${lunar.fullDate}'
                        '${lunar.term.isNotEmpty ? ' · ${tr.en ? 'Solar term' : '节气'}：${lunar.term}' : ''}'
                        '${lunar.festival.isNotEmpty && lunar.festival != lunar.term ? ' · ${lunar.festival}' : ''}',
                        style: TextStyle(fontSize: 12, color: p.inkSoft),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.inkSoft),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: p.glassSubFill,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.glassBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_note_outlined, size: 16, color: p.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        desc,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (rec != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.otAccent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.otAccent.withValues(alpha: 0.35)),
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
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: p.ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (calc != null)
                            Text(
                              calc.otMinutes > 0 ? Pay.money(calc.pay) : tr.normalLabel,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: calc.otMinutes > 0 ? p.otAccent : p.primary,
                              ),
                            ),
                        ],
                      ),
                      if (calc != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${tr.stripHours} ${Pay.durationText(calc.minutes)} · ${tr.stripOt} ${Pay.durationText(calc.otMinutes)} · ${tr.en ? 'Break' : '休息'} ${rec.breakMin ?? controller.settings.breakMin}m',
                          style: TextStyle(fontSize: 12, color: p.inkSoft),
                        ),
                      ],
                      if (rec.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('${tr.fieldNote}：${rec.note}',
                            style: TextStyle(fontSize: 12, color: p.ink)),
                      ],
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    isRest
                        ? (tr.en ? 'Marked as a personal rest day' : '这一天已标记为个人休息日')
                        : (tr.en ? 'No shift logged for this day' : '这一天还没有工时记录'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: p.inkSoft),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GlassSubButton(
                      label: isRest
                          ? (tr.en ? 'Unmark Rest' : '取消休息')
                          : (tr.en ? 'Mark Rest' : '标记休息'),
                      icon: isRest ? Icons.work_outline : Icons.self_improvement_outlined,
                      height: 44,
                      onTap: () {
                        controller.toggleRestDay(dateStr);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassGradientButton(
                      label: rec == null
                          ? (tr.en ? 'Backfill' : '补记工时')
                          : (tr.en ? 'Edit Shift' : '修改记录'),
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

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final GlassPalette palette;
  const _LegendDot(this.color, this.label, this.palette);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: palette.glassBorder, width: 0.8),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10, color: palette.inkSoft)),
      ],
    );
  }
}
