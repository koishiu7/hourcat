import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/niri_motion.dart';
import '../ef/tokens.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
import '../logic/task.dart';
import '../logic/weather.dart';
import '../logic/quotes.dart';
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
  final Set<String> _completingTaskIds = {};
  DateTime _now = DateTime.now();
  late final ValueNotifier<DateTime> _clockNotifier = ValueNotifier<DateTime>(_now);
  int _lastCheckedMinute = -1;

  @override
  void initState() {
    super.initState();
    _lastCheckedMinute = _now.minute;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.loaded) {
        widget.controller.checkAutoClockIn();
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      // Per-second updates only repaint the HH:mm:ss readout via _clockNotifier,
      // avoiding full-page rebuilds and Pay.summarize() every second during swipes.
      _clockNotifier.value = now;
      if (now.minute != _lastCheckedMinute) {
        _lastCheckedMinute = now.minute;
        setState(() => _now = now);
        if (widget.controller.loaded) {
          widget.controller.checkAutoClockIn(now);
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _clockNotifier.dispose();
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
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                  children: [
                    _buildTopBar(context, pal, c),
                    const SizedBox(height: 7),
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
                    const SizedBox(height: 7),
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
                    const SizedBox(height: 8),
                    _buildBentoOverviewAndTasks(context, pal, c, today, summary, s),
                    const SizedBox(height: 8),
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
    final now = _clockNotifier.value;
    final hm = '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}';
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

  /// 顶栏：左侧日期 + 品牌（去掉多余顶栏时钟），右侧彩色语义天气胶囊
  Widget _buildTopBar(BuildContext context, EndShiftColors pal, AppController c) {
    final tr = S.of(context);
    final lunar = Lunar.lunarText(_now.year, _now.month, _now.day);
    final w = c.weather;
    final dateLine = tr.en
        ? '${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} · ${tr.weekdayShort(_now.weekday)}'
        : '${_now.month}月${_now.day}日 · ${tr.weekdayShort(_now.weekday)} · ${lunar.displayLabel}';

    return Container(
      padding: const EdgeInsets.only(bottom: 6),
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
                  dateLine,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: pal.ink2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  S.appName,
                  style: EfType.ui(19, weight: 800, color: pal.ink, height: 1.05),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                      size: 15,
                      color: weatherIconColor(pal, w.iconKey),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${w.temp.round()}°',
                      style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
                    ),
                    Container(
                      width: 1,
                      height: 11,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: pal.rule,
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 68),
                      child: Text(
                        cityDisplayName(w.city, en: tr.en),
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
                    Container(
                      width: 6,
                      height: 6,
                      color: weatherIconColor(pal, w.iconKey),
                    ),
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
                      c.weatherLoading ? tr.fetching : cityDisplayName(c.city, en: tr.en),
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
    final latDir = c.cityInfo.lat >= 0 ? 'N' : 'S';
    final lonDir = c.cityInfo.lon >= 0 ? 'E' : 'W';
    final latStr = '${c.cityInfo.lat.abs().toStringAsFixed(2)}°$latDir';
    final lonStr = '${c.cityInfo.lon.abs().toStringAsFixed(2)}°$lonDir';
    final accentBar = isRest
        ? pal.restAccent
        : (isActiveAccent ? pal.signal : pal.ink);

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final w = constraints.maxWidth;
        final hudWidth = (w * 0.44).clamp(132.0, 172.0);
        final artWidth = (w * 0.68).clamp(210.0, 290.0);

        return RepaintBoundary(
          child: SizedBox(
            height: 152,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _RiftBackdropPainter(
                        signal: isRest ? pal.restAccent : pal.signal,
                        rule: pal.rule,
                        ink2: pal.ink2,
                        isDark: pal.isDark,
                      ),
                    ),
                  ),
                ),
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
              Positioned(
                left: 0,
                top: 6,
                width: hudWidth,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(9, 6, 8, 6),
                  decoration: BoxDecoration(
                    color: pal.paper.withValues(alpha: 0.78),
                    border: Border(
                      left: BorderSide(color: accentBar, width: 2.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 6, height: 6, color: accentBar),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: isRest
                                    ? pal.restAccent
                                    : (isActiveAccent && pal.isDark
                                        ? pal.signal
                                        : pal.ink2),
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
              Positioned(
                left: 0,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  color: pal.paper.withValues(alpha: 0.76),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        latStr,
                        style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.4),
                      ),
                      Text(
                        lonStr,
                        style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.4),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${c.activeRegion.code} · ${cityDisplayName(c.city, en: tr.en)}',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: pal.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        );
      },
    );
  }

  /// 极简纯仪表模式状态条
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
    final barColor = isRest
        ? pal.restAccent
        : (isActiveAccent ? pal.signal : pal.ink);

    return EfBox(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(width: 3, height: 28, color: barColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isRest ? pal.restAccent : pal.ink2,
                  ),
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

  /// 核心时钟与打卡主面板：上方实时时钟 + 状态徽章，下方清晰显示上班时间与今日累计工时/加班收益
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

    final brkMin = rec?.breakMin ?? Pay.shiftBreakMinutes(c.settings);
    final workTimeLine = isRest
        ? tr.t('Rest day · No shift', '今日休息 · 无需打卡', '今日休息 · 無需打卡')
        : rec == null
            ? tr.t(
                'Shift ${c.settings.shiftAMIn}–${c.settings.shiftPMOut}',
                '班次 ${c.settings.shiftAMIn}–${c.settings.shiftPMOut}',
                '班次 ${c.settings.shiftAMIn}–${c.settings.shiftPMOut}',
              )
            : rec.outTime == null
                ? tr.t(
                    'In ${rec.inTime} · Break ${brkMin}m',
                    '上班 ${rec.inTime} · 午休 $brkMin 分钟',
                    '上班 ${rec.inTime} · 午休 $brkMin 分鐘',
                  )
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_sharp, size: 14, color: pal.ink2),
                  const SizedBox(width: 6),
                  ValueListenableBuilder<DateTime>(
                    valueListenable: _clockNotifier,
                    builder: (_, t, _) => Text(
                      '${Pay.pad2(t.hour)}:${Pay.pad2(t.minute)}:${Pay.pad2(t.second)}',
                      style: EfMono.num(
                        14,
                        weight: FontWeight.w800,
                        color: pal.ink,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isRest
                      ? pal.restBg
                      : (statusHighlight ? pal.signal : Colors.transparent),
                  border: Border.all(
                    color: isRest
                        ? pal.restAccent
                        : (statusHighlight ? pal.signal : pal.ink),
                    width: 1.0,
                  ),
                ),
                child: Text(
                  statusStamp,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: isRest
                        ? pal.restAccent
                        : (statusHighlight ? pal.onSignal : pal.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                          36,
                          weight: FontWeight.w900,
                          color: pal.ink,
                          height: 0.98,
                          letterSpacing: -1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      workTimeLine,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isRest ? pal.restAccent : pal.ink2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 48,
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
                            24,
                            weight: FontWeight.w900,
                            color: (calc?.pay ?? 0) > 0 ? pal.onSignal : pal.ink,
                            height: 1.05,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      otMin > 0
                          ? '${tr.validOt} ${Pay.durationText(otMin)}'
                          : tr.t('Unit ${c.settings.otUnitMin}m',
                              '每满 ${c.settings.otUnitMin} 分钟计',
                              '每滿 ${c.settings.otUnitMin} 分鐘計'),
                      style: TextStyle(fontSize: 10.5, color: pal.ink2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          EfSteppedWorkBar(
            normalMinutes: normalMin,
            otMinutes: otMin,
            targetMinutes: stdMin,
          ),
          const SizedBox(height: 10),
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
        icon: Icons.wb_sunny_outlined,
        style: EfActionStyle.rest,
        height: 40,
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
              height: 40,
              onTap: () => showRecordEditorSheet(context, c, record: rec),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: EfChamferButton(
              label: tr.edit,
              style: EfActionStyle.primary,
              height: 40,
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
              height: 40,
              onTap: () => c.punchInNow(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: EfChamferButton(
              label: tr.rest,
              style: EfActionStyle.rest,
              height: 40,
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
            height: 40,
            onTap: () => _showConfirmDialog(context, pal, tr, c),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 1,
          child: EfChamferButton(
            label: tr.rest,
            style: EfActionStyle.rest,
            height: 40,
            onTap: () => c.toggleRestDay(today),
          ),
        ),
      ],
    );
  }

  /// 现代双栏 Bento 驾驶舱：左侧「本月概览」+ 右侧「今日待办」，实现一屏尽览零冗余滚动
  Widget _buildBentoOverviewAndTasks(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    String today,
    Summary summary,
    PaySettings s,
  ) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 10,
            child: _buildCompactMonthlyBento(context, pal, c, summary, s),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 11,
            child: _buildCompactTasksBento(context, pal, c, today),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactMonthlyBento(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    Summary summary,
    PaySettings s,
  ) {
    final tr = S.of(context);
    final dedEnabled = s.deduction.enabled;
    final primaryVal = Pay.money(dedEnabled ? summary.netPay : summary.totalGross);

    return EfBox(
      padding: const EdgeInsets.all(10),
      onTap: () => c.setTab(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 3, height: 11, color: pal.ink),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  tr.monthOverview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pal.ink,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_sharp, size: 14, color: pal.ink2),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            dedEnabled ? tr.monthNetEst : tr.monthGrossEst,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: pal.ink2),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              color: pal.signal,
              child: Text(
                primaryVal,
                style: EfMono.num(19, weight: FontWeight.w900, color: pal.onSignal),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: pal.rule),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.attendanceDays,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, color: pal.ink2),
                    ),
                    Text(
                      tr.en ? '${summary.totals.days}d' : '${summary.totals.days}天',
                      style: EfMono.num(11.5, weight: FontWeight.w800, color: pal.ink),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.totalOt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 9, color: pal.ink2),
                    ),
                    Text(
                      Pay.durationText(summary.totals.otMinutes),
                      style: EfMono.num(11.5, weight: FontWeight.w800, color: pal.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTasksBento(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
    String today,
  ) {
    const int maxVisible = 3;
    final tr = S.of(context);
    final allToday = c.tasksForDate(today);
    final pendingList = c.todayPendingTasks();
    final pendingCount = pendingList.length;
    final doneCount = allToday.length - pendingCount;
    final visible = pendingList.take(maxVisible).toList();
    final overflowCount = pendingCount - visible.length;

    return EfBox(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 3, height: 11, color: pal.ink),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  pendingCount > 0 ? '${tr.todayTasksTitle} ($pendingCount)' : tr.todayTasksTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pal.ink,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _syncSmsQuick(context, tr, c),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Icon(Icons.sms_outlined, size: 13.5, color: pal.ink),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showQuickAddTaskDialog(context, pal, tr, c, today),
                child: Padding(
                  padding: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
                  child: Icon(Icons.add_sharp, size: 15, color: pal.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (visible.isEmpty)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => doneCount > 0
                    ? c.openRecordsSubTab(1)
                    : _showQuickAddTaskDialog(context, pal, tr, c, today),
                child: Container(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: pal.subPanel,
                    border: Border.all(color: pal.rule),
                  ),
                  child: Text(
                    doneCount > 0
                        ? tr.t('All $doneCount done →', '今日 $doneCount 条已完成 →', '今日 $doneCount 筆已完成 →')
                        : tr.t('Tap + or SMS', '点 + 或短信生成', '點 + 或簡訊產生'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: pal.ink2),
                  ),
                ),
              ),
            )
          else ...[
            for (int i = 0; i < visible.length; i++)
              _buildCompactTaskChip(context, pal, tr, c, visible[i], i > 0),
            if (overflowCount > 0)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => c.openRecordsSubTab(1),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    tr.t('+$overflowCount more →', '还有 $overflowCount 条 · 全部 →', '還有 $overflowCount 筆 · 全部 →'),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: pal.ink2,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactTaskChip(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    TaskItem task,
    bool showTopBorder,
  ) {
    final isCompleting = _completingTaskIds.contains(task.id);
    return Dismissible(
      key: ValueKey('bento_task_${task.id}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.35},
      onDismissed: (_) => _dismissTaskWithUndo(context, tr, c, task),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        color: pal.danger,
        child: const Icon(Icons.delete_outline_sharp, size: 13, color: Colors.white),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 350),
        opacity: isCompleting ? 0.3 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _completeTaskWithFade(c, task),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: showTopBorder
                ? BoxDecoration(border: Border(top: BorderSide(color: pal.rule, width: 0.8)))
                : null,
            child: Row(
              children: [
                Icon(
                  isCompleting ? Icons.check_box_sharp : Icons.check_box_outline_blank_sharp,
                  size: 13,
                  color: isCompleting ? pal.restAccent : pal.ink2,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: pal.ink,
                      decoration: isCompleting ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _completeTaskWithFade(AppController c, TaskItem task) {
    if (_completingTaskIds.contains(task.id)) return;
    setState(() => _completingTaskIds.add(task.id));
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      c.toggleTaskDone(task.id);
      setState(() => _completingTaskIds.remove(task.id));
    });
  }

  void _dismissTaskWithUndo(BuildContext context, S tr, AppController c, TaskItem task) {
    final removed = c.deleteTask(task.id);
    if (removed == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: Text(
            removed.source == 'sms'
                ? tr.t(
                    'Dismissed SMS task (will not rescan)',
                    '已删除并忽略该短信，下次读取不会重复导入',
                    '已刪除並忽略該簡訊，下次讀取不會重複匯入',
                  )
                : tr.t('Task deleted', '已删除待办', '已刪除待辦'),
          ),
          action: SnackBarAction(
            label: tr.t('Undo', '撤销', '復原'),
            onPressed: () => c.restoreTask(removed),
          ),
        ),
      );
  }

  Future<void> _syncSmsQuick(
    BuildContext context,
    S tr,
    AppController c,
  ) async {
    final (resp, parsed) = await c.syncTasksFromDeviceSms(days: 7);
    if (!context.mounted) return;
    if (resp.permissionDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr.t(
            'SMS permission denied. You can still paste SMS in Logs → Tasks.',
            '未授予短信读取权限，也可在「记录 → 待办」中粘贴短信自动识别',
            '未授予簡訊讀取權限，也可在「記錄 → 待辦」中貼上簡訊自動識別',
          )),
        ),
      );
      return;
    }
    if (!resp.ok || parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resp.error ?? tr.t('SMS sync unavailable', '无法读取短信', '無法讀取簡訊'))),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr.t(
          'Scanned ${parsed.scannedCount} SMS · Added ${parsed.addedCount} tasks',
          '已扫描 ${parsed.scannedCount} 条短信 · 新增 ${parsed.addedCount} 条待办',
          '已掃描 ${parsed.scannedCount} 則簡訊 · 新增 ${parsed.addedCount} 筆待辦',
        )),
      ),
    );
  }

  void _showQuickAddTaskDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    String date,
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
              EfSectionHeader(title: tr.btnAddTask),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                style: TextStyle(color: pal.ink, fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: tr.t('What needs to be done?', '待办内容', '待辦內容'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: timeCtrl,
                style: EfMono.num(13.5, color: pal.ink),
                decoration: InputDecoration(
                  labelText: tr.t('Time (optional, e.g. 14:30)', '时间（选填，如 14:30）', '時間（選填，如 14:30）'),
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
                            date: date,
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

  /// 紧凑每日哲人名言条（783+ 每日不重样，点击随机切换）
  Widget _buildPhilosopherQuote(
    BuildContext context,
    EndShiftColors pal,
    AppController c,
  ) {
    final q = c.footQuote;
    if (q.text.isEmpty) return const SizedBox.shrink();
    final idx = quoteIndex(q);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: c.cycleQuote,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: pal.panel,
          border: Border.all(color: pal.rule, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '“${q.text}”',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: pal.ink,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    q.source != null ? '— ${q.author}, ${q.source}' : '— ${q.author}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.3),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '#$idx/${quotes.length}',
                  style: EfMono.tag(9, color: pal.ink2, letterSpacing: 0.3),
                ),
              ],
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
    final now = _clockNotifier.value;
    final hm = '${Pay.pad2(now.hour)}:${Pay.pad2(now.minute)}';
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

    showNiriDialog(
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
              EfSectionHeader(title: tr.confirmClockOutTitle),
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

    final beamPaint = Paint()
      ..color = signal.withValues(alpha: isDark ? 0.65 : 0.85)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(size.width * 0.34, size.height),
      Offset(size.width * 0.56, 0),
      beamPaint,
    );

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
