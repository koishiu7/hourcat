import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../logic/pay.dart';
import '../widgets/seaside_widgets.dart';

class SettingsPage extends StatelessWidget {
  final AppController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final s = c.settings;
    final d = s.deduction;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SeasideBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              const Text(
                '参数设置',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              _buildDongguanDeductionCard(context, c, d),
              const SizedBox(height: 12),
              _buildSalaryCard(context, c, s),
              const SizedBox(height: 12),
              _buildShiftCard(context, c, s),
              const SizedBox(height: 12),
              _buildOvertimeCard(context, c, s),
              const SizedBox(height: 12),
              _buildBackupAndAboutCard(context, c),
            ],
          ),
        ),
      ),
    );
  }

  /// 东莞五险一金与个税扣除设置卡
  Widget _buildDongguanDeductionCard(
    BuildContext context,
    AppController c,
    DeductionSettings d,
  ) {
    const hfRates = [0.05, 0.07, 0.08, 0.10, 0.12];
    const specialPresets = [
      ('租房 +1500', 1500.0),
      ('房贷 +1000', 1000.0),
      ('子女 +2000', 2000.0),
      ('赡养 +3000', 3000.0),
    ];

    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '东莞五险一金与个税扣除',
            accent: AppColors.mint,
            trailing: Switch(
              value: d.enabled,
              activeTrackColor: AppColors.mint.withValues(alpha: 0.45),
              thumbColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppColors.mint
                    : AppColors.inkSoft,
              ),
              onChanged: (v) => c.updateDeduction(d.copyWith(enabled: v)),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '内置 2026 年东莞现行基数上下限（养老 5,521 / 医保 4,775 / 失业与公积金 2,300 起）及 7 级累进个税。',
            style: TextStyle(fontSize: 11, color: AppColors.inkSoft, height: 1.4),
          ),
          if (d.enabled) ...[
            const SizedBox(height: 12),
            // 缴费基数模式
            const Text(
              '缴费基数模式',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final mode in ContributionBaseMode.values)
                  ChoiceChip(
                    label: Text(mode.label),
                    selected: d.baseMode == mode,
                    onSelected: (_) =>
                        c.updateDeduction(d.copyWith(baseMode: mode)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              d.baseMode.description,
              style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
            ),
            const Divider(height: 20, color: AppColors.line),
            // 社保开关与医保档次
            _switchRow(
              '东莞社保（养老 8% + 医疗 + 失业 0.2%）',
              d.enableSocialInsurance,
              (v) => c.updateDeduction(d.copyWith(enableSocialInsurance: v)),
            ),
            if (d.enableSocialInsurance) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Text(
                    '医保类型：',
                    style: TextStyle(fontSize: 12, color: AppColors.inkSoft),
                  ),
                  const SizedBox(width: 6),
                  for (final plan in DongguanMedicalPlan.values) ...[
                    ChoiceChip(
                      label: Text(plan.label),
                      selected: d.medicalPlan == plan,
                      onSelected: (_) =>
                          c.updateDeduction(d.copyWith(medicalPlan: plan)),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ],
            const Divider(height: 18, color: AppColors.line),
            // 住房公积金开关与比例
            _switchRow(
              '住房公积金（个人 5%–12%）',
              d.enableHousingFund,
              (v) => c.updateDeduction(d.copyWith(enableHousingFund: v)),
            ),
            if (d.enableHousingFund) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in hfRates)
                    ChoiceChip(
                      label: Text('${(r * 100).round()}%'),
                      selected: (d.housingFundRate - r).abs() < 0.001,
                      onSelected: (_) =>
                          c.updateDeduction(d.copyWith(housingFundRate: r)),
                    ),
                ],
              ),
            ],
            // 自定义基数入口
            if (d.baseMode == ContributionBaseMode.custom) ...[
              const Divider(height: 18, color: AppColors.line),
              _valueTile(
                context,
                title: '养老缴费基数',
                valueText: '¥${d.customPensionBase.round()}',
                subtitle: '东莞参考 5,521 – 27,603',
                onTap: () => _editNumberDialog(
                  context,
                  title: '养老缴费基数（元）',
                  initial: d.customPensionBase,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(customPensionBase: v)),
                ),
              ),
              _valueTile(
                context,
                title: '医疗缴费基数',
                valueText: '¥${d.customMedicalBase.round()}',
                subtitle: '东莞参考 4,775 – 27,549',
                onTap: () => _editNumberDialog(
                  context,
                  title: '医疗缴费基数（元）',
                  initial: d.customMedicalBase,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(customMedicalBase: v)),
                ),
              ),
              _valueTile(
                context,
                title: '失业缴费基数',
                valueText: '¥${d.customUnemploymentBase.round()}',
                subtitle: '东莞参考 2,300 – 27,702',
                onTap: () => _editNumberDialog(
                  context,
                  title: '失业缴费基数（元）',
                  initial: d.customUnemploymentBase,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(customUnemploymentBase: v)),
                ),
              ),
              _valueTile(
                context,
                title: '公积金缴存基数',
                valueText: '¥${d.customHousingFundBase.round()}',
                subtitle: '东莞参考 2,300 – 27,700',
                onTap: () => _editNumberDialog(
                  context,
                  title: '公积金缴存基数（元）',
                  initial: d.customHousingFundBase,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(customHousingFundBase: v)),
                ),
              ),
            ],
            const Divider(height: 18, color: AppColors.line),
            // 个人所得税与专项附加扣除
            _switchRow(
              '个人所得税（月起征点 5,000 元）',
              d.enableIncomeTax,
              (v) => c.updateDeduction(d.copyWith(enableIncomeTax: v)),
            ),
            if (d.enableIncomeTax) ...[
              _valueTile(
                context,
                title: '专项附加扣除（元/月）',
                valueText: Pay.money(d.specialAdditionalDeduction),
                subtitle: '租房 / 房贷 / 子女教育 / 赡养老人等免税额度',
                onTap: () => _editNumberDialog(
                  context,
                  title: '专项附加扣除（元/月）',
                  initial: d.specialAdditionalDeduction,
                  onSave: (v) => c.updateDeduction(
                    d.copyWith(specialAdditionalDeduction: v),
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (label, delta) in specialPresets)
                    ActionChip(
                      label: Text(label, style: const TextStyle(fontSize: 11)),
                      onPressed: () => c.updateDeduction(
                        d.copyWith(
                          specialAdditionalDeduction:
                              d.specialAdditionalDeduction + delta,
                        ),
                      ),
                    ),
                  if (d.specialAdditionalDeduction > 0)
                    ActionChip(
                      label: const Text(
                        '清零',
                        style: TextStyle(fontSize: 11, color: AppColors.danger),
                      ),
                      onPressed: () => c.updateDeduction(
                        d.copyWith(specialAdditionalDeduction: 0),
                      ),
                    ),
                ],
              ),
            ],
            const Divider(height: 18, color: AppColors.line),
            // 月度补贴与其他扣款
            _valueTile(
              context,
              title: '月度固定补贴',
              valueText: Pay.money(d.monthlyAllowance),
              subtitle: '餐补 / 房补 / 全勤奖（计入应发）',
              onTap: () => _editNumberDialog(
                context,
                title: '月度固定补贴（元）',
                initial: d.monthlyAllowance,
                onSave: (v) =>
                    c.updateDeduction(d.copyWith(monthlyAllowance: v)),
              ),
            ),
            _valueTile(
              context,
              title: '其他固定扣款',
              valueText: Pay.money(d.otherDeduction),
              subtitle: '宿舍水电 / 食堂 / 工会费等（税后扣除）',
              onTap: () => _editNumberDialog(
                context,
                title: '其他固定扣款（元）',
                initial: d.otherDeduction,
                onSave: (v) =>
                    c.updateDeduction(d.copyWith(otherDeduction: v)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSalaryCard(
    BuildContext context,
    AppController c,
    PaySettings s,
  ) {
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: '薪资参数'),
          const SizedBox(height: 6),
          _valueTile(
            context,
            title: '月度底薪',
            valueText: Pay.money(s.baseSalary),
            subtitle: '默认 2,300 基本工资 + 2,700 绩效',
            onTap: () => _editNumberDialog(
              context,
              title: '月度底薪（元/月）',
              initial: s.baseSalary,
              onSave: (v) => c.updateSettings(s.copyWith(baseSalary: v)),
            ),
          ),
          _valueTile(
            context,
            title: '加班计算基数',
            valueText: Pay.money(s.otBase),
            subtitle: '东莞 2026 最低工资标准 2,300 元/月',
            onTap: () => _editNumberDialog(
              context,
              title: '加班基数（元/月）',
              initial: s.otBase,
              onSave: (v) => c.updateSettings(s.copyWith(otBase: v)),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.paperTint,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(
              '加班时薪 ${Pay.money(Pay.hourlyRate(s))} = ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard(
    BuildContext context,
    AppController c,
    PaySettings s,
  ) {
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: '班次预设', accent: AppColors.sky),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timePill(context, '上午上班', s.shiftAMIn,
                    (v) => c.updateSettings(s.copyWith(shiftAMIn: v))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timePill(context, '上午下班', s.shiftAMOut,
                    (v) => c.updateSettings(s.copyWith(shiftAMOut: v))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _timePill(context, '下午上班', s.shiftPMIn,
                    (v) => c.updateSettings(s.copyWith(shiftPMIn: v))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timePill(context, '下午下班', s.shiftPMOut,
                    (v) => c.updateSettings(s.copyWith(shiftPMOut: v))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '班次总时长 ${Pay.durationText(Pay.shiftDuration(s))} · 午休 ${Pay.shiftBreakMinutes(s)} 分钟（到点自动上班）',
            style: const TextStyle(fontSize: 11, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }

  Widget _buildOvertimeCard(
    BuildContext context,
    AppController c,
    PaySettings s,
  ) {
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: '加班规则', accent: AppColors.coral),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _timePill(
                  context,
                  '平日加班起点',
                  _minToHM(s.otStartMin),
                  (v) {
                    final m = Pay.toMinutes(v);
                    if (m != null) {
                      c.updateSettings(s.copyWith(otStartMin: m));
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: () => _editNumberDialog(
                    context,
                    title: '最小计费单位（分钟）',
                    initial: s.otUnitMin.toDouble(),
                    onSave: (v) {
                      final u = v.round().clamp(1, 120);
                      c.updateSettings(s.copyWith(otUnitMin: u));
                    },
                  ),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.paperTint,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('最小单位',
                            style: TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
                        const SizedBox(height: 3),
                        Text(
                          '${s.otUnitMin} 分钟',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _rateChipBox(
                  context,
                  '平日倍数',
                  s.weekdayRate,
                  (v) => c.updateSettings(s.copyWith(weekdayRate: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateChipBox(
                  context,
                  '周末倍数',
                  s.weekendRate,
                  (v) => c.updateSettings(s.copyWith(weekendRate: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateChipBox(
                  context,
                  '节假日倍数',
                  s.holidayRate,
                  (v) => c.updateSettings(s.copyWith(holidayRate: v)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackupAndAboutCard(BuildContext context, AppController c) {
    return SeasideCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: '数据备份与关于', accent: AppColors.ink),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final jsonStr = c.exportBackup();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('JSON 备份已复制到剪贴板，可粘贴保存')),
                      );
                    }
                  },
                  icon: const Icon(Icons.upload_file_outlined, size: 17),
                  label: const Text('导出备份'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showImportDialog(context, c),
                  icon: const Icon(Icons.download_outlined, size: 17),
                  label: const Text('导入恢复'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _confirmClear(context, c),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger, width: 1.3),
            ),
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
            label: const Text('清空全部工时记录'),
          ),
          const SizedBox(height: 12),
          const Text(
            '工时娘 HourCat v2.1.0 · 夏日海边打工记账\n'
            '支持自动上班、加班精准折算、东莞 2026 五险一金与个税估算、互动农历月历与 5 日通勤天气。\n'
            'MIT 协议开源，数据仅保存在本机。角色素材来自 Steam 夏促官方宣传片，仅作非商用个人使用。',
            style: TextStyle(fontSize: 11.5, color: AppColors.inkSoft, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _switchRow(String title, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        Switch(
          value: value,
          activeTrackColor: AppColors.sea.withValues(alpha: 0.45),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.sea
                : AppColors.inkSoft,
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _valueTile(
    BuildContext context, {
    required String title,
    required String valueText,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft),
                    ),
                ],
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.seaDeep,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 17, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }

  Widget _timePill(
    BuildContext context,
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return InkWell(
      onTap: () async {
        final mins = Pay.toMinutes(value) ?? (8 * 60);
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: (mins ~/ 60) % 24, minute: mins % 60),
        );
        if (picked != null) {
          onChanged('${Pay.pad2(picked.hour)}:${Pay.pad2(picked.minute)}');
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.paperTint,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Icon(Icons.access_time, size: 15, color: AppColors.sea),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateChipBox(
    BuildContext context,
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return InkWell(
      onTap: () => _editNumberDialog(
        context,
        title: label,
        initial: value,
        onSave: onChanged,
      ),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.paperTint,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.inkSoft)),
            const SizedBox(height: 3),
            Text(
              '×$value',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editNumberDialog(
    BuildContext context, {
    required String title,
    required double initial,
    required ValueChanged<double> onSave,
  }) {
    final text = initial == initial.roundToDouble()
        ? '${initial.round()}'
        : '$initial';
    final ctrl = TextEditingController(text: text);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: '输入数值'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final n = double.tryParse(ctrl.text.trim());
              if (n != null && n >= 0) {
                onSave(n);
                Navigator.pop(ctx);
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context, AppController c) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
        title: const Text(
          '导入 JSON 备份',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: '粘贴导出的 JSON 备份内容'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await c.importBackup(ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? '备份已成功恢复' : 'JSON 格式无效，请检查内容')),
                );
              }
            },
            child: const Text('恢复数据'),
          ),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context, AppController c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
        title: const Text(
          '确认清空全部记录？',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.danger),
        ),
        content: const Text(
          '此操作将删除所有历史工时与休息日标记，建议先点「导出备份」。',
          style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              c.clearRecords();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('全部记录已清空')),
              );
            },
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
  }

  String _minToHM(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    return '${Pay.pad2(h)}:${Pay.pad2(m)}';
  }
}
