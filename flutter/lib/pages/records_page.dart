import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../logic/calendar.dart';

class RecordsPage extends StatefulWidget {
  final AppController controller;
  const RecordsPage({super.key, required this.controller});

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final month = c.state.month;
    final monthRecords = c.records.where((r) => r.date.startsWith(month)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(
        title: const Text('记录'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showEditSheet(c, null),
            tooltip: '补记',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildMonthNav(c, month),
            Expanded(
              child: monthRecords.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: monthRecords.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AppColors.line),
                      itemBuilder: (context, i) {
                        final rec = monthRecords[i];
                        return _buildRecordTile(c, rec);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthNav(AppController c, String month) {
    final p = month.split('-');
    final year = int.parse(p[0]);
    final mon = int.parse(p[1]);
    final label = '$year年$mon月';

    void shift(int delta) {
      var y = year;
      var m = mon + delta;
      if (m < 1) {
        m = 12;
        y--;
      } else if (m > 12) {
        m = 1;
        y++;
      }
      c.setMonth('$y-${Pay.pad2(m)}');
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => shift(-1),
          ),
          Text(label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => shift(1),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wb_sunny_outlined, size: 48, color: AppColors.seaLight),
          SizedBox(height: 12),
          Text('这个月还没有记录', style: TextStyle(color: AppColors.inkSoft)),
        ],
      ),
    );
  }

  Widget _buildRecordTile(AppController c, WorkRecord rec) {
    final calc = Pay.calcRecord(rec, c.settings,
        dayTypeResolver: CalendarData.typeOf);
    final d = DateTime.parse(rec.date);
    final weekdays = ['一', '二', '三', '四', '五', '六', '日'];

    Color typeColor;
    switch (calc.type) {
      case DayType.weekend:
        typeColor = AppColors.sea;
        break;
      case DayType.holiday:
        typeColor = AppColors.coral;
        break;
      default:
        typeColor = AppColors.inkSoft;
    }

    return InkWell(
      onTap: () => _showEditSheet(c, rec),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            // 日期
            Column(
              children: [
                Text('${d.day}',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
                Text('周${weekdays[d.weekday - 1]}',
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.inkSoft)),
              ],
            ),
            const SizedBox(width: 16),
            // 时间与类型
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rec.outTime != null
                        ? '${rec.inTime} - ${rec.outTime}'
                        : '${rec.inTime} 上班中',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(calc.typeLabel,
                            style: TextStyle(
                                fontSize: 10, color: typeColor)),
                      ),
                      if (rec.auto) ...[
                        const SizedBox(width: 6),
                        const Text('自动',
                            style: TextStyle(
                                fontSize: 10, color: AppColors.inkSoft)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // 加班费
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  calc.otMinutes > 0 ? Pay.money(calc.pay) : '—',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.coral),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Pay.durationText(calc.minutes)}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.inkSoft),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 补记 / 编辑弹层
  void _showEditSheet(AppController c, WorkRecord? rec) {
    final dateCtrl = TextEditingController(text: rec?.date ?? Pay.dateKey(DateTime.now()));
    final inCtrl = TextEditingController(text: rec?.inTime ?? '09:00');
    final outCtrl = TextEditingController(text: rec?.outTime ?? '');
    final breakCtrl = TextEditingController(
        text: '${rec?.breakMin ?? c.settings.breakMin}');
    final otStartCtrl = TextEditingController(
        text: _minToHM(rec?.otStartMin ?? c.settings.otStartMin));
    final noteCtrl = TextEditingController(text: rec?.note ?? '');
    var dayType = rec?.dayType ?? DayType.workday;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(rec == null ? '补记' : '修改记录',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _field('日期', dateCtrl, hint: 'YYYY-MM-DD'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field('上班', inCtrl)),
                  const SizedBox(width: 12),
                  Expanded(child: _field('下班（留空=进行中）', outCtrl)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _field('休息（分钟）', breakCtrl)),
                  const SizedBox(width: 12),
                  Expanded(child: _field('加班起点', otStartCtrl)),
                ],
              ),
              const SizedBox(height: 12),
              _field('备注', noteCtrl),
              const SizedBox(height: 16),
              // 套用班次
              OutlinedButton.icon(
                onPressed: () {
                  inCtrl.text = c.settings.shiftAMIn;
                  outCtrl.text = c.settings.shiftPMOut;
                  breakCtrl.text = '${Pay.shiftBreakMinutes(c.settings)}';
                },
                icon: const Icon(Icons.schedule),
                label: const Text('套用班次时间'),
              ),
              const SizedBox(height: 12),
              // 类型选择
              Row(
                children: [
                  const Text('类型：',
                      style: TextStyle(color: AppColors.inkSoft)),
                  ChoiceChip(
                    label: const Text('工作日'),
                    selected: dayType == DayType.workday,
                    onSelected: (_) => setState(() => dayType = DayType.workday),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('周末'),
                    selected: dayType == DayType.weekend,
                    onSelected: (_) => setState(() => dayType = DayType.weekend),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('节假日'),
                    selected: dayType == DayType.holiday,
                    onSelected: (_) => setState(() => dayType = DayType.holiday),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (rec != null)
                TextButton.icon(
                  onPressed: () {
                    c.deleteRecord(rec.id);
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                  label: const Text('删除这条记录',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ElevatedButton(
                onPressed: () {
                  final date = dateCtrl.text.trim();
                  final inT = inCtrl.text.trim();
                  final outT = outCtrl.text.trim();
                  if (date.isEmpty || inT.isEmpty) return;
                  c.upsertRecord(WorkRecord(
                    id: rec?.id ?? '${DateTime.now().millisecondsSinceEpoch}',
                    date: date,
                    inTime: inT,
                    outTime: outT.isEmpty ? null : outT,
                    breakMin: int.tryParse(breakCtrl.text) ?? 0,
                    otStartMin: Pay.toMinutes(otStartCtrl.text),
                    dayType: dayType,
                    note: noteCtrl.text,
                    auto: rec?.auto ?? false,
                  ));
                  Navigator.pop(ctx);
                },
                child: const Text('保存'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          decoration: InputDecoration(hintText: hint, isDense: true),
        ),
      ],
    );
  }

  String _minToHM(int? min) {
    if (min == null) return '18:00';
    final h = min ~/ 60;
    final m = min % 60;
    return '${Pay.pad2(h)}:${Pay.pad2(m)}';
  }
}
