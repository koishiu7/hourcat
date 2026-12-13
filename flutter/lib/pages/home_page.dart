import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';
import '../logic/lunar.dart';
import '../logic/i18n.dart';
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
    final p = GlassPalette.of(context);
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
    final coord =
        '+ ${c.cityInfo.lat.toStringAsFixed(2)}°N · ${c.cityInfo.lon.toStringAsFixed(2)}°E // ${c.city}';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassStageBackground(
        showHeroBackdrop: true,
        coordLabel: coord,
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context, p, c),
                const SizedBox(height: 6),
                // Z1 破框透明立绘层 + HUD 通讯条 + Z2 重叠透光毛玻璃打卡卡
                _buildLayeredHeroStage(context, p, c, today, rec, isRest, dayType, liveCalc),
                const SizedBox(height: 12),
                _buildDualMetrics(p, c, liveCalc, summary),
                const SizedBox(height: 12),
                _buildMonthlyOverviewCard(p, c, summary, s),
                const SizedBox(height: 16),
                _buildFootQuote(p, c),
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

  Widget _buildTopBar(BuildContext context, GlassPalette p, AppController c) {
    final tr = S.of(context);
    const wk = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final lunar = Lunar.lunarText(_now.year, _now.month, _now.day);
    final w = c.weather;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.en
                    ? '${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} ${wk[_now.weekday - 1]} · 24H'
                    : '${Pay.pad2(_now.month)}.${Pay.pad2(_now.day)} ${wk[_now.weekday - 1]} · ${lunar.displayLabel}',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: p.inkSoft,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    S.appName,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                      letterSpacing: -0.4,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.primary.withValues(alpha: p.isDark ? 0.22 : 0.14),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: p.primary.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      'v3.1',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: p.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => showCityPickerSheet(context, c),
          child: GlassCard(
            radius: 999,
            blur: 14,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (w != null) ...[
                  Icon(
                    weatherIconData(w.iconKey),
                    size: 16,
                    color: weatherIconColor(w.iconKey, p),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${w.temp.round()}°',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: p.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Text('|', style: TextStyle(color: p.divider, fontSize: 11)),
                  ),
                  Text(
                    w.city.replaceFirst('东莞', ''),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
                    ),
                  ),
                ] else ...[
                  Icon(
                    c.weatherLoading
                        ? Icons.sync_rounded
                        : Icons.cloud_queue_rounded,
                    size: 15,
                    color: p.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    c.weatherLoading ? tr.fetching : c.city,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 核心 3 层景深舞台：Z1 破框立绘 + 左上 HUD 通讯提示条 + Z2 重叠透光毛玻璃打卡卡
  Widget _buildLayeredHeroStage(
    BuildContext context,
    GlassPalette p,
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    final showMascot = c.mascotMode != 'minimal';
    final tr = S.of(context);
    final (hudTag, hudMsg, hudColor) =
        _dialogueForState(p, tr, c, rec, isRest, dayType, calc);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Z1：右侧破框透明立绘（腰部以下渐隐，自然透出在 Z2 毛玻璃卡片之后）
        if (showMascot)
          Positioned(
            right: c.mascotMode == 'endfield' ? -28 : -4,
            top: c.mascotMode == 'endfield' ? -10 : 8,
            child: IgnorePointer(
              child: SizedBox(
                width: c.mascotMode == 'endfield' ? 270 : 158,
                height: c.mascotMode == 'endfield' ? 290 : 210,
                child: ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0.0, 0.72, 1.0],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: c.mascotMode == 'endfield'
                      ? Image.asset(
                          'assets/images/endfield-mascot.png',
                          fit: BoxFit.contain,
                          alignment: Alignment.topRight,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.asset(
                            'assets/images/steam-girl.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                ),
              ),
            ),
          ),

        // 前景纵深列：左侧 HUD 通讯气泡 + 下方 Z2 透光毛玻璃打卡卡
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: showMascot ? 18 : 8),
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: showMascot
                      ? MediaQuery.of(context).size.width * 0.56
                      : double.infinity,
                ),
                child: GlassCard(
                  radius: 18,
                  blur: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: hudColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            hudTag,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: hudColor,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        hudMsg,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: showMascot ? 74 : 14),
            // Z2：前景透光毛玻璃主打卡卡（叠在立绘下方，透出衣角与背光）
            _buildPunchGlassCard(context, p, c, today, rec, isRest, dayType, calc),
          ],
        ),
      ],
    );
  }

  (String, String, Color) _dialogueForState(
    GlassPalette p,
    S tr,
    AppController c,
    WorkRecord? rec,
    bool isRest,
    DayType dayType,
    RecordCalc? calc,
  ) {
    if (isRest) {
      return (
        'STATUS // REST DAY',
        tr.en
            ? 'Rest day active. Recharge well — no clock-in required.'
            : '今日已标记休息，安心充电放松，无需打卡。',
        p.mintAccent,
      );
    }
    if (rec == null) {
      if (dayType == DayType.workday) {
        return (
          'STANDBY // ${c.settings.shiftAMIn}',
          tr.en
              ? 'Auto clock-in starts at ${c.settings.shiftAMIn}, or start manually anytime.'
              : '到 ${c.settings.shiftAMIn} 将自动开始计时，也可以现在手动打卡。',
          p.primary,
        );
      }
      return (
        'OFF DUTY // ${tr.dayTypeLabel(dayType)}',
        tr.en
            ? 'Today is ${tr.dayTypeLabel(dayType)}. Start manually if logging OT.'
            : '今天是${dayType.label}，好好享受假期；若需加班可手动开始。',
        p.secondary,
      );
    }
    if (rec.outTime == null) {
      final ot = calc?.otMinutes ?? 0;
      if (ot > 0) {
        return (
          'PROTOCOL // OT ×${c.settings.weekdayRate}',
          tr.en
              ? 'Logged ${Pay.durationText(ot)} OT. Wrap up safely when ready.'
              : '已有效加班 ${Pay.durationText(ot)}，辛苦了，收工路上记得注意安全。',
          p.otAccent,
        );
      }
      return (
        'SHIFT // ON DUTY',
        tr.en
            ? 'On shift since ${rec.inTime}. All metrics nominal.'
            : '${rec.inTime} 已到岗，当前平稳推进中，保持节奏。',
        p.primary,
      );
    }
    final ot = calc?.otMinutes ?? 0;
    return (
      'SHIFT // COMPLETE',
      tr.en
          ? (ot > 0
              ? 'Shift complete! Earned ${Pay.money(calc!.pay)} OT pay.'
              : 'Shift complete on schedule. Have a restful evening.')
          : (ot > 0
              ? '今日已收工！收获加班费 ${Pay.money(calc!.pay)}，好好休息吧。'
              : '今日准点收工，辛苦了，祝今晚好梦。'),
      p.mintAccent,
    );
  }

  Widget _buildPunchGlassCard(
    BuildContext context,
    GlassPalette p,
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

    final hm = '${Pay.pad2(_now.hour)}:${Pay.pad2(_now.minute)}';
    final sec = Pay.pad2(_now.second);

    String statusPill;
    Color statusColor;
    if (isRest) {
      statusPill = tr.statusRest;
      statusColor = p.mintAccent;
    } else if (rec == null) {
      statusPill = tr.statusStandby;
      statusColor = p.inkSoft;
    } else if (rec.outTime == null) {
      statusPill = otMin > 0 ? tr.statusOvertime : tr.statusWorking;
      statusColor = otMin > 0 ? p.otAccent : p.primary;
    } else {
      statusPill = tr.statusDone;
      statusColor = p.mintAccent;
    }

    final topInfo = rec == null
        ? '${tr.en ? 'SHIFT' : '班次'} ${c.settings.shiftAMIn}–${c.settings.shiftPMOut} · 24H'
        : rec.outTime == null
            ? '${rec.inTime} ${tr.en ? 'IN' : '上班'} · ${tr.en ? 'BRK' : '午休'} ${rec.breakMin ?? Pay.shiftBreakMinutes(c.settings)}m'
            : '${rec.inTime} → ${rec.outTime} · 24H';

    return GlassCard(
      radius: 26,
      blur: 20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                topInfo,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: p.inkSoft,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: p.isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusColor.withValues(alpha: 0.38)),
                ),
                child: Text(
                  statusPill,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    hm,
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                      letterSpacing: -1,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    ':$sec',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(tr.todayHours, style: TextStyle(fontSize: 10.5, color: p.inkSoft)),
                  const SizedBox(height: 2),
                  Text(
                    Pay.durationText(workedMin),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: otMin > 0 ? p.otAccent : p.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          GlassWorkProgressBar(
            normalMinutes: normalMin,
            otMinutes: otMin,
            targetMinutes: stdMin,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STD ${Pay.durationText(stdMin)}',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.inkSoft,
                ),
              ),
              Text(
                otMin > 0
                    ? 'OT +${Pay.durationText(otMin)} · ${Pay.money(calc!.pay)}'
                    : 'OT 0h00 · ${Pay.pad2(c.settings.otStartMin ~/ 60)}:${Pay.pad2(c.settings.otStartMin % 60)}+',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: otMin > 0 ? p.otAccent : p.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildActionRow(context, p, tr, c, today, rec, isRest),
        ],
      ),
    );
  }

  Widget _buildActionRow(
    BuildContext context,
    GlassPalette p,
    S tr,
    AppController c,
    String today,
    WorkRecord? rec,
    bool isRest,
  ) {
    if (isRest) {
      return GlassSubButton(
        label: tr.btnCancelRest,
        icon: Icons.self_improvement_rounded,
        onTap: () => c.toggleRestDay(today),
      );
    }
    if (rec != null && rec.outTime != null) {
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: GlassSubButton(
              label: tr.btnDoneToday,
              icon: Icons.check_circle_outline_rounded,
              textColor: p.mintAccent,
              onTap: () => showRecordEditorSheet(context, c, record: rec),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: GlassSubButton(
              label: tr.edit,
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
            child: GlassGradientButton(
              label: tr.btnClockIn,
              icon: Icons.play_arrow_rounded,
              onTap: () => c.punchInNow(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 1,
            child: GlassSubButton(
              label: tr.rest,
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
          child: GlassGradientButton(
            label: tr.btnClockOut,
            icon: Icons.wb_twilight_rounded,
            onTap: () => _showConfirmDialog(context, p, tr, c),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 1,
          child: GlassSubButton(
            label: tr.rest,
            onTap: () => c.toggleRestDay(today),
          ),
        ),
      ],
    );
  }

  Widget _buildDualMetrics(
    GlassPalette p,
    AppController c,
    RecordCalc? calc,
    Summary summary,
  ) {
    final tr = S.of(context);
    final dedEnabled = c.settings.deduction.enabled;
    return Row(
      children: [
        Expanded(
          child: GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(15),
            onTap: () => c.setTab(1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr.todayOtPay, style: TextStyle(fontSize: 11.5, color: p.inkSoft)),
                const SizedBox(height: 6),
                Text(
                  Pay.money(calc?.pay ?? 0),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: (calc?.pay ?? 0) > 0 ? p.otAccent : p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  calc != null && calc.otMinutes > 0
                      ? '${tr.validOt} ${Pay.durationText(calc.otMinutes)}'
                      : (tr.en
                          ? 'Per ${c.settings.otUnitMin}m block'
                          : '每满 ${c.settings.otUnitMin} 分钟计'),
                  style: TextStyle(fontSize: 10.5, color: p.inkSoft),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GlassCard(
            radius: 20,
            padding: const EdgeInsets.all(15),
            onTap: () => c.setTab(2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dedEnabled ? tr.monthNetEst : tr.monthGrossEst,
                  style: TextStyle(fontSize: 11.5, color: p.inkSoft),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Pay.money(dedEnabled ? summary.netPay : summary.totalGross),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: dedEnabled ? p.mintAccent : p.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dedEnabled ? tr.includesDgTax : tr.tapForBreakdown,
                  style: TextStyle(fontSize: 10.5, color: p.inkSoft),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyOverviewCard(
    GlassPalette p,
    AppController c,
    Summary summary,
    PaySettings s,
  ) {
    final tr = S.of(context);
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(15),
      onTap: () => c.setTab(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(
            title: tr.monthOverview,
            code: summary.month,
            trailing: Icon(Icons.arrow_forward_ios_rounded, size: 13, color: p.inkSoft),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _miniItem(
                  p,
                  tr.attendanceDays,
                  tr.en ? '${summary.totals.days} d' : '${summary.totals.days} 天',
                  p.ink,
                ),
              ),
              Expanded(
                child: _miniItem(
                  p,
                  tr.totalOt,
                  Pay.durationText(summary.totals.otMinutes),
                  p.otAccent,
                ),
              ),
              Expanded(
                child: _miniItem(
                  p,
                  tr.otHourlyRate,
                  '${Pay.money(Pay.hourlyRate(s))}/h',
                  p.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniItem(GlassPalette p, String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10.5, color: p.inkSoft)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildFootQuote(GlassPalette p, AppController c) {
    if (c.footQuote.text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(
        '“${c.footQuote.text}” — ${c.footQuote.author}',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          color: p.inkSoft.withValues(alpha: 0.8),
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }

  void _showConfirmDialog(
      BuildContext context, GlassPalette p, S tr, AppController c) {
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
        backgroundColor: p.sheetBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.glassBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr.confirmClockOutTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 16),
              _infoRow(p, tr.punchSpan, '${rec.inTime} → $hm'),
              _infoRow(p, tr.todayHours, Pay.durationText(calc.minutes)),
              _infoRow(p, tr.validOt, Pay.durationText(calc.otMinutes)),
              _infoRow(p, tr.todayOtPay, Pay.money(calc.pay), highlight: true),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GlassSubButton(
                      label: tr.waitABit,
                      height: 44,
                      onTap: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: GlassGradientButton(
                      label: tr.confirmClockOutBtn,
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

  Widget _infoRow(GlassPalette p, String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: p.inkSoft, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: highlight ? p.otAccent : p.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
