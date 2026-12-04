import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';

class StatsPage extends StatefulWidget {
  final AppController controller;
  const StatsPage({super.key, required this.controller});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final month = c.state.month;
    final summary = Pay.summarize(c.records, month, c.settings,
        dayTypeResolver: CalendarData.typeOf);
    final s = c.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildPayCard(c, summary),
            const SizedBox(height: 12),
            _buildCalendarCard(c, month),
            const SizedBox(height: 12),
            _buildWeatherCard(c),
            const SizedBox(height: 8),
            Text(
              '按 ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} = ${Pay.money(summary.rate)}/时 计加班；不含社保与个税。',
              style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayCard(AppController c, Summary summary) {
    final t = summary.totals;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('本月薪资',
                    style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
                Text(Pay.money(summary.gross),
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ],
            ),
            const SizedBox(height: 12),
            _payRow('底薪（全月）', Pay.money(c.settings.baseSalary)),
            _payRow('平日加班 ${Pay.durationText(t.workdayOtMinutes)}',
                Pay.money(t.workdayPay)),
            _payRow('周末 ${Pay.durationText(t.weekendMinutes)}',
                Pay.money(t.weekendPay)),
            _payRow('节假日 ${Pay.durationText(t.holidayMinutes)}',
                Pay.money(t.holidayPay)),
            if (t.leaveMinutes > 0)
              _payRow('请假 ${Pay.durationText(t.leaveMinutes)}',
                  '-${Pay.money(t.leaveDeduction)}',
                  isDeduct: true),
            const Divider(height: 20),
            _payRow('合计', Pay.money(summary.gross), isTotal: true),
          ],
        ),
      ),
    );
  }

  Widget _payRow(String label, String value,
      {bool isDeduct = false, bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: isDeduct ? AppColors.danger : AppColors.inkSoft)),
          Text(value,
              style: TextStyle(
                fontSize: isTotal ? 16 : 14,
                fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
                color: isDeduct
                    ? AppColors.danger
                    : isTotal
                        ? AppColors.ink
                        : AppColors.ink,
              )),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(AppController c, String month) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('月历',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            _buildCalendarGrid(c, month),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                LegendDot(AppColors.paper, '工作日'),
                LegendDot(AppColors.weekendBg, '周末'),
                LegendDot(AppColors.holidayBg, '节假日'),
                LegendDot(AppColors.gold, '补班'),
                LegendDot(AppColors.coral, '有记录'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(AppController c, String month) {
    final p = month.split('-');
    final year = int.parse(p[0]);
    final mon = int.parse(p[1]);
    final first = DateTime(year, mon, 1);
    final startDow = first.weekday; // 1=周一..7=周日
    final daysInMonth = DateTime(year, mon + 1, 0).day;
    final today = Pay.dateKey(DateTime.now());

    final hasRec = <String>{};
    for (final r in c.records) {
      if (r.date.startsWith(month)) hasRec.add(r.date);
    }

    const weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    return Column(
      children: [
        // 星期表头
        Row(
          children: weekdays
              .map((w) => Expanded(
                    child: Center(
                      child: Text(w,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.inkSoft)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 4),
        // 日历格
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 0.82,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: (startDow - 1) + daysInMonth,
          itemBuilder: (context, i) {
            final dayNum = i - (startDow - 1) + 1;
            if (dayNum < 1) return const SizedBox.shrink();
            final dateStr = '$month-${Pay.pad2(dayNum)}';
            final type = CalendarData.typeOf(dateStr);
            final lunar = Lunar.lunarText(year, mon, dayNum);
            final isToday = dateStr == today;
            final has = hasRec.contains(dateStr);

            Color bg = AppColors.paper;
            Color numColor = AppColors.ink;
            String corner = '';
            Color cornerColor = Colors.transparent;

            if (type == DayType.holiday) {
              bg = AppColors.holidayBg;
              numColor = AppColors.coral;
              corner = CalendarData.nameOf(dateStr).isNotEmpty
                  ? CalendarData.nameOf(dateStr)
                  : '节';
              cornerColor = AppColors.coral;
            } else if (type == DayType.weekend) {
              bg = AppColors.weekendBg;
              corner = '休';
              cornerColor = AppColors.sea;
            }
            // 补班日（周末上班）
            if (CalendarData.isWorkday(dateStr) &&
                (DateTime.parse(dateStr).weekday == 6 ||
                    DateTime.parse(dateStr).weekday == 7)) {
              bg = AppColors.paper;
              corner = '班';
              cornerColor = AppColors.gold;
            }

            return Container(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isToday ? AppColors.ink : AppColors.line,
                  width: isToday ? 2 : 0.5,
                ),
              ),
              padding: const EdgeInsets.all(2),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('$dayNum',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: numColor)),
                      Expanded(
                        child: Text(
                          lunar.text,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 8,
                            color: lunar.festival.isNotEmpty
                                ? AppColors.coral
                                : AppColors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (corner.isNotEmpty)
                    Positioned(
                      top: 1,
                      right: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 2, vertical: 0),
                        decoration: BoxDecoration(
                          color: cornerColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(corner,
                            style: const TextStyle(
                                fontSize: 6.5,
                                color: Colors.white,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  if (has)
                    Positioned(
                      bottom: 1,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: AppColors.coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeatherCard(AppController c) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => c.switchCity(),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: c.weatherLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: CircularProgressIndicator(),
                  ),
                )
              : c.weather == null
                  ? const Row(
                      children: [
                        Icon(Icons.cloud_off, color: AppColors.inkSoft),
                        SizedBox(width: 8),
                        Text('天气暂时获取不到，点按重试',
                            style: TextStyle(color: AppColors.inkSoft)),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(_weatherIcon(c.weather!.iconKey),
                            size: 40, color: AppColors.sea),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${c.weather!.temp.round()}°',
                                    style: const TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    ' ${c.weather!.desc} · ${c.weather!.city}',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.inkSoft),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '体感 ${c.weather!.feels.round()}° · 湿度 ${c.weather!.humidity}%'
                                '${c.weather!.wind != null ? ' · 风 ${c.weather!.wind!.toStringAsFixed(1)}km/h' : ''}',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.inkSoft),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.refresh,
                            size: 18, color: AppColors.inkSoft),
                      ],
                    ),
        ),
      ),
    );
  }

  IconData _weatherIcon(String key) {
    switch (key) {
      case 'sun':
        return Icons.wb_sunny;
      case 'cloud':
        return Icons.wb_cloudy;
      case 'fog':
        return Icons.foggy;
      case 'rain':
        return Icons.water_drop;
      case 'snow':
        return Icons.ac_unit;
      case 'storm':
        return Icons.thunderstorm;
      default:
        return Icons.wb_cloudy;
    }
  }
}

class LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const LegendDot(this.color, this.label);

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
            border: Border.all(color: AppColors.line),
          ),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 10, color: AppColors.inkSoft)),
      ],
    );
  }
}
