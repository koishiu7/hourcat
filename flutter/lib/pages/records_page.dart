import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import '../widgets/seaside_widgets.dart';

class RecordsPage extends StatelessWidget {
  final AppController controller;
  const RecordsPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tr = S.of(context);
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
      body: GlassStageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SHIFT LOGS // 24H',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: p.inkSoft,
                          ),
                        ),
                        Text(
                          tr.logsTitle,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: p.ink,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      width: 96,
                      child: GlassGradientButton(
                        label: tr.btnAddLog,
                        icon: Icons.add_rounded,
                        height: 38,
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: _buildMonthStrip(p, tr, summary),
              ),
              Expanded(
                child: monthRecords.isEmpty
                    ? _buildEmpty(context, p, tr, c)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 110),
                        itemCount: monthRecords.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) =>
                            _buildRecordCard(context, p, tr, c, monthRecords[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthStrip(GlassPalette p, S tr, Summary summary) {
    final t = summary.totals;
    return GlassCard(
      radius: 18,
      blur: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _stripItem(p, tr.stripDays, tr.en ? '${t.days} d' : '${t.days} 天', p.ink),
          _stripItem(p, tr.stripHours, Pay.durationText(t.minutes), p.ink),
          _stripItem(p, tr.stripOt, Pay.durationText(t.otMinutes), p.otAccent),
          _stripItem(p, tr.stripOtPay, Pay.money(t.pay), p.primary),
        ],
      ),
    );
  }

  Widget _stripItem(GlassPalette p, String label, String value, Color accent) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10.5, color: p.inkSoft)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: accent,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context, GlassPalette p, S tr, AppController c) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule_outlined, size: 44, color: p.primary),
              const SizedBox(height: 10),
              Text(
                tr.emptyLogsTitle,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr.emptyLogsSub,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: p.inkSoft),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: 174,
                child: GlassGradientButton(
                  label: tr.btnBackfillOne,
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

  Widget _buildRecordCard(
    BuildContext context,
    GlassPalette p,
    S tr,
    AppController c,
    WorkRecord rec,
  ) {
    final calc = Pay.calcRecord(rec, c.settings, dayTypeResolver: CalendarData.typeOf);
    final d = DateTime.tryParse(rec.date) ?? DateTime.now();
    final lunar = Lunar.lunarText(d.year, d.month, d.day);
    final stdMin = Pay.shiftDuration(c.settings);
    final leaveMin =
        (rec.outTime != null && calc.type == DayType.workday && calc.normalMinutes < stdMin)
            ? stdMin - calc.normalMinutes
            : 0;

    Color accentColor;
    switch (calc.type) {
      case DayType.weekend:
        accentColor = p.secondary;
        break;
      case DayType.holiday:
        accentColor = p.otAccent;
        break;
      default:
        accentColor = p.primary;
    }

    return GlassCard(
      radius: 18,
      blur: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => showRecordEditorSheet(context, c, record: rec),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(color: accentColor.withValues(alpha: 0.45), blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 46,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: p.isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentColor.withValues(alpha: 0.30)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${d.day}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: p.ink,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr.weekdayShort(d.weekday),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: p.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rec.outTime != null
                      ? '${rec.inTime} → ${rec.outTime}'
                      : '${rec.inTime} ${tr.ongoingLabel}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _pill(tr.dayTypeLabel(calc.type), accentColor),
                    if (rec.auto) _pill(tr.autoTag, p.inkSoft),
                    if (leaveMin > 0)
                      _pill(
                        '${tr.en ? 'Leave' : '缺勤'} ${Pay.durationText(leaveMin)}',
                        p.dangerAccent,
                      ),
                    if (!tr.en)
                      Text(
                        lunar.displayLabel,
                        style: TextStyle(fontSize: 10.5, color: p.inkSoft),
                      ),
                  ],
                ),
                if (rec.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    rec.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: p.inkSoft),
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
                calc.otMinutes > 0 ? Pay.money(calc.pay) : tr.normalLabel,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: calc.otMinutes > 0 ? p.otAccent : p.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                rec.outTime != null
                    ? '${tr.en ? 'Work' : '工时'} ${Pay.durationText(calc.minutes)}'
                    : tr.ongoingLabel,
                style: TextStyle(fontSize: 11, color: p.inkSoft),
              ),
              if (calc.otMinutes > 0)
                Text(
                  '${tr.stripOt} ${Pay.durationText(calc.otMinutes)}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: p.otAccent,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
