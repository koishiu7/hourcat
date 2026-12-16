import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/tokens.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import '../widgets/endfield_widgets.dart';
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
    final pal = EndShiftColors.of(context);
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
      backgroundColor: pal.paper,
      body: EfStageBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const EfTriStrip(height: 3),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                  children: [
                    _buildTopBar(context, pal, c),
                    const SizedBox(height: 10),
                    if (c.showHeroArt)
                      _buildRiftHeroStage(
                        context,
                        pal,
                        c,
                        rec,
                        isRest,
                        dayType,
                        liveCalc,
                      )
                    else
                      _buildMinimalStatusBar(
                        context,
                        pal,
                        c,
                        rec,
                        isRest,
                        dayType,
                        liveCalc,
                      ),
                    const SizedBox(height: 10),
                    _buildCoreShiftPanel(
                      context,
                      pal,
                      c,
                      today,
                      rec,
                      isRest,
                      dayType,
                      liveCalc,
                    ),
                    const SizedBox(height: 12),
                    _buildMonthlyOverviewPanel(context, pal, c, summary, s),
                    const SizedBox(height: 12),
                    _buildPhilosopherQuote(context, pal, c),
                  ],
                ),
              ),
            ],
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

  /// 顶栏：左侧品牌 + 精简 24H 时钟，右侧唯一入口天气胶囊（点击进入完整气象系统）
  Widget _buildTopBar(BuildContext context, EndShiftColors pal, AppController c) {
    final tr = S.of(context);
    const wk = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final lunar = Lunar.lunarText(_now.year, _now.month, _now.day);
    final w = c.weather;
    final clockStr =
        '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}:${Pay.pad2(_now.second)}';

    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: pal.rule, width: 1.0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.en
                      ? '// ${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} ${wk[_now.weekday - 1]}'
                      : '// ${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} ${wk[_now.weekday - 1]} · ${lunar.displayLabel}',
                  style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.7),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        S.appName,
                        style: EfType.ui(20, weight: 800, color: pal.ink, height: 1.05),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: pal.subPanel,
                        border: Border.all(color: pal.rule, width: 1.0),
                      ),
                      child: Text(
                        clockStr,
                        style: EfMono.num(
                          10.5,
                          weight: FontWeight.w800,
                          color: pal.ink,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showWeatherForecastSheet(context, c),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: pal.panel,
                border: Border.all(color: pal.rule, width: 1.0),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (w != null) ...[
                    Icon(
                      weatherIconData(w.iconKey),
                      size: 14,
                      color: pal.ink,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${w.temp.round()}°',
                      style: EfMono.num(13, weight: FontWeight.w800, color: pal.ink),
                    ),
                    Container(
                      width: 1,
                      height: 11,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: pal.rule,
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 64),
                      child: Text(
                        w.city.replaceFirst('东莞', ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: pal.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(width: 6, height: 6, color: pal.signal),
                  ] else ...[
                    Icon(
                      c.weatherLoading
                          ? Icons.sync_sharp
                          : Icons.cloud_queue_sharp,
                      size: 14,
                      color: pal.ink,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      c.weatherLoading ? tr.fetching : c.city.replaceFirst('东莞', ''),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: pal.ink,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 裂隙焦点视觉舞台：高清官方佩丽卡立绘居右大尺寸呈现，左侧无遮挡极简状态 + 地理坐标
  Widget _buildRiftHeroStage(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    final tr = S.of(context);
    final (tag, msg, isActiveAccent) =
        _conciseStatus(tr, c, rec, isRest, dayType, calc);
    final latStr = '${c.cityInfo.lat.toStringAsFixed(2)}°N';
    final lonStr = '${c.cityInfo.lon.toStringAsFixed(2)}°E';

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        // 严格划分左 HUD 区与右立绘区，避免窄屏(360dp)武器尖端压住文字
        final hudWidth = (w * 0.44).clamp(132.0, 172.0);
        final artWidth = (w * 0.68).clamp(210.0, 290.0);

        return SizedBox(
          height: 226,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 1. 裂隙斜向光带与工程十字准星底纹
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _RiftBackdropPainter(
                      signal: pal.signal,
                      rule: pal.rule,
                      ink2: pal.ink2,
                      isDark: pal.isDark,
                    ),
                  ),
                ),
              ),
              // 2. 官方超清裁切佩丽卡立绘（高画质采样，不裁头、不压字）
              Positioned(
                right: -14,
                top: -4,
                bottom: -6,
                width: artWidth,
                child: IgnorePointer(
                  child: Image.asset(
                    'assets/images/endfield-mascot.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.centerRight,
                    filterQuality: FilterQuality.high,
                    isAntiAlias: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              // 3. 左侧极简无框状态 HUD（带极淡纸底保护，杜绝与武器尖端重叠发糊）
              Positioned(
                left: 0,
                top: 14,
                width: hudWidth,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(9, 6, 8, 6),
                  decoration: BoxDecoration(
                    color: pal.paper.withValues(alpha: 0.78),
                    border: Border(
                      left: BorderSide(
                        color: isActiveAccent ? pal.signal : pal.ink,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            color: isActiveAccent ? pal.signal : pal.ink,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              tag,
                              style: EfMono.tag(
                                9.5,
                                weight: FontWeight.w800,
                                color: isActiveAccent && pal.isDark
                                    ? pal.signal
                                    : pal.ink2,
                                letterSpacing: 1.0,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        msg,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.28,
                          fontWeight: FontWeight.w800,
                          color: pal.ink,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              // 4. 左下角地理坐标锚点（不覆盖立绘主体）
              Positioned(
                left: 0,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  color: pal.paper.withValues(alpha: 0.76),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+ $latStr',
                        style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.6),
                      ),
                      Text(
                        '+ $lonStr',
                        style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.6),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '// ${c.city.replaceFirst('东莞', 'DG · ')}',
                        style: EfMono.tag(
                          8.5,
                          weight: FontWeight.w800,
                          color: pal.ink2,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 极简纯仪表模式状态条（在设置中关闭佩丽卡立绘时展示）
  Widget _buildMinimalStatusBar(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    final tr = S.of(context);
    final (tag, msg, isActiveAccent) =
        _conciseStatus(tr, c, rec, isRest, dayType, calc);

    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 28,
            color: isActiveAccent ? pal.signal : pal.ink,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '// $tag',
                  style: EfMono.tag(9, color: pal.ink2, letterSpacing: 1.0),
                ),
                const SizedBox(height: 2),
                Text(
                  msg,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: pal.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (String, String, bool) _conciseStatus(
    S tr,
    AppController c,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    if (isRest) {
      return (tr.statusRest, tr.heroStatusRest(), false);
    }
    if (rec == null) {
      return (tr.statusStandby, tr.heroStatusStandby(c.settings.shiftAMIn), false);
    }
    if (rec.outTime == null) {
      final ot = calc?.otMinutes ?? 0;
      if (ot > 0) {
        return (
          tr.statusOvertime,
          tr.heroStatusOvertime(rec.inTime ?? c.settings.shiftAMIn, Pay.durationText(ot)),
          true,
        );
      }
      return (tr.statusWorking, tr.heroStatusWorking(rec.inTime ?? c.settings.shiftAMIn), true);
    }
    final ot = calc?.otMinutes ?? 0;
    return (
      tr.statusDone,
      tr.heroStatusDone(rec.inTime ?? c.settings.shiftAMIn, rec.outTime!),
      ot > 0,
    );
  }

  /// 核心主面板：视觉 C 位为「今日累计工时（HH:MM）」与「今日加班收益（¥XX.XX）」
  Widget _buildCoreShiftPanel(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    final tr = S.of(context);
    final stdMin = Pay.shiftDuration(c.settings);
    final workedMin = calc?.minutes ?? 0;
    final otMin = calc?.otMinutes ?? 0;
    final normalMin = (workedMin - otMin) > 0 ? (workedMin - otMin) : 0;

    final workedHHMM =
        '${Pay.pad2(workedMin ~/ 60)}:${Pay.pad2(workedMin % 60)}';
    final otPayStr = Pay.money(calc?.pay ?? 0);

    String statusStamp;
    bool statusHighlight = false;
    if (isRest) {
      statusStamp = tr.statusRest;
    } else if (rec == null) {
      statusStamp = tr.statusStandby;
    } else if (rec.outTime == null) {
      statusStamp = otMin > 0 ? tr.statusOvertime : tr.statusWorking;
      statusHighlight = true;
    } else {
      statusStamp = tr.statusDone;
    }

    final topInfo = rec == null
        ? 'SHIFT ${c.settings.shiftAMIn}–${c.settings.shiftPMOut}'
        : rec.outTime == null
            ? 'IN ${rec.inTime} · BRK ${rec.breakMin ?? Pay.shiftBreakMinutes(c.settings)}M'
            : '${rec.inTime} → ${rec.outTime}';

    return EfBox(
      showTopAccent: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '// $topInfo',
                  style: EfMono.tag(10, color: pal.ink2, letterSpacing: 0.9),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusHighlight ? pal.signal : Colors.transparent,
                  border: Border.all(
                    color: statusHighlight ? pal.signal : pal.ink,
                    width: 1.0,
                  ),
                ),
                child: Text(
                  statusStamp,
                  style: EfMono.tag(
                    10,
                    weight: FontWeight.w800,
                    color: statusHighlight ? pal.onSignal : pal.ink,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.todayHours,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: pal.ink2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        workedHHMM,
                        style: EfMono.num(
                          46,
                          weight: FontWeight.w900,
                          color: pal.ink,
                          height: 0.98,
                          letterSpacing: -1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 52,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: pal.rule,
              ),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.todayOtPay,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: pal.ink2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: (calc?.pay ?? 0) > 0
                            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 2)
                            : EdgeInsets.zero,
                        color: (calc?.pay ?? 0) > 0 ? pal.signal : null,
                        child: Text(
                          otPayStr,
                          style: EfMono.num(
                            30,
                            weight: FontWeight.w900,
                            color: (calc?.pay ?? 0) > 0 ? pal.onSignal : pal.ink,
                            height: 1.05,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      otMin > 0
                          ? '${tr.validOt} ${Pay.durationText(otMin)}'
                          : tr.t('Unit ${c.settings.otUnitMin}m',
                              '每满 ${c.settings.otUnitMin} 分钟计',
                              '每滿 ${c.settings.otUnitMin} 分鐘計'),
                      style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          EfSteppedWorkBar(
            normalMinutes: normalMin,
            otMinutes: otMin,
            targetMinutes: stdMin,
          ),
          const SizedBox(height: 16),
          _buildActionRow(context, pal, tr, c, today, rec, isRest),
        ],
      ),
    );
  }

  Widget _buildActionRow(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
  ) {
    if (isRest) {
      return EfChamferButton(
        label: tr.btnCancelRest,
        icon: Icons.work_outline_sharp,
        style: EfActionStyle.secondary,
        height: 46,
        onTap: () => c.toggleRestDay(today),
      );
    }
    if (rec != null && rec.outTime != null) {
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: EfChamferButton(
              label: tr.btnDoneToday,
              icon: Icons.check_sharp,
              style: EfActionStyle.secondary,
              height: 46,
              onTap: () => showRecordEditorSheet(context, c, record: rec),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: EfChamferButton(
              label: tr.edit,
              style: EfActionStyle.primary,
              height: 46,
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
            child: EfChamferButton(
              label: tr.btnClockIn,
              icon: Icons.play_arrow_sharp,
              style: EfActionStyle.primary,
              height: 46,
              onTap: () => c.punchInNow(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: EfChamferButton(
              label: tr.rest,
              style: EfActionStyle.secondary,
              height: 46,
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
          child: EfChamferButton(
            label: tr.btnClockOut,
            icon: Icons.stop_sharp,
            style: EfActionStyle.primary,
            height: 46,
            onTap: () => _showConfirmDialog(context, pal, tr, c),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 1,
          child: EfChamferButton(
            label: tr.rest,
            style: EfActionStyle.secondary,
            height: 46,
            onTap: () => c.toggleRestDay(today),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyOverviewPanel(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    Summary summary,
    PaySettings s,
  ) {
    final tr = S.of(context);
    final dedEnabled = s.deduction.enabled;

    return EfBox(
      padding: const EdgeInsets.all(16),
      onTap: () => c.setTab(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(
            en: 'MONTHLY TELEMETRY // ${summary.month}',
            title: tr.monthOverview,
            trailing: Icon(Icons.chevron_right_sharp, size: 18, color: pal.ink2),
          ),
          const SizedBox(height: 10),
          EfIndexedRow(
            index: 1,
            label: dedEnabled ? tr.monthNetEst : tr.monthGrossEst,
            subtitle: dedEnabled ? tr.includesDgTax : tr.tapForBreakdown,
            value: Pay.money(dedEnabled ? summary.netPay : summary.totalGross),
            highlight: true,
          ),
          EfIndexedRow(
            index: 2,
            label: tr.attendanceDays,
            value: tr.en ? '${summary.totals.days} d' : '${summary.totals.days} 天',
          ),
          EfIndexedRow(
            index: 3,
            label: tr.totalOt,
            value: Pay.durationText(summary.totals.otMinutes),
          ),
          EfIndexedRow(
            index: 4,
            label: tr.otHourlyRate,
            value: '${Pay.money(Pay.hourlyRate(s))}/h',
          ),
        ],
      ),
    );
  }

  /// 哲人名言卡（纯英文 / 原文，点击随机切换）
  Widget _buildPhilosopherQuote(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
  ) {
    final tr = S.of(context);
    final q = c.footQuote;
    if (q.text.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: c.cycleQuote,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: pal.panel,
          border: Border.all(color: pal.rule, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '// APHORISM',
                  style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 1.2),
                ),
                Text(
                  tr.tapNextQuote,
                  style: EfMono.tag(8.5, color: pal.ink2, letterSpacing: 0.8),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '“${q.text}”',
              style: TextStyle(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                color: pal.ink,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              q.source != null ? '— ${q.author}, ${q.source}' : '— ${q.author}',
              style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.4),
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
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
        backgroundColor: pal.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: pal.ink, width: 1.0),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EfSectionHeader(
                en: 'CONFIRM // CLOCK OUT',
                title: tr.confirmClockOutTitle,
              ),
              const SizedBox(height: 14),
              EfIndexedRow(
                index: 1,
                label: tr.punchSpan,
                value: '${rec.inTime} → $hm',
              ),
              EfIndexedRow(
                index: 2,
                label: tr.todayHours,
                value: Pay.durationText(calc.minutes),
              ),
              EfIndexedRow(
                index: 3,
                label: tr.validOt,
                value: Pay.durationText(calc.otMinutes),
              ),
              EfIndexedRow(
                index: 4,
                label: tr.todayOtPay,
                value: Pay.money(calc.pay),
                highlight: calc.pay > 0,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: EfChamferButton(
                      label: tr.waitABit,
                      style: EfActionStyle.secondary,
                      height: 42,
                      onTap: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: EfChamferButton(
                      label: tr.confirmClockOutBtn,
                      style: EfActionStyle.primary,
                      height: 42,
                      onTap: () {
                        Navigator.pop(ctx);
                        // 静默打卡与后台 WebDAV 同步，不弹多余同步提醒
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
}

/// 首页裂隙斜向光带 + 工程十字准星背景绘制器
class _RiftBackdropPainter extends CustomPainter {
  final Color signal;
  final Color rule;
  final Color ink2;
  final bool isDark;

  const _RiftBackdropPainter({
    required this.signal,
    required this.rule,
    required this.ink2,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 裂隙斜向色带（从右上方斜切至中下部，烘托佩丽卡焦点）
    final slashPath = Path()
      ..moveTo(size.width * 0.34, size.height)
      ..lineTo(size.width * 0.56, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.78)
      ..close();

    final fillPaint = Paint()
      ..color = signal.withValues(alpha: isDark ? 0.08 : 0.14)
      ..style = PaintingStyle.fill;
    canvas.drawPath(slashPath, fillPaint);

    // 1.5px 锋利裂隙主斜线
    final beamPaint = Paint()
      ..color = signal.withValues(alpha: isDark ? 0.65 : 0.85)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(size.width * 0.34, size.height),
      Offset(size.width * 0.56, 0),
      beamPaint,
    );

    // 细微辅助工程十字准星
    final crossPaint = Paint()
      ..color = rule
      ..strokeWidth = 1.0;
    final cx = size.width * 0.43;
    final cy = size.height * 0.52;
    canvas.drawLine(Offset(cx - 10, cy), Offset(cx + 10, cy), crossPaint);
    canvas.drawLine(Offset(cx, cy - 10), Offset(cx, cy + 10), crossPaint);
  }

  @override
  bool shouldRepaint(covariant _RiftBackdropPainter oldDelegate) =>
      oldDelegate.signal != signal ||
      oldDelegate.rule != rule ||
      oldDelegate.isDark != isDark;
}
