import 'package:flutter/material.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';

class SettingsPage extends StatefulWidget {
  final AppController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final s = c.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSalaryCard(c, s),
            const SizedBox(height: 12),
            _buildShiftCard(c, s),
            const SizedBox(height: 12),
            _buildOvertimeCard(c, s),
            const SizedBox(height: 12),
            _buildAboutCard(c),
          ],
        ),
      ),
    );
  }

  Widget _buildSalaryCard(AppController c, PaySettings s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('薪资参数',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            _numField('底薪（元/月）', s.baseSalary,
                (v) => c.updateSettings(s.copyWith(baseSalary: v)),
                step: 100),
            const SizedBox(height: 8),
            _numField('加班基数（元/月）', s.otBase,
                (v) => c.updateSettings(s.copyWith(otBase: v)),
                hint: '东莞最低工资', step: 10),
            const SizedBox(height: 12),
            Text(
              '时薪 ${Pay.money(Pay.hourlyRate(s))} = ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()}',
              style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftCard(AppController c, PaySettings s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('班次预设',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _textField('上午上班', s.shiftAMIn,
                        (v) => c.updateSettings(s.copyWith(shiftAMIn: v)))),
                const SizedBox(width: 12),
                Expanded(
                    child: _textField('上午下班', s.shiftAMOut,
                        (v) => c.updateSettings(s.copyWith(shiftAMOut: v)))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                    child: _textField('下午上班', s.shiftPMIn,
                        (v) => c.updateSettings(s.copyWith(shiftPMIn: v)))),
                const SizedBox(width: 12),
                Expanded(
                    child: _textField('下午下班', s.shiftPMOut,
                        (v) => c.updateSettings(s.copyWith(shiftPMOut: v)))),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '班次总时长 ${Pay.durationText(Pay.shiftDuration(s))}（8 小时内按底薪）',
              style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOvertimeCard(AppController c, PaySettings s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('加班规则',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _textField('加班起点', _minToHM(s.otStartMin),
                        (v) {
                      final m = Pay.toMinutes(v);
                      if (m != null) {
                        c.updateSettings(s.copyWith(otStartMin: m));
                      }
                    })),
                const SizedBox(width: 12),
                Expanded(
                    child: _numField('最小单位（分钟）', s.otUnitMin.toDouble(),
                        (v) => c.updateSettings(s.copyWith(otUnitMin: v.round())),
                        step: 10)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _numField('平日倍数', s.weekdayRate,
                        (v) => c.updateSettings(s.copyWith(weekdayRate: v)),
                        step: 0.5)),
                const SizedBox(width: 12),
                Expanded(
                    child: _numField('周末倍数', s.weekendRate,
                        (v) => c.updateSettings(s.copyWith(weekendRate: v)),
                        step: 0.5)),
                const SizedBox(width: 12),
                Expanded(
                    child: _numField('节假日倍数', s.holidayRate,
                        (v) => c.updateSettings(s.copyWith(holidayRate: v)),
                        step: 0.5)),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '平日 18:00 起每满 30 分钟计一次有效加班，不足不计',
              style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard(AppController c) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('关于',
                style: TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            const Text(
              '工时娘 v2.0 · 夏日海边打工记账\n'
              '正常班次 8 小时按底薪算（2300 基本 + 2700 绩效），缺勤按时数扣底薪。\n'
              '加班基数按东莞最低工资 2300，工作日 18:00 起每满 30 分钟计一次 ×1.5；周末 ×2、节假日 ×3。\n'
              '本应用免费，MIT 协议开源。角色素材来自 Steam 夏促宣传片，仅作非商用个人使用。',
              style: TextStyle(fontSize: 12, color: AppColors.inkSoft, height: 1.6),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      c.clearRecords();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('记录已清空')),
                      );
                    },
                    icon: const Icon(Icons.delete_sweep_outlined,
                        color: AppColors.danger),
                    label: const Text('清空记录',
                        style: TextStyle(color: AppColors.danger)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(String label, double value, ValueChanged<double> onChanged,
      {String? hint, double step = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
        const SizedBox(height: 4),
        TextField(
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: hint,
            suffixText: '$value',
            isDense: true,
          ),
          onSubmitted: (v) {
            final n = double.tryParse(v);
            if (n != null) onChanged(n);
          },
        ),
      ],
    );
  }

  Widget _textField(
      String label, String value, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
        const SizedBox(height: 4),
        TextField(
          decoration: InputDecoration(
            suffixText: value,
            isDense: true,
          ),
          onSubmitted: onChanged,
        ),
      ],
    );
  }

  String _minToHM(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    return '${Pay.pad2(h)}:${Pay.pad2(m)}';
  }
}
