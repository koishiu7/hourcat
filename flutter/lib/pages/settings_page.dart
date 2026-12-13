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
    final p = GlassPalette.of(context);
    final c = controller;
    final s = c.settings;
    final d = s.deduction;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassStageBackground(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 114),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SYSTEM PREFERENCES',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: p.inkSoft,
                    ),
                  ),
                  Text(
                    '参数设置',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildAppearanceCard(p, c),
              const SizedBox(height: 12),
              _buildDongguanDeductionCard(context, p, c, d),
              const SizedBox(height: 12),
              _buildSalaryCard(context, p, c, s),
              const SizedBox(height: 12),
              _buildShiftCard(context, p, c, s),
              const SizedBox(height: 12),
              _buildOvertimeCard(context, p, c, s),
              const SizedBox(height: 12),
              _buildBackupAndAboutCard(context, p, c),
            ],
          ),
        ),
      ),
    );
  }

  /// 外观与立绘设置（浅/深双主题 + 首页立绘切换）
  Widget _buildAppearanceCard(GlassPalette p, AppController c) {
    const themeOptions = [
      (ThemeMode.system, '跟随系统'),
      (ThemeMode.light, '浅色晴空'),
      (ThemeMode.dark, '深色夜航'),
    ];
    const mascotOptions = [
      ('endfield', '终末地立绘'),
      ('minimal', '极简纯仪表'),
      ('classic', '经典海边'),
    ];

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(title: '外观与立绘', code: 'APPEARANCE', accent: p.secondary),
          const SizedBox(height: 12),
          Text(
            '主题模式',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (mode, label) in themeOptions)
                ChoiceChip(
                  label: Text(label),
                  selected: c.themeMode == mode,
                  onSelected: (_) => c.setThemeMode(mode),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '首页立绘风格',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (id, label) in mascotOptions)
                ChoiceChip(
                  label: Text(label),
                  selected: c.mascotMode == id,
                  onSelected: (_) => c.setMascotMode(id),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// 东莞五险一金与个税扣除设置卡
  Widget _buildDongguanDeductionCard(
    BuildContext context,
    GlassPalette p,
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

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(
            title: '东莞五险一金与个税',
            code: 'DG TAX',
            accent: p.mintAccent,
            trailing: Switch(
              value: d.enabled,
              activeTrackColor: p.mintAccent.withValues(alpha: 0.45),
              thumbColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? p.mintAccent
                    : p.inkSoft,
              ),
              onChanged: (v) => c.updateDeduction(d.copyWith(enabled: v)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '内置 2026 年东莞现行基数上下限（养老 5,521 / 医保 4,775 / 失业与公积金 2,300 起）及 7 级累进个税。',
            style: TextStyle(fontSize: 11, color: p.inkSoft, height: 1.45),
          ),
          if (d.enabled) ...[
            const SizedBox(height: 12),
            Text(
              '缴费基数模式',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink),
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
                    onSelected: (_) => c.updateDeduction(d.copyWith(baseMode: mode)),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              d.baseMode.description,
              style: TextStyle(fontSize: 11, color: p.inkSoft),
            ),
            Divider(height: 20, color: p.divider),
            _switchRow(
              p,
              '东莞社保（养老 8% + 医疗 + 失业 0.2%）',
              d.enableSocialInsurance,
              (v) => c.updateDeduction(d.copyWith(enableSocialInsurance: v)),
            ),
            if (d.enableSocialInsurance) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('医保类型：', style: TextStyle(fontSize: 12, color: p.inkSoft)),
                  for (final plan in DongguanMedicalPlan.values)
                    ChoiceChip(
                      label: Text(plan.label),
                      selected: d.medicalPlan == plan,
                      onSelected: (_) => c.updateDeduction(d.copyWith(medicalPlan: plan)),
                    ),
                ],
              ),
            ],
            Divider(height: 18, color: p.divider),
            _switchRow(
              p,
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
                      onSelected: (_) => c.updateDeduction(d.copyWith(housingFundRate: r)),
                    ),
                ],
              ),
            ],
            if (d.baseMode == ContributionBaseMode.custom) ...[
              Divider(height: 18, color: p.divider),
              _valueTile(
                p,
                title: '养老缴费基数',
                valueText: '¥${d.customPensionBase.round()}',
                subtitle: '东莞参考 5,521 – 27,603',
                onTap: () => _editNumberDialog(
                  context,
                  p,
                  title: '养老缴费基数（元）',
                  initial: d.customPensionBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customPensionBase: v)),
                ),
              ),
              _valueTile(
                p,
                title: '医疗缴费基数',
                valueText: '¥${d.customMedicalBase.round()}',
                subtitle: '东莞参考 4,775 – 27,549',
                onTap: () => _editNumberDialog(
                  context,
                  p,
                  title: '医疗缴费基数（元）',
                  initial: d.customMedicalBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customMedicalBase: v)),
                ),
              ),
              _valueTile(
                p,
                title: '失业缴费基数',
                valueText: '¥${d.customUnemploymentBase.round()}',
                subtitle: '东莞参考 2,300 – 27,702',
                onTap: () => _editNumberDialog(
                  context,
                  p,
                  title: '失业缴费基数（元）',
                  initial: d.customUnemploymentBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customUnemploymentBase: v)),
                ),
              ),
              _valueTile(
                p,
                title: '公积金缴存基数',
                valueText: '¥${d.customHousingFundBase.round()}',
                subtitle: '东莞参考 2,300 – 27,700',
                onTap: () => _editNumberDialog(
                  context,
                  p,
                  title: '公积金缴存基数（元）',
                  initial: d.customHousingFundBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customHousingFundBase: v)),
                ),
              ),
            ],
            Divider(height: 18, color: p.divider),
            _switchRow(
              p,
              '个人所得税（月起征点 5,000 元）',
              d.enableIncomeTax,
              (v) => c.updateDeduction(d.copyWith(enableIncomeTax: v)),
            ),
            if (d.enableIncomeTax) ...[
              _valueTile(
                p,
                title: '专项附加扣除（元/月）',
                valueText: Pay.money(d.specialAdditionalDeduction),
                subtitle: '租房 / 房贷 / 子女教育 / 赡养老人等免税额度',
                onTap: () => _editNumberDialog(
                  context,
                  p,
                  title: '专项附加扣除（元/月）',
                  initial: d.specialAdditionalDeduction,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(specialAdditionalDeduction: v)),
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
                      label: Text(
                        '清零',
                        style: TextStyle(fontSize: 11, color: p.dangerAccent),
                      ),
                      onPressed: () => c.updateDeduction(
                        d.copyWith(specialAdditionalDeduction: 0),
                      ),
                    ),
                ],
              ),
            ],
            Divider(height: 18, color: p.divider),
            _valueTile(
              p,
              title: '月度固定补贴',
              valueText: Pay.money(d.monthlyAllowance),
              subtitle: '餐补 / 房补 / 全勤奖（计入应发）',
              onTap: () => _editNumberDialog(
                context,
                p,
                title: '月度固定补贴（元）',
                initial: d.monthlyAllowance,
                onSave: (v) => c.updateDeduction(d.copyWith(monthlyAllowance: v)),
              ),
            ),
            _valueTile(
              p,
              title: '其他固定扣款',
              valueText: Pay.money(d.otherDeduction),
              subtitle: '宿舍水电 / 食堂 / 工会费等（税后扣除）',
              onTap: () => _editNumberDialog(
                context,
                p,
                title: '其他固定扣款（元）',
                initial: d.otherDeduction,
                onSave: (v) => c.updateDeduction(d.copyWith(otherDeduction: v)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSalaryCard(
    BuildContext context,
    GlassPalette p,
    AppController c,
    PaySettings s,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const HudSectionHeader(title: '薪资参数', code: 'SALARY'),
          const SizedBox(height: 6),
          _valueTile(
            p,
            title: '月度底薪',
            valueText: Pay.money(s.baseSalary),
            subtitle: '默认 2,300 基本工资 + 2,700 绩效',
            onTap: () => _editNumberDialog(
              context,
              p,
              title: '月度底薪（元/月）',
              initial: s.baseSalary,
              onSave: (v) => c.updateSettings(s.copyWith(baseSalary: v)),
            ),
          ),
          _valueTile(
            p,
            title: '加班计算基数',
            valueText: Pay.money(s.otBase),
            subtitle: '东莞 2026 最低工资标准 2,300 元/月',
            onTap: () => _editNumberDialog(
              context,
              p,
              title: '加班基数（元/月）',
              initial: s.otBase,
              onSave: (v) => c.updateSettings(s.copyWith(otBase: v)),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: p.glassSubFill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.glassBorder),
            ),
            child: Text(
              '加班时薪 ${Pay.money(Pay.hourlyRate(s))} = ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: p.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard(
    BuildContext context,
    GlassPalette p,
    AppController c,
    PaySettings s,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(title: '班次预设（24H）', code: 'SHIFT', accent: p.primary),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timePill(context, p, '早段开始', s.shiftAMIn,
                    (v) => c.updateSettings(s.copyWith(shiftAMIn: v))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timePill(context, p, '早段结束', s.shiftAMOut,
                    (v) => c.updateSettings(s.copyWith(shiftAMOut: v))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _timePill(context, p, '午后开始', s.shiftPMIn,
                    (v) => c.updateSettings(s.copyWith(shiftPMIn: v))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timePill(context, p, '午后结束', s.shiftPMOut,
                    (v) => c.updateSettings(s.copyWith(shiftPMOut: v))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '班次总时长 ${Pay.durationText(Pay.shiftDuration(s))} · 午休 ${Pay.shiftBreakMinutes(s)} 分钟（全部使用 24 小时制）',
            style: TextStyle(fontSize: 11, color: p.inkSoft),
          ),
        ],
      ),
    );
  }

  Widget _buildOvertimeCard(
    BuildContext context,
    GlassPalette p,
    AppController c,
    PaySettings s,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(title: '加班规则（24H）', code: 'OVERTIME', accent: p.otAccent),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _timePill(
                  context,
                  p,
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
                    p,
                    title: '最小计费单位（分钟）',
                    initial: s.otUnitMin.toDouble(),
                    onSave: (v) {
                      final u = v.round().clamp(1, 120);
                      c.updateSettings(s.copyWith(otUnitMin: u));
                    },
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.glassSubFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('最小单位', style: TextStyle(fontSize: 10.5, color: p.inkSoft)),
                        const SizedBox(height: 3),
                        Text(
                          '${s.otUnitMin} 分钟',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: p.ink,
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
                  p,
                  '平日倍数',
                  s.weekdayRate,
                  (v) => c.updateSettings(s.copyWith(weekdayRate: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateChipBox(
                  context,
                  p,
                  '周末倍数',
                  s.weekendRate,
                  (v) => c.updateSettings(s.copyWith(weekendRate: v)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _rateChipBox(
                  context,
                  p,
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

  Widget _buildBackupAndAboutCard(
    BuildContext context,
    GlassPalette p,
    AppController c,
  ) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudSectionHeader(title: '数据备份与关于', code: 'ABOUT', accent: p.inkSoft),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GlassSubButton(
                  label: '导出备份',
                  icon: Icons.upload_file_outlined,
                  height: 44,
                  onTap: () async {
                    final jsonStr = c.exportBackup();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('JSON 备份已复制到剪贴板，可粘贴保存')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassSubButton(
                  label: '导入恢复',
                  icon: Icons.download_outlined,
                  height: 44,
                  onTap: () => _showImportDialog(context, p, c),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassSubButton(
            label: '清空全部工时记录',
            icon: Icons.delete_sweep_outlined,
            textColor: p.dangerAccent,
            height: 44,
            onTap: () => _confirmClear(context, p, c),
          ),
          const SizedBox(height: 14),
          Text(
            '工时娘 HourCat v3.0.0 · 终末地工业秩序感 × 清透玻璃\n'
            '支持浅/深双主题跟随系统、全局 24 小时制、东莞 2026 五险一金与个税估算、互动农历月历与 5 日通勤天气。\n'
            'MIT 协议开源，数据仅保存在本机。可选角色素材仅作个人非商用展示。',
            style: TextStyle(fontSize: 11.5, color: p.inkSoft, height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _switchRow(
    GlassPalette p,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ink),
          ),
        ),
        Switch(
          value: value,
          activeTrackColor: p.primary.withValues(alpha: 0.45),
          thumbColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? p.primary : p.inkSoft,
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _valueTile(
    GlassPalette p, {
    required String title,
    required String valueText,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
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
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 10.5, color: p.inkSoft),
                    ),
                ],
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: p.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 17, color: p.inkSoft),
          ],
        ),
      ),
    );
  }

  Widget _timePill(
    BuildContext context,
    GlassPalette p,
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return InkWell(
      onTap: () async {
        final mins = Pay.toMinutes(value) ?? (8 * 60);
        final picked = await show24HourTimePicker(
          context,
          initialTime: TimeOfDay(hour: (mins ~/ 60) % 24, minute: mins % 60),
        );
        if (picked != null) {
          onChanged('${Pay.pad2(picked.hour)}:${Pay.pad2(picked.minute)}');
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.glassSubFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10.5, color: p.inkSoft)),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Icon(Icons.access_time_rounded, size: 15, color: p.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateChipBox(
    BuildContext context,
    GlassPalette p,
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return InkWell(
      onTap: () => _editNumberDialog(
        context,
        p,
        title: label,
        initial: value,
        onSave: onChanged,
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: p.glassSubFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: p.inkSoft)),
            const SizedBox(height: 3),
            Text(
              '×$value',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editNumberDialog(
    BuildContext context,
    GlassPalette p, {
    required String title,
    required double initial,
    required ValueChanged<double> onSave,
  }) {
    final text = initial == initial.roundToDouble() ? '${initial.round()}' : '$initial';
    final ctrl = TextEditingController(text: text);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          title,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: p.ink),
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

  void _showImportDialog(
    BuildContext context,
    GlassPalette p,
    AppController c,
  ) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '导入 JSON 备份',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          style: TextStyle(color: p.ink, fontSize: 12.5),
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

  void _confirmClear(BuildContext context, GlassPalette p, AppController c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '确认清空全部记录？',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.dangerAccent),
        ),
        content: Text(
          '此操作将删除所有历史工时与休息日标记，建议先点「导出备份」。',
          style: TextStyle(fontSize: 13, color: p.inkSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: p.dangerAccent),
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
