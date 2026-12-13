import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../widgets/seaside_widgets.dart';

class RecordsPage extends StatelessWidget {
  final AppController controller;
  const RecordsPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final month = c.state.month;
    final monthRecords = c.records.where((r) => r.date.startsWith(month)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final summary = Pay.summarize(
      c.records,
      month,
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SeasideBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '工时记录',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(
                      width: 96,
                      child: SeasideButton(
                        label: '补记',
                        icon: Icons.add,
                        height: 36,
                        onTap: () => showRecordEditorSheet(context, c),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: MonthNavigator(controller: c),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: _buildMonthStrip(summary),
              ),
              Expanded(
                child: monthRecords.isEmpty
                    ? _buildEmpty(context, c)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                        itemCount: monthRecords.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          return _buildRecordCard(context, c, monthRecords[i]);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthStrip(Summary summary) {
    final t = summary.totals;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.ink, width: 1.4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _stripItem('出勤', '${t.days} 天'),
          _stripItem('总工时', Pay.durationText(t.minutes)),
          _stripItem('加班', Pay.durationText(t.otMinutes), accent: AppColors.coral),
          _stripItem('加班费', Pay.money(t.pay), accent: AppColors.seaDeep),
        ],
      ),
    );
  }

  Widget _stripItem(String label, String value, {Color accent = AppColors.ink}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.inkSoft)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: accent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context, AppController c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SeasideCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wb_sunny_outlined, size: 46, color: AppColors.sea),
              const SizedBox(height: 10),
              const Text(
                '这个月还没有工时记录',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '工作日到点会自动开始计时，也可以点下方手动补记',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 160,
                child: SeasideButton(
                  label: '补记一笔',
                  icon: Icons.edit_calendar_outlined,
                  height: 42,
                  onTap: () => showRecordEditorSheet(context, c),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, AppController c, WorkRecord rec) {
    final calc = Pay.calcRecord(rec, c.settings, dayTypeResolver: CalendarData.typeOf);
    final d = DateTime.parse(rec.date);
    final lunar = Lunar.lunarText(d.year, d.month, d.day);
    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final stdMin = Pay.shiftDuration(c.settings);
    final leaveMin = (rec.outTime != null && calc.type == DayType.workday && calc.normalMinutes < stdMin)
        ? stdMin - calc.normalMinutes
        : 0;

    Color stripeColor;
    Color dateBg;
    switch (calc.type) {
      case DayType.weekend:
        stripeColor = AppColors.sky;
        dateBg = AppColors.weekendBg;
        break;
      case DayType.holiday:
        stripeColor = AppColors.coral;
        dateBg = AppColors.holidayBg;
        break;
      default:
        stripeColor = AppColors.sea;
        dateBg = AppColors.paperTint;
    }

    return SeasideCard(
      padding: EdgeInsets.zero,
      shadowOffset: 2.5,
      onTap: () => showRecordEditorSheet(context, c, record: rec),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 左侧类型色条
            Container(width: 5, color: stripeColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(
                  children: [
                    // 日期块
                    Container(
                      width: 48,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: dateBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.ink, width: 1.1),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${d.day}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '周${weekdays[d.weekday - 1]}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 中间信息
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            rec.outTime != null
                                ? '${rec.inTime} → ${rec.outTime}'
                                : '${rec.inTime} 上班中',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _pill(calc.typeLabel, stripeColor),
                              if (rec.auto) _pill('自动', AppColors.inkSoft),
                              if (leaveMin > 0)
                                _pill('缺勤 ${Pay.durationText(leaveMin)}', AppColors.danger),
                              Text(
                                lunar.displayLabel,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ],
                          ),
                          if (rec.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              rec.note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 右侧加班费与工时
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          calc.otMinutes > 0 ? Pay.money(calc.pay) : '正常',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: calc.otMinutes > 0 ? AppColors.coral : AppColors.sea,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          rec.outTime != null
                              ? '工时 ${Pay.durationText(calc.minutes)}'
                              : '计时中',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        if (calc.otMinutes > 0)
                          Text(
                            '加班 ${Pay.durationText(calc.otMinutes)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.coral,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
