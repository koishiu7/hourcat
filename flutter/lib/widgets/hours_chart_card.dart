/// 工时娘 v3.0 · 玻璃风工时分布 4 格卡 & 每日堆叠柱状图
library;

import 'package:flutter/material.dart';
import '../theme.dart';
import '../logic/pay.dart';
import '../logic/i18n.dart';
import 'seaside_widgets.dart';

class HoursDistributionCard extends StatelessWidget {
  final Summary summary;
  const HoursDistributionCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tr = S.of(context);
    final t = summary.totals;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(title: tr.hoursDistTitle, code: 'HOURS'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _statBox(p, tr.totalHoursLabel, Pay.durationText(t.minutes), p.ink)),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  p,
                  tr.totalOt,
                  Pay.durationText(t.otMinutes),
                  t.otMinutes > 0 ? p.otAccent : p.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statBox(p, tr.weekendHoursLabel, Pay.durationText(t.weekendMinutes), p.secondary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  p,
                  tr.attendanceDays,
                  tr.en ? '${t.days} d' : '${t.days} 天',
                  p.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(GlassPalette p, String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: p.glassSubFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: p.inkSoft)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class DailyHoursChartCard extends StatelessWidget {
  final Summary summary;
  const DailyHoursChartCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final tr = S.of(context);
    final parts = summary.month.split('-');
    final year = int.parse(parts[0]);
    final mon = int.parse(parts[1]);
    final daysInMonth = DateTime(year, mon + 1, 0).day;

    final byDay = <int, RecordCalc>{};
    for (final (rec, calc) in summary.list) {
      final d = DateTime.tryParse(rec.date);
      if (d != null && d.year == year && d.month == mon) {
        byDay[d.day] = calc;
      }
    }

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(
            title: tr.dailyChartTitle,
            code: 'TIMELINE',
            accent: p.secondary,
            trailing: Text(
              tr.dailyChartRef,
              style: TextStyle(fontSize: 10, color: p.inkSoft),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 136,
            child: CustomPaint(
              painter: _DailyBarsPainter(
                daysInMonth: daysInMonth,
                byDay: byDay,
                palette: p,
              ),
              size: const Size(double.infinity, 136),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            children: [
              _BarLegend(p.primary, tr.normalLabel, p),
              _BarLegend(p.otAccent, tr.weekdayOtRow, p),
              _BarLegend(p.secondary, tr.en ? 'Weekend' : '周末', p),
              _BarLegend(p.goldAccent, tr.en ? 'Holiday' : '节假日', p),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyBarsPainter extends CustomPainter {
  final int daysInMonth;
  final Map<int, RecordCalc> byDay;
  final GlassPalette palette;

  _DailyBarsPainter({
    required this.daysInMonth,
    required this.byDay,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottomLabelH = 18.0;
    final chartH = size.height - bottomLabelH - 6;
    double maxHours = 10.0;
    for (final calc in byDay.values) {
      final h = calc.minutes / 60.0;
      if (h > maxHours) maxHours = h;
    }

    final refY = 6 + chartH * (1 - (8.0 / maxHours).clamp(0.0, 1.0));
    final refPaint = Paint()
      ..color = palette.divider
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, refY), Offset(x + 3, refY), refPaint);
    }

    final axisY = 6 + chartH;
    canvas.drawLine(
      Offset(0, axisY),
      Offset(size.width, axisY),
      Paint()
        ..color = palette.divider
        ..strokeWidth = 1.1,
    );

    final slotW = size.width / daysInMonth;
    final barW = (slotW * 0.64).clamp(3.0, 11.0);

    for (int day = 1; day <= daysInMonth; day++) {
      final xCenter = (day - 0.5) * slotW;
      final left = xCenter - barW / 2;
      final calc = byDay[day];

      if (calc != null && calc.minutes > 0) {
        final totalH = (calc.minutes / 60.0 / maxHours) * chartH;
        if (calc.type == DayType.workday) {
          final otH = (calc.otMinutes / 60.0 / maxHours) * chartH;
          final normalH = (totalH - otH).clamp(0.0, chartH);
          if (otH > 0) {
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTWH(left, axisY - otH, barW, otH),
                topLeft: normalH == 0 ? const Radius.circular(3) : Radius.zero,
                topRight: normalH == 0 ? const Radius.circular(3) : Radius.zero,
              ),
              Paint()..color = palette.otAccent,
            );
          }
          if (normalH > 0) {
            canvas.drawRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTWH(left, axisY - otH - normalH, barW, normalH),
                topLeft: const Radius.circular(3),
                topRight: const Radius.circular(3),
              ),
              Paint()..color = palette.primary,
            );
          }
        } else {
          final barColor =
              calc.type == DayType.holiday ? palette.goldAccent : palette.secondary;
          canvas.drawRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTWH(left, axisY - totalH, barW, totalH),
              topLeft: const Radius.circular(3),
              topRight: const Radius.circular(3),
            ),
            Paint()..color = barColor,
          );
        }
      } else {
        canvas.drawLine(
          Offset(left + 1, axisY - 2),
          Offset(left + barW - 1, axisY - 2),
          Paint()
            ..color = palette.divider
            ..strokeWidth = 1.4,
        );
      }

      if (day == 1 || day % 5 == 0 || day == daysInMonth) {
        final tp = TextPainter(
          text: TextSpan(
            text: '$day',
            style: TextStyle(fontSize: 9.5, color: palette.inkSoft),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(xCenter - tp.width / 2, axisY + 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DailyBarsPainter oldDelegate) =>
      oldDelegate.daysInMonth != daysInMonth ||
      oldDelegate.byDay != byDay ||
      oldDelegate.palette.isDark != palette.isDark;
}

class _BarLegend extends StatelessWidget {
  final Color color;
  final String label;
  final GlassPalette palette;
  const _BarLegend(this.color, this.label, this.palette);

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
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(fontSize: 10.5, color: palette.inkSoft)),
      ],
    );
  }
}
