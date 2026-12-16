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
import '../logic/task.dart';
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
                    _buildTodayTasksPanel(context, pal, c, today),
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

  /// 顶栏：左侧日期 + 品牌（去掉多余顶栏时钟），右侧彩色语义天气胶囊
  Widget _buildTopBar(BuildContext context, EndShiftColors pal, AppController c) {
    final tr = S.of(context);
    final lunar = Lunar.lunarText(_now.year, _now.month, _now.day);
    final w = c.weather;
    final dateLine = tr.en
        ? '${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} · ${tr.weekdayShort(_now.weekday)}'
        : '${_now.month}月${_now.day}日 · ${tr.weekdayShort(_now.weekday)} · ${lunar.displayLabel}';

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
                  style: EfType.ui(21, weight: 800, color: pal.ink, height: 1.05),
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
                        w.city.startsWith('东莞') && w.city.length > 2 ? w.city.substring(2) : w.city,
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
                      c.weatherLoading ? tr.fetching : (c.city.startsWith('东莞') && c.city.length > 2 ? c.city.substring(2) : c.city),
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

        return SizedBox(
          height: 222,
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
                top: 14,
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
                bottom: 12,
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
                        '${c.activeRegion.code} · ${c.city}',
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

    final clockStr =
        '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}:${Pay.pad2(_now.second)}';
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
                  Text(
                    clockStr,
                    style: EfMono.num(
                      14,
                      weight: FontWeight.w800,
                      color: pal.ink,
                      letterSpacing: 0.4,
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
          const SizedBox(height: 14),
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
                height: 62,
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
        icon: Icons.wb_sunny_outlined,
        style: EfActionStyle.rest,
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
              style: EfActionStyle.rest,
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
            style: EfActionStyle.rest,
            height: 46,
            onTap: () => c.toggleRestDay(today),
          ),
        ),
      ],
    );
  }

  /// 今日待办与短信任务日志卡片（严格上限 3 条未完成 + 勾选平滑淡出 + 左滑删除防重扫 + 溢出直达全部）
  Widget _buildTodayTasksPanel(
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

    final titleText = pendingCount > maxVisible
        ? '${tr.todayTasksTitle} ($maxVisible/$pendingCount)'
        : pendingCount > 0
            ? '${tr.todayTasksTitle} ($pendingCount)'
            : tr.todayTasksTitle;

    return EfBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(
            title: titleText,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _miniActionBtn(
                  pal,
                  icon: Icons.sms_outlined,
                  label: tr.btnSyncSms,
                  onTap: () => _syncSmsQuick(context, tr, c),
                ),
                const SizedBox(width: 6),
                _miniActionBtn(
                  pal,
                  icon: Icons.add_sharp,
                  label: tr.t('Add', '添加', '新增'),
                  onTap: () => _showQuickAddTaskDialog(context, pal, tr, c, today),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => doneCount > 0
                  ? c.openRecordsSubTab(1)
                  : _showQuickAddTaskDialog(context, pal, tr, c, today),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: pal.subPanel,
                  border: Border.all(color: pal.rule),
                ),
                child: Row(
                  children: [
                    Icon(
                      doneCount > 0
                          ? Icons.task_alt_sharp
                          : Icons.check_circle_outline_sharp,
                      size: 15,
                      color: doneCount > 0 ? pal.restAccent : pal.ink2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        doneCount > 0
                            ? tr.t(
                                'All $doneCount tasks completed · View archive →',
                                '今日 $doneCount 条待办已全部完成 · 查看归档 →',
                                '今日 $doneCount 筆待辦已全部完成 · 查看歸檔 →',
                              )
                            : tr.t(
                                'No tasks today — tap Add or Sync SMS',
                                '今日暂无待办 · 点击添加或读取短信生成任务',
                                '今日暫無待辦 · 點擊新增或讀取簡訊產生任務',
                              ),
                        style: TextStyle(fontSize: 11.5, color: pal.ink2),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (int i = 0; i < visible.length; i++)
              _buildTodayTaskItem(context, pal, tr, c, visible[i], i > 0),
            if (overflowCount > 0) ...[
              const SizedBox(height: 6),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => c.openRecordsSubTab(1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: pal.subPanel,
                    border: Border.all(color: pal.rule),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr.t(
                          '$overflowCount more pending tasks · View all',
                          '还有 $overflowCount 条待办未显示 · 查看全部',
                          '還有 $overflowCount 筆待辦未顯示 · 查看全部',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: pal.ink2,
                        ),
                      ),
                      Icon(Icons.arrow_forward_sharp, size: 14, color: pal.ink),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _miniActionBtn(
    EndShiftColors pal, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: pal.subPanel,
          border: Border.all(color: pal.rule),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: pal.ink),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: pal.ink,
              ),
            ),
          ],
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

  Widget _buildTodayTaskItem(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    TaskItem task,
    bool showBorder,
  ) {
    final isCompleting = _completingTaskIds.contains(task.id);
    return Dismissible(
      key: ValueKey('home_task_${task.id}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.35},
      onDismissed: (_) => _dismissTaskWithUndo(context, tr, c, task),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        color: pal.danger,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.delete_outline_sharp, size: 16, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              tr.t('Delete', '删除', '刪除'),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 350),
        opacity: isCompleting ? 0.32 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _completeTaskWithFade(c, task),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: pal.panel,
              border: showBorder
                  ? Border(top: BorderSide(color: pal.rule, width: 1.0))
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  isCompleting
                      ? Icons.check_box_sharp
                      : Icons.check_box_outline_blank_sharp,
                  size: 18,
                  color: isCompleting ? pal.restAccent : pal.ink,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isCompleting ? pal.ink2 : pal.ink,
                      decoration: isCompleting ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (task.time.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(
                    task.time,
                    style: EfMono.tag(10, color: pal.ink2, letterSpacing: 0.2),
                  ),
                ],
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  color: task.source == 'sms'
                      ? pal.weatherRain.withValues(alpha: 0.14)
                      : pal.subPanel,
                  child: Text(
                    tr.taskCategoryLabel(task.category),
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: task.source == 'sms' ? pal.weatherRain : pal.ink2,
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
    showDialog(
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
            value: tr.en
                ? '${Pay.money(Pay.hourlyRate(s))}/h'
                : '${Pay.money(Pay.hourlyRate(s))}/时',
          ),
        ],
      ),
    );
  }

  /// 哲人名言卡（名言正文保留英文/原文，外框标题纯净单语）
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
                  tr.aphorismTitle,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: pal.ink2,
                  ),
                ),
                Text(
                  tr.tapNextQuote,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: pal.ink2,
                  ),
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
