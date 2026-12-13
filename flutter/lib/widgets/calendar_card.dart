/// 工时娘 · 互动式完整农历月历组件
/// 支持月份切换、节日/节气优先展示、工时微标、点击日期查看农历/节假日详情并快捷补记或标记休息。
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import 'seaside_widgets.dart';

class CalendarCard extends StatelessWidget {
  final AppController controller;
  const CalendarCard({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final month = controller.state.month;
    final p = month.split('-');
    final year = int.parse(p[0]);
    final mon = int.parse(p[1]);
    final first = DateTime(year, mon, 1);
    final startDow = first.weekday; // 1=周一..7=周日
    final daysInMonth = DateTime(year, mon + 1, 0).day;
    final today = Pay.dateKey(DateTime.now());

    final recMap = <String, WorkRecord>{};
    for (final r in controller.records) {
      if (r.date.startsWith(month)) recMap[r.date] = r;
    }

    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '农历月历',
            trailing: Text(
              '点按日期查看/补记',
              style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
            ),
          ),
          const SizedBox(height: 10),
          MonthNavigator(controller: controller, compact: true),
          const SizedBox(height: 10),
          // 星期表头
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
                      color: isWknd ? AppColors.sea : AppColors.inkSoft,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          // 日历网格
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

              Color bg = AppColors.paperTint;
              Color numColor = AppColors.ink;
              final badge = CalendarData.badgeOf(dateStr);
              Color badgeColor = Colors.transparent;

              if (type == DayType.holiday) {
                bg = AppColors.holidayBg;
                numColor = AppColors.coral;
                badgeColor = CalendarData.isStatutoryTriplePay(dateStr)
                    ? AppColors.danger
                    : AppColors.coral;
              } else if (type == DayType.weekend) {
                bg = AppColors.weekendBg;
                badgeColor = AppColors.sea;
              } else if (CalendarData.isWorkday(dateStr)) {
                bg = const Color(0xFFFFF8E6);
                badgeColor = AppColors.gold;
              }

              final holidayName = CalendarData.nameOf(dateStr);
              final subLabel = holidayName.isNotEmpty && type == DayType.holiday
                  ? holidayName.replaceAll('节', '')
                  : lunar.displayLabel;
              final highlightSub =
                  lunar.festival.isNotEmpty || (holidayName.isNotEmpty && type == DayType.holiday);

              return InkWell(
                onTap: () => _showDayDetailSheet(context, dateStr, lunar, rec, calc),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday
                          ? AppColors.ink
                          : rec != null
                              ? AppColors.sea.withValues(alpha: 0.6)
                              : AppColors.line,
                      width: isToday ? 1.8 : 0.9,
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
                              color: isToday ? AppColors.seaDeep : numColor,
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
                              color: highlightSub ? AppColors.coral : AppColors.inkSoft,
                              height: 1.1,
                            ),
                          ),
                          // 底部工时 / 休息状态微标
                          if (calc != null && calc.minutes > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 0.5),
                              decoration: BoxDecoration(
                                color: calc.otMinutes > 0 ? AppColors.coral : AppColors.sea,
                                borderRadius: BorderRadius.circular(3),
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
                              decoration: const BoxDecoration(
                                color: AppColors.mint,
                                shape: BoxShape.circle,
                              ),
                            )
                          else if (isRest)
                            const Text(
                              '调休',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.mint,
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
                              borderRadius: BorderRadius.circular(3),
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
          const Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              _LegendDot(AppColors.paperTint, '工作日'),
              _LegendDot(AppColors.weekendBg, '周末'),
              _LegendDot(AppColors.holidayBg, '节假日'),
              _LegendDot(AppColors.danger, '法(×3)'),
              _LegendDot(AppColors.gold, '补班'),
              _LegendDot(AppColors.sea, '已出勤'),
              _LegendDot(AppColors.coral, '含加班'),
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
    final d = DateTime.parse(dateStr);
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final isRest = controller.isRestDay(dateStr);
    final desc = CalendarData.detailDescription(dateStr);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.ink, width: 1.6),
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
                        '${d.year}年${d.month}月${d.day}日 · 周${weekdays[d.weekday - 1]}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${lunar.fullDate}'
                        '${lunar.term.isNotEmpty ? ' · 节气：${lunar.term}' : ''}'
                        '${lunar.festival.isNotEmpty && lunar.festival != lunar.term ? ' · ${lunar.festival}' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.ink),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.paperTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.event_note_outlined, size: 16, color: AppColors.sea),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        desc,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (rec != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.coralSoft.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.coral.withValues(alpha: 0.4)),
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
                                : '${rec.inTime} 上班中',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          if (calc != null)
                            Text(
                              calc.otMinutes > 0 ? Pay.money(calc.pay) : '正常出勤',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: calc.otMinutes > 0 ? AppColors.coral : AppColors.sea,
                              ),
                            ),
                        ],
                      ),
                      if (calc != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '工时 ${Pay.durationText(calc.minutes)} · 加班 ${Pay.durationText(calc.otMinutes)} · 休息 ${rec.breakMin ?? controller.settings.breakMin} 分钟',
                          style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                        ),
                      ],
                      if (rec.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '备注：${rec.note}',
                          style: const TextStyle(fontSize: 12, color: AppColors.ink),
                        ),
                      ],
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    isRest ? '这一天已标记为个人休息日' : '这一天还没有工时记录',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        controller.toggleRestDay(dateStr);
                        Navigator.pop(ctx);
                      },
                      icon: Icon(
                        isRest ? Icons.work_outline : Icons.self_improvement_outlined,
                        size: 18,
                      ),
                      label: Text(isRest ? '取消休息' : '标记休息'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SeasideButton(
                      label: rec == null ? '补记工时' : '修改记录',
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
  const _LegendDot(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: AppColors.ink.withValues(alpha: 0.4), width: 0.8),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
        ),
      ],
    );
  }
}
