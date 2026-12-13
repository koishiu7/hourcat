import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../widgets/seaside_widgets.dart';
import '../widgets/weather_card.dart';

class HomePage extends StatefulWidget {
  final AppController controller;
  const HomePage({super.key, required this.controller});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final today = Pay.dateKey(_now);
    final rec = c.todayRecord();
    final s = c.settings;
    final isRest = c.isRestDay(today);
    final dayType = CalendarData.typeOf(today);
    final currentMonth = Pay.monthKey(_now);
    final summary = Pay.summarize(
      c.records,
      currentMonth,
      s,
      dayTypeResolver: CalendarData.typeOf,
    );

    final liveCalc = _calcToday(rec, s);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SeasideBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(c, summary),
                const SizedBox(height: 14),
                _buildHeroPunchCard(c, today, rec, isRest, dayType, liveCalc),
                const SizedBox(height: 12),
                _buildTodayMetricsRow(liveCalc, dayType, rec),
                const SizedBox(height: 12),
                _buildMonthSummaryCard(c, summary),
                const SizedBox(height: 12),
                _buildRateCard(c, s),
                const SizedBox(height: 16),
                _buildFootQuote(c),
              ],
            ),
          ),
        ),
      ),
    );
  }

  RecordCalc? _calcToday(WorkRecord? rec, PaySettings s) {
    if (rec == null) return null;
    if (rec.outTime != null) {
      return Pay.calcRecord(rec, s, dayTypeResolver: CalendarData.typeOf);
    }
    final hm = '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}';
    return Pay.calcRecord(
      WorkRecord(
        id: rec.id,
        date: rec.date,
        inTime: rec.inTime,
        outTime: hm,
        breakMin: rec.breakMin,
        otStartMin: rec.otStartMin,
        dayType: rec.dayType,
        auto: rec.auto,
      ),
      s,
      dayTypeResolver: CalendarData.typeOf,
    );
  }

  Widget _buildTopBar(AppController c, Summary summary) {
    final w = c.weather;
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.ink, width: 1.6),
            boxShadow: const [
              BoxShadow(color: AppColors.ink, offset: Offset(2, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.4),
            child: Image.asset(
              'assets/images/icon-512.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: AppColors.seaLight,
                child: const Icon(Icons.pets, color: AppColors.ink),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '工时娘',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                c.topQuote.text.isEmpty
                    ? '每一小时，都是一根冰棒'
                    : '"${c.topQuote.text}"',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // 轻量化实时天气胶囊 + 本月加班徽章
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GestureDetector(
              onTap: () => c.setTab(2),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.ink, width: 1.4),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(2, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      '本月加班',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Pay.money(summary.totals.pay),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                        fontFeatures: [FontFeature.tabularFigures()],
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (w != null) ...[
              const SizedBox(height: 5),
              GestureDetector(
                onTap: () => showCityPickerSheet(context, c),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      weatherIconData(w.iconKey),
                      size: 13,
                      color: weatherIconColor(w.iconKey),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${w.temp.round()}° ${w.city}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildHeroPunchCard(
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    final weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final lunar = Lunar.lunarText(_now.year, _now.month, _now.day);
    final dateLabel =
        '${_now.month}月${_now.day}日 周${weekdays[_now.weekday - 1]} · ${lunar.displayLabel}';

    String pillText;
    Color pillBg;
    Color pillFg = AppColors.ink;
    if (isRest) {
      pillText = '今天休息';
      pillBg = AppColors.seaLight;
    } else if (rec == null) {
      pillText = dayType == DayType.workday ? '待上班' : dayType.label;
      pillBg = AppColors.paperTint;
    } else if (rec.outTime == null) {
      pillText = '上班中';
      pillBg = AppColors.coral;
      pillFg = Colors.white;
    } else {
      pillText = '已收工';
      pillBg = AppColors.seaLight;
    }

    final hm = '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}';
    final sec = Pay.pad2(_now.second);
    final stdMin = Pay.shiftDuration(c.settings);

    String statusLine;
    if (isRest) {
      statusLine = '今天标记休息，好好放松充电';
    } else if (rec == null) {
      statusLine = dayType == DayType.workday
          ? '到 ${c.settings.shiftAMIn} 自动记上班，也可手动打卡'
          : '今天${dayType.label}，加班可手动开始计时';
    } else if (rec.outTime == null) {
      statusLine =
          '${rec.inTime} 上班中 · 午休 ${rec.breakMin ?? Pay.shiftBreakMinutes(c.settings)} 分钟';
    } else {
      statusLine =
          '${rec.inTime} → ${rec.outTime} · 休息 ${rec.breakMin ?? c.settings.breakMin} 分钟';
    }

    final workedMin = calc?.minutes ?? 0;
    final otMin = calc?.otMinutes ?? 0;
    final normalMin = (workedMin - otMin) > 0 ? (workedMin - otMin) : 0;

    return SeasideCard(
      pinkGlow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶部日期与状态徽章
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  dateLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.ink, width: 1.3),
                ),
                child: Text(
                  pillText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pillFg,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 时钟 + 工时娘角色插画
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          hm,
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: AppColors.ink,
                            letterSpacing: 1,
                            height: 1.0,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          ':$sec',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkSoft,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      statusLine,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // 首页核心角色图（保留原图不重绘，遵循 art/style-guide.md）
              Container(
                width: 82,
                height: 114,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.ink, width: 1.6),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(2, 2)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10.4),
                  child: Image.asset(
                    'assets/images/steam-girl.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.seaLight,
                      alignment: Alignment.center,
                      child: const Icon(Icons.beach_access, color: AppColors.ink),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 分段工时进度条
          SegmentedWorkBar(
            normalMinutes: normalMin,
            otMinutes: otMin,
            targetMinutes: stdMin,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Pay.durationText(workedMin)} / ${Pay.durationText(stdMin)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                '今日加班 ${Pay.money(calc?.pay ?? 0)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: (calc?.pay ?? 0) > 0 ? AppColors.coral : AppColors.inkSoft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 主操作按钮栏
          _buildActionRow(c, today, rec, isRest),
        ],
      ),
    );
  }

  Widget _buildActionRow(
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
  ) {
    if (isRest) {
      return SeasideButton(
        label: '今天已休息 · 点此取消',
        icon: Icons.self_improvement,
        backgroundColor: AppColors.seaLight,
        foregroundColor: AppColors.ink,
        onTap: () => c.toggleRestDay(today),
      );
    }
    if (rec != null && rec.outTime != null) {
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: SeasideButton(
              label: '今天已收工',
              icon: Icons.check_circle_outline,
              backgroundColor: AppColors.seaLight,
              foregroundColor: AppColors.ink,
              onTap: () => showRecordEditorSheet(context, c, record: rec),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: SeasideButton(
              label: '修改',
              backgroundColor: AppColors.card,
              foregroundColor: AppColors.ink,
              onTap: () => showRecordEditorSheet(context, c, record: rec),
            ),
          ),
        ],
      );
    }
    if (rec == null) {
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: SeasideButton(
              label: '开始上班打卡',
              icon: Icons.play_arrow_rounded,
              backgroundColor: AppColors.sea,
              foregroundColor: Colors.white,
              onTap: () => c.punchInNow(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: SeasideButton(
              label: '休息',
              backgroundColor: AppColors.card,
              foregroundColor: AppColors.ink,
              onTap: () => c.toggleRestDay(today),
            ),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: SeasideButton(
            label: '下班打卡收工',
            icon: Icons.wb_twilight_rounded,
            backgroundColor: AppColors.sea,
            foregroundColor: Colors.white,
            onTap: () => _showConfirmDialog(c),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 1,
          child: SeasideButton(
            label: '休息',
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.ink,
            onTap: () => c.toggleRestDay(today),
          ),
        ),
      ],
    );
  }

  Widget _buildTodayMetricsRow(RecordCalc? calc, DayType dayType, WorkRecord? rec) {
    final type = calc?.type ?? dayType;
    final rateLabel = type == DayType.holiday
        ? '节假日 ×${widget.controller.settings.holidayRate}'
        : type == DayType.weekend
            ? '周末 ×${widget.controller.settings.weekendRate}'
            : '工作日 ×${widget.controller.settings.weekdayRate}';

    return Row(
      children: [
        Expanded(
          child: SeasideCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '今日工时',
                  style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 6),
                Text(
                  Pay.durationText(calc?.minutes ?? 0),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  calc != null && calc.otMinutes > 0
                      ? '加班 ${Pay.durationText(calc.otMinutes)}'
                      : rec == null
                          ? '今日尚未计时'
                          : '暂无有效加班',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: (calc?.otMinutes ?? 0) > 0
                        ? AppColors.coral
                        : AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SeasideCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '今日加班费',
                  style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 6),
                Text(
                  Pay.money(calc?.pay ?? 0),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: (calc?.pay ?? 0) > 0 ? AppColors.coral : AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rateLabel,
                  style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthSummaryCard(AppController c, Summary summary) {
    final dedEnabled = c.settings.deduction.enabled;
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      onTap: () => c.setTab(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '本月小结',
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '查看明细',
                  style: TextStyle(fontSize: 11, color: AppColors.sea, fontWeight: FontWeight.w700),
                ),
                Icon(Icons.chevron_right, size: 15, color: AppColors.sea),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _miniCell('出勤', '${summary.totals.days} 天', AppColors.ink),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniCell(
                  '加班合计',
                  Pay.durationText(summary.totals.otMinutes),
                  AppColors.coral,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniCell(
                  dedEnabled ? '预计到手' : '预估应发',
                  Pay.money(dedEnabled ? summary.netPay : summary.totalGross),
                  dedEnabled ? AppColors.mint : AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniCell(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.paperTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateCard(AppController c, PaySettings s) {
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      onTap: () => c.setTab(3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '加班时薪',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
              Text(
                '${Pay.money(Pay.hourlyRate(s))} / h',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()} · '
            '${s.deduction.enabled ? '已启用东莞五险一金与个税估算' : '未启用税后扣除'}',
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _rateTag('平日 ×${s.weekdayRate}'),
              _rateTag('周末 ×${s.weekendRate}'),
              _rateTag('节假日 ×${s.holidayRate}'),
              if (s.deduction.enabled)
                _rateTag(
                  '公积金 ${(s.deduction.housingFundRate * 100).round()}%',
                  accent: true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rateTag(String text, {bool accent = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent ? AppColors.weekendBg : AppColors.paperTint,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.ink, width: 1.1),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildFootQuote(AppController c) {
    if (c.footQuote.text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        '“${c.footQuote.text}” — ${c.footQuote.author}',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.inkSoft,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  /// 下班确认弹窗
  void _showConfirmDialog(AppController c) {
    final rec = c.todayRecord();
    if (rec == null) return;
    final hm = '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}';
    final calc = Pay.calcRecord(
      WorkRecord(
        id: rec.id,
        date: rec.date,
        inTime: rec.inTime,
        outTime: hm,
        breakMin: rec.breakMin,
        otStartMin: rec.otStartMin,
        dayType: rec.dayType,
        auto: rec.auto,
      ),
      c.settings,
      dayTypeResolver: CalendarData.typeOf,
    );

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.ink, width: 1.6),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '确认下班收工？',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              _infoRow('打卡区间', '${rec.inTime} → $hm'),
              _infoRow('今日工时', Pay.durationText(calc.minutes)),
              _infoRow('有效加班', Pay.durationText(calc.otMinutes)),
              _infoRow('今日加班费', Pay.money(calc.pay), highlight: true),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('再等等'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SeasideButton(
                      label: '确认收工',
                      height: 44,
                      onTap: () {
                        Navigator.pop(ctx);
                        c.punchOut();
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

  Widget _infoRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.inkSoft, fontSize: 13.5)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: highlight ? AppColors.coral : AppColors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
