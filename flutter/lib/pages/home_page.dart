import 'package:flutter/material.dart';
import 'dart:async';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';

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

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('工时娘', style: TextStyle(fontWeight: FontWeight.w700)),
            Text(
              c.topQuote.text.isEmpty ? '' : '"${c.topQuote.text}"',
              style: const TextStyle(fontSize: 10, color: AppColors.seaLight),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        toolbarHeight: 64,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(c, today, rec, isRest, dayType),
              const SizedBox(height: 16),
              _buildClock(),
              const SizedBox(height: 16),
              _buildStatus(c, rec, s),
              const SizedBox(height: 16),
              _buildPunchButton(c, rec, isRest, dayType),
              const SizedBox(height: 12),
              _buildRestToggle(c, today, isRest),
              const SizedBox(height: 20),
              _buildFootQuote(c),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppController c, String today, WorkRecord? rec, bool isRest,
      DayType dayType) {
    String pillText;
    Color pillBg;
    if (isRest) {
      pillText = '今天休息';
      pillBg = AppColors.seaLight;
    } else if (rec == null) {
      pillText = '未打卡';
      pillBg = AppColors.line;
    } else if (rec.outTime == null) {
      pillText = '上班中';
      pillBg = AppColors.coral;
    } else {
      pillText = '已收工';
      pillBg = AppColors.seaLight;
    }

    final weekdays = ['一', '二', '三', '四', '五', '六', '日'];
    final d = DateTime.parse(today);
    final dateLabel =
        '${d.year}年${d.month}月${d.day}日 · 周${weekdays[d.weekday - 1]}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(dateLabel,
            style: const TextStyle(
                fontSize: 13, color: AppColors.inkSoft, letterSpacing: 0.5)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.ink),
          ),
          child: Text(pillText,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
        ),
      ],
    );
  }

  Widget _buildClock() {
    final hm = Pay.pad2(_now.hour) + ':' + Pay.pad2(_now.minute);
    final sec = Pay.pad2(_now.second);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(hm,
                style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()])),
            Text(':$sec',
                style: const TextStyle(
                    fontSize: 22, color: AppColors.inkSoft)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatus(AppController c, WorkRecord? rec, PaySettings s) {
    if (rec == null) {
      return Text(
        '到 ${s.shiftAMIn} 自动记上班，等你就绪',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
      );
    }
    if (rec.outTime == null) {
      final inM = Pay.toMinutes(rec.inTime) ?? 0;
      final nowMin = _now.hour * 60 + _now.minute;
      final worked = nowMin - inM;
      final calc = Pay.calcRecord(
        WorkRecord(
          id: rec.id,
          date: rec.date,
          inTime: rec.inTime,
          outTime: Pay.pad2(_now.hour) + ':' + Pay.pad2(_now.minute),
          breakMin: rec.breakMin,
          otStartMin: rec.otStartMin,
          dayType: rec.dayType,
          auto: rec.auto,
        ),
        s,
        dayTypeResolver: CalendarData.typeOf,
      );
      return Column(
        children: [
          Text(
            '${rec.inTime} 上班 · 已 ${Pay.durationText(worked)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.ink, fontSize: 15),
          ),
          const SizedBox(height: 4),
          if (calc.otMinutes > 0)
            Text(
              '已加班 ${Pay.durationText(calc.otMinutes)}',
              style: const TextStyle(color: AppColors.coral, fontSize: 13),
            ),
        ],
      );
    }
    final calc = Pay.calcRecord(rec, s, dayTypeResolver: CalendarData.typeOf);
    return Column(
      children: [
        Text(
          '${rec.inTime} - ${rec.outTime} · ${Pay.durationText(calc.minutes)}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink, fontSize: 15),
        ),
        if (calc.otMinutes > 0)
          Text(
            '加班 ${Pay.durationText(calc.otMinutes)} · ${Pay.money(calc.pay)}',
            style: const TextStyle(color: AppColors.coral, fontSize: 13),
          ),
      ],
    );
  }

  Widget _buildPunchButton(
      AppController c, WorkRecord? rec, bool isRest, DayType dayType) {
    if (isRest) {
      return const SizedBox.shrink();
    }
    if (rec != null && rec.outTime != null) {
      return _buildPunch(
        '已收工',
        Colors.grey.shade300,
        AppColors.inkSoft,
        onTap: () => _showEditSheet(c, rec),
      );
    }
    final isWeekend = dayType == DayType.weekend || dayType == DayType.holiday;
    if (rec == null && isWeekend) {
      return Text(
        '今天${dayType.label}，好好休息',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.inkSoft, fontSize: 14),
      );
    }
    return _buildPunch(
      '下班打卡',
      AppColors.sea,
      Colors.white,
      onTap: () => _showConfirmDialog(c),
    );
  }

  Widget _buildPunch(String label, Color bg, Color fg,
      {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        height: 56,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: bg.withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
                color: fg, fontSize: 18, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildRestToggle(AppController c, String today, bool isRest) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => c.toggleRestDay(today),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isRest ? AppColors.coral : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.ink),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isRest ? Icons.self_improvement : Icons.self_improvement_outlined,
                  size: 16,
                  color: isRest ? Colors.white : AppColors.inkSoft,
                ),
                const SizedBox(width: 6),
                Text(
                  isRest ? '取消休息' : '今天休息',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isRest ? Colors.white : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFootQuote(AppController c) {
    if (c.footQuote.text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        '"${c.footQuote.text}" — ${c.footQuote.author}',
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
    final hm = Pay.pad2(_now.hour) + ':' + Pay.pad2(_now.minute);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('确认收工？',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              _infoRow('收工时间', hm),
              _infoRow('今日工时', Pay.durationText(calc.minutes)),
              _infoRow('加班时长', Pay.durationText(calc.otMinutes)),
              _infoRow('加班费', Pay.money(calc.pay)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.inkSoft,
                        side: const BorderSide(color: AppColors.line),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text('再等等'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        c.punchOut();
                      },
                      child: const Text('确认收工'),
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

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.inkSoft, fontSize: 14)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 15)),
        ],
      ),
    );
  }

  void _showEditSheet(AppController c, WorkRecord rec) {
    // 已收工，跳到记录页编辑（简化处理）
    c.setTab(1);
  }
}
