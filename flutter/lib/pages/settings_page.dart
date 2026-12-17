import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../app_controller.dart';
import '../ef/marks.dart';
import '../ef/niri_motion.dart';
import '../ef/widgets.dart';
import '../logic/pay.dart';
import '../logic/i18n.dart';
import '../logic/task.dart';
import '../widgets/endfield_widgets.dart';

class SettingsPage extends StatefulWidget {
  final AppController controller;
  const SettingsPage({super.key, required this.controller});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _deductionExpanded = false;
  bool _shiftOtExpanded = false;
  bool _webDavExpanded = false;

  late final TextEditingController _davUrlCtrl;
  late final TextEditingController _davUserCtrl;
  late final TextEditingController _davPassCtrl;
  late final TextEditingController _davPathCtrl;

  @override
  void initState() {
    super.initState();
    final cfg = widget.controller.webDavConfig;
    _davUrlCtrl = TextEditingController(text: cfg.serverUrl);
    _davUserCtrl = TextEditingController(text: cfg.username);
    _davPassCtrl = TextEditingController(text: cfg.password);
    _davPathCtrl = TextEditingController(text: cfg.remotePath);
  }

  @override
  void dispose() {
    _davUrlCtrl.dispose();
    _davUserCtrl.dispose();
    _davPassCtrl.dispose();
    _davPathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = EndShiftColors.of(context);
    final tr = S.of(context);
    final c = widget.controller;
    final s = c.settings;
    final d = s.deduction;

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
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  children: [
                    EfSectionHeader(title: tr.settingsTitle),
                    const SizedBox(height: 12),
                    _buildAppearanceCard(pal, tr, c),
                    const SizedBox(height: 12),
                    _buildDeductionCard(context, pal, tr, c, d),
                    const SizedBox(height: 12),
                    _buildSalaryCard(context, pal, tr, c, s),
                    const SizedBox(height: 12),
                    _buildShiftAndOtCard(context, pal, tr, c, s),
                    const SizedBox(height: 12),
                    _buildWebDavCard(context, pal, tr, c),
                    const SizedBox(height: 12),
                    _buildBackupAndAboutCard(context, pal, tr, c),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppearanceCard(EndShiftColors pal, S tr, AppController c) {
    const langOptions = [
      ('en', 'English'),
      ('zh', '简体中文'),
      ('zh_TW', '繁體中文'),
    ];
    final themeOptions = [
      ('standard', tr.themeStandard),
      ('nightshift', tr.themeNightshift),
      ('redline', tr.themeRedline),
    ];

    return EfBox(
      showTopAccent: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(title: tr.appearanceTitle),
          const SizedBox(height: 12),
          _fieldLabel(pal, tr.languageLabel),
          const SizedBox(height: 6),
          EfOptionGrid<String>(
            columns: 3,
            selected: c.langMode,
            options: langOptions,
            onSelected: c.setLangMode,
          ),
          const SizedBox(height: 12),
          _fieldLabel(pal, tr.themeLabel),
          const SizedBox(height: 6),
          EfOptionGrid<String>(
            columns: 3,
            selected: c.themeVariant,
            options: themeOptions,
            onSelected: c.setThemeVariant,
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: pal.rule),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.mascotLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pal.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr.mascotSub,
                      style: TextStyle(fontSize: 10.5, color: pal.ink2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EfSwitch(
                value: c.showHeroArt,
                onChanged: c.setShowHeroArt,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeductionCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    DeductionSettings d,
  ) {
    const hfRates = [0.05, 0.07, 0.08, 0.10, 0.12];
    final reg = c.activeRegion;
    final regName = tr.t(reg.nameEn, reg.nameZh, reg.nameTw);
    final modeOptions = [
      (ContributionBaseMode.dongguanMin, tr.t('$regName Floor', '$regName下限', '$regName下限')),
      (ContributionBaseMode.actualSalary, tr.t('Actual Pay', '按应发裁剪', '按應發裁剪')),
      (ContributionBaseMode.custom, tr.t('Custom', '自定义基数', '自訂基數')),
    ];
    final specialPresets = [
      (1500.0, tr.t('Rent +1500', '租房 +1500', '租房 +1500')),
      (1000.0, tr.t('Mortgage +1000', '房贷 +1000', '房貸 +1000')),
      (2000.0, tr.t('Child +2000', '子女 +2000', '子女 +2000')),
      (3000.0, tr.t('Elder +3000', '赡养 +3000', '贍養 +3000')),
    ];

    final hfShort = tr.t('Fund', '公积金', '公積金');
    final taxState = d.enableIncomeTax
        ? tr.t('Tax On', '个税开', '個稅開')
        : tr.t('Tax Off', '个税关', '個稅關');
    final summaryLine = d.enabled
        ? '${reg.code} $regName · $hfShort ${(d.housingFundRate * 100).round()}% · $taxState'
        : tr.t('Disabled (Gross pay only)', '已关闭（仅计算税前应发）', '已關閉（僅計算稅前應發）');

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _deductionExpanded = !_deductionExpanded),
            child: Row(
              children: [
                Expanded(
                  child: EfSectionHeader(title: tr.t('$regName Social & Tax', '$regName五险一金与个税', '$regName五險一金與個稅')),
                ),
                EfSwitch(
                  value: d.enabled,
                  onChanged: (v) {
                    c.updateDeduction(d.copyWith(enabled: v));
                    if (v) setState(() => _deductionExpanded = true);
                  },
                ),
                const SizedBox(width: 6),
                Icon(
                  _deductionExpanded
                      ? Icons.keyboard_arrow_up_sharp
                      : Icons.keyboard_arrow_down_sharp,
                  color: pal.ink2,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            summaryLine,
            style: EfMono.tag(10, color: pal.ink2, letterSpacing: 0.3),
          ),
          if (_deductionExpanded && d.enabled) ...[
            const SizedBox(height: 12),
            _fieldLabel(
              pal,
              tr.t(
                'City / Region Standard (syncs weather & coordinates)',
                '城市 / 地区标准（同步更新经纬度与天气）',
                '城市 / 地區標準（同步更新經緯度與天氣）',
              ),
            ),
            const SizedBox(height: 6),
            _buildRegionSelector(pal, tr, c),
            const SizedBox(height: 10),
            _fieldLabel(pal, tr.t('Contribution Base Mode', '社保/公积金基数模式', '社保/公積金基數模式')),
            const SizedBox(height: 6),
            EfOptionGrid<ContributionBaseMode>(
              columns: 3,
              selected: d.baseMode,
              options: modeOptions,
              onSelected: (m) => c.updateDeduction(d.copyWith(baseMode: m)),
            ),
            const SizedBox(height: 6),
            Text(
              tr.t(
                '${reg.nameEn}: Min Wage ¥${reg.minWage.round()} · Pension ¥${reg.pensionMinBase.round()}–${reg.pensionMaxBase.round()} · Med ¥${reg.medicalMinBase.round()}',
                '${reg.nameZh}标准：最低工资 ¥${reg.minWage.round()} · 养老 ¥${reg.pensionMinBase.round()}–${reg.pensionMaxBase.round()} · 医保下限 ¥${reg.medicalMinBase.round()}',
                '${reg.nameTw}標準：最低工資 ¥${reg.minWage.round()} · 養老 ¥${reg.pensionMinBase.round()}–${reg.pensionMaxBase.round()} · 醫保下限 ¥${reg.medicalMinBase.round()}',
              ),
              style: TextStyle(fontSize: 11, color: pal.ink2),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: pal.rule),
            const SizedBox(height: 10),
            _switchRow(
              pal,
              tr.t(
                'Social Insurance (Pension 8% + Med + Unemp 0.2%)',
                '社保缴纳（养老 8% + 医疗 + 失业 0.2%）',
                '社保繳納（養老 8% + 醫療 + 失業 0.2%）',
              ),
              d.enableSocialInsurance,
              (v) => c.updateDeduction(d.copyWith(enableSocialInsurance: v)),
            ),
            if (d.enableSocialInsurance) ...[
              const SizedBox(height: 8),
              _fieldLabel(pal, tr.t('Medical Plan', '医保类型', '醫保類型')),
              const SizedBox(height: 6),
              EfOptionGrid<DongguanMedicalPlan>(
                columns: 2,
                selected: d.medicalPlan,
                options: [
                  for (final plan in DongguanMedicalPlan.values)
                    (plan, tr.medicalPlanLabel(plan)),
                ],
                onSelected: (plan) =>
                    c.updateDeduction(d.copyWith(medicalPlan: plan)),
              ),
            ],
            const SizedBox(height: 12),
            Divider(height: 1, color: pal.rule),
            const SizedBox(height: 10),
            _switchRow(
              pal,
              tr.t('Housing Fund (5%–12%)', '住房公积金（个人 5%–12%）', '住房公積金（個人 5%–12%）'),
              d.enableHousingFund,
              (v) => c.updateDeduction(d.copyWith(enableHousingFund: v)),
            ),
            if (d.enableHousingFund) ...[
              const SizedBox(height: 8),
              EfOptionGrid<double>(
                columns: 5,
                itemHeight: 36,
                selected: hfRates.firstWhere(
                  (r) => (d.housingFundRate - r).abs() < 0.001,
                  orElse: () => 0.05,
                ),
                options: [
                  for (final r in hfRates) (r, '${(r * 100).round()}%'),
                ],
                onSelected: (r) =>
                    c.updateDeduction(d.copyWith(housingFundRate: r)),
              ),
            ],
            if (d.baseMode == ContributionBaseMode.custom) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: pal.rule),
              const SizedBox(height: 6),
              _valueTile(
                pal,
                index: 1,
                title: tr.t('Pension Base', '养老缴费基数', '養老繳費基數'),
                valueText: '¥${d.customPensionBase.round()}',
                subtitle: tr.t('Ref ${reg.pensionMinBase.round()} – ${reg.pensionMaxBase.round()}', '参考范围 ${reg.pensionMinBase.round()} – ${reg.pensionMaxBase.round()}', '參考範圍 ${reg.pensionMinBase.round()} – ${reg.pensionMaxBase.round()}'),
                onTap: () => _editNumberDialog(
                  context,
                  pal,
                  tr,
                  title: tr.t('Pension Base (CNY)', '养老缴费基数（元）', '養老繳費基數（元）'),
                  initial: d.customPensionBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customPensionBase: v)),
                ),
              ),
              _valueTile(
                pal,
                index: 2,
                title: tr.t('Medical Base', '医疗缴费基数', '醫療繳費基數'),
                valueText: '¥${d.customMedicalBase.round()}',
                subtitle: tr.t('Ref ${reg.medicalMinBase.round()} – ${reg.medicalMaxBase.round()}', '参考范围 ${reg.medicalMinBase.round()} – ${reg.medicalMaxBase.round()}', '參考範圍 ${reg.medicalMinBase.round()} – ${reg.medicalMaxBase.round()}'),
                onTap: () => _editNumberDialog(
                  context,
                  pal,
                  tr,
                  title: tr.t('Medical Base (CNY)', '医疗缴费基数（元）', '醫療繳費基數（元）'),
                  initial: d.customMedicalBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customMedicalBase: v)),
                ),
              ),
              _valueTile(
                pal,
                index: 3,
                title: tr.t('Unemployment Base', '失业缴费基数', '失業繳費基數'),
                valueText: '¥${d.customUnemploymentBase.round()}',
                subtitle: tr.t('Ref ${reg.unemploymentMinBase.round()} – ${reg.unemploymentMaxBase.round()}', '参考范围 ${reg.unemploymentMinBase.round()} – ${reg.unemploymentMaxBase.round()}', '參考範圍 ${reg.unemploymentMinBase.round()} – ${reg.unemploymentMaxBase.round()}'),
                onTap: () => _editNumberDialog(
                  context,
                  pal,
                  tr,
                  title: tr.t('Unemployment Base (CNY)', '失业缴费基数（元）', '失業繳費基數（元）'),
                  initial: d.customUnemploymentBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customUnemploymentBase: v)),
                ),
              ),
              _valueTile(
                pal,
                index: 4,
                title: tr.t('Housing Fund Base', '公积金缴存基数', '公積金繳存基數'),
                valueText: '¥${d.customHousingFundBase.round()}',
                subtitle: tr.t('Ref ${reg.housingFundMinBase.round()} – ${reg.housingFundMaxBase.round()}', '参考范围 ${reg.housingFundMinBase.round()} – ${reg.housingFundMaxBase.round()}', '參考範圍 ${reg.housingFundMinBase.round()} – ${reg.housingFundMaxBase.round()}'),
                onTap: () => _editNumberDialog(
                  context,
                  pal,
                  tr,
                  title: tr.t('Housing Fund Base (CNY)', '公积金缴存基数（元）', '公積金繳存基數（元）'),
                  initial: d.customHousingFundBase,
                  onSave: (v) => c.updateDeduction(d.copyWith(customHousingFundBase: v)),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(height: 1, color: pal.rule),
            const SizedBox(height: 10),
            _switchRow(
              pal,
              tr.t('Income Tax (5,000 CNY threshold)', '个人所得税（月起征点 5,000 元）', '個人所得稅（月起徵點 5,000 元）'),
              d.enableIncomeTax,
              (v) => c.updateDeduction(d.copyWith(enableIncomeTax: v)),
            ),
            if (d.enableIncomeTax) ...[
              const SizedBox(height: 4),
              _valueTile(
                pal,
                index: 1,
                title: tr.t('Special Additional Deduction', '专项附加扣除（元/月）', '專項附加扣除（元/月）'),
                valueText: Pay.money(d.specialAdditionalDeduction),
                subtitle: tr.t(
                  'Rent / mortgage / child / elderly care',
                  '租房 / 房贷 / 子女教育 / 赡养老人等免税额度',
                  '租房 / 房貸 / 子女教育 / 贍養老人等免稅額度',
                ),
                onTap: () => _editNumberDialog(
                  context,
                  pal,
                  tr,
                  title: tr.t('Special Deduction (CNY/mo)', '专项附加扣除（元/月）', '專項附加扣除（元/月）'),
                  initial: d.specialAdditionalDeduction,
                  onSave: (v) =>
                      c.updateDeduction(d.copyWith(specialAdditionalDeduction: v)),
                ),
              ),
              const SizedBox(height: 6),
              EfOptionGrid<double>(
                columns: 2,
                itemHeight: 36,
                selected: null,
                options: specialPresets,
                onSelected: (delta) => c.updateDeduction(
                  d.copyWith(
                    specialAdditionalDeduction:
                        d.specialAdditionalDeduction + delta,
                  ),
                ),
              ),
              if (d.specialAdditionalDeduction > 0) ...[
                const SizedBox(height: 6),
                EfChamferButton(
                  label: tr.t('Reset Special Deduction', '清零专项附加扣除', '清零專項附加扣除'),
                  style: EfActionStyle.danger,
                  height: 36,
                  onTap: () => c.updateDeduction(
                    d.copyWith(specialAdditionalDeduction: 0),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 10),
            Divider(height: 1, color: pal.rule),
            const SizedBox(height: 4),
            _valueTile(
              pal,
              index: 1,
              title: tr.allowanceRow,
              valueText: Pay.money(d.monthlyAllowance),
              subtitle: tr.t(
                'Meal / housing / attendance bonus (taxable)',
                '餐补 / 房补 / 全勤奖（计入应发）',
                '餐補 / 房補 / 全勤獎（計入應發）',
              ),
              onTap: () => _editNumberDialog(
                context,
                pal,
                tr,
                title: tr.t('Monthly Allowance (CNY)', '月度固定补贴（元）', '月度固定補貼（元）'),
                initial: d.monthlyAllowance,
                onSave: (v) => c.updateDeduction(d.copyWith(monthlyAllowance: v)),
              ),
            ),
            _valueTile(
              pal,
              index: 2,
              title: tr.otherDeductLabel,
              valueText: Pay.money(d.otherDeduction),
              subtitle: tr.t(
                'Dorm utilities / canteen (post-tax)',
                '宿舍水电 / 食堂 / 工会费等（税后扣除）',
                '宿舍水電 / 食堂 / 工會費等（稅後扣除）',
              ),
              onTap: () => _editNumberDialog(
                context,
                pal,
                tr,
                title: tr.t('Other Deduction (CNY)', '其他固定扣款（元）', '其他固定扣款（元）'),
                initial: d.otherDeduction,
                onSave: (v) => c.updateDeduction(d.copyWith(otherDeduction: v)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRegionSelector(EndShiftColors pal, S tr, AppController c) {
    final groups = <String, List<RegionProfile>>{};
    for (final p in regionProfiles) {
      final g = tr.en ? p.groupEn : p.groupZh;
      groups.putIfAbsent(g, () => []).add(p);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Text(
              entry.key,
              style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.4),
            ),
          ),
          EfOptionGrid<String>(
            columns: 3,
            itemHeight: 34,
            selected: c.activeRegion.id,
            options: [
              for (final p in entry.value)
                (p.id, tr.t(p.nameEn, p.nameZh, p.nameTw)),
            ],
            onSelected: (id) => c.setRegionPreset(id),
          ),
          const SizedBox(height: 4),
        ],
      ],
    );
  }

  Widget _buildSalaryCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    PaySettings s,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(title: tr.salaryCardTitle),
          const SizedBox(height: 8),
          _valueTile(
            pal,
            index: 1,
            title: tr.t('Base Monthly Salary', '月度底薪', '月度底薪'),
            valueText: Pay.money(s.baseSalary),
            subtitle: tr.t(
              'Default 2,300 base + 2,700 performance',
              '默认 2,300 基本工资 + 2,700 绩效',
              '預設 2,300 基本工資 + 2,700 績效',
            ),
            onTap: () => _editNumberDialog(
              context,
              pal,
              tr,
              title: tr.t('Base Salary (CNY/mo)', '月度底薪（元/月）', '月度底薪（元/月）'),
              initial: s.baseSalary,
              onSave: (v) => c.updateSettings(s.copyWith(baseSalary: v)),
            ),
          ),
          _valueTile(
            pal,
            index: 2,
            title: tr.t('OT Calculation Base', '加班计算基数', '加班計算基數'),
            valueText: Pay.money(s.otBase),
            subtitle: tr.t(
              '${c.activeRegion.nameEn} minimum wage ¥${c.activeRegion.minWage.round()}/mo',
              '${c.activeRegion.nameZh}最低工资标准 ¥${c.activeRegion.minWage.round()}/月',
              '${c.activeRegion.nameTw}最低工資標準 ¥${c.activeRegion.minWage.round()}/月',
            ),
            onTap: () => _editNumberDialog(
              context,
              pal,
              tr,
              title: tr.t('OT Base (CNY/mo)', '加班基数（元/月）', '加班基數（元/月）'),
              initial: s.otBase,
              onSave: (v) => c.updateSettings(s.copyWith(otBase: v)),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: pal.subPanel,
              border: Border.all(color: pal.rule),
            ),
            child: Text(
              '${tr.otHourlyRate} ${Pay.money(Pay.hourlyRate(s))} = ${s.otBase.round()} ÷ ${s.monthDays} ÷ ${s.stdHours.round()}',
              style: EfMono.tag(10.5, color: pal.ink2, letterSpacing: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftAndOtCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
    PaySettings s,
  ) {
    final brkLbl = tr.t('Break', '午休', '午休');
    final otLbl = tr.t('OT', '加班', '加班');
    final minUnit = tr.t('m', '分', '分');
    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _shiftOtExpanded = !_shiftOtExpanded),
            child: Row(
              children: [
                Expanded(
                  child: EfSectionHeader(
                    title: '${tr.shiftCardTitle} · ${tr.otCardTitle}',
                  ),
                ),
                Icon(
                  _shiftOtExpanded
                      ? Icons.keyboard_arrow_up_sharp
                      : Icons.keyboard_arrow_down_sharp,
                  color: pal.ink2,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${s.shiftAMIn}–${s.shiftPMOut} · $brkLbl ${Pay.shiftBreakMinutes(s)}$minUnit · $otLbl ${_minToHM(s.otStartMin)}+ (×${s.weekdayRate}/×${s.weekendRate}/×${s.holidayRate})',
            style: EfMono.tag(10, color: pal.ink2, letterSpacing: 0.2),
          ),
          if (_shiftOtExpanded) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _timeBox(
                    context,
                    pal,
                    tr.t('Block 1 Start', '早段开始', '早段開始'),
                    s.shiftAMIn,
                    (v) => c.updateSettings(s.copyWith(shiftAMIn: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _timeBox(
                    context,
                    pal,
                    tr.t('Block 1 End', '早段结束', '早段結束'),
                    s.shiftAMOut,
                    (v) => c.updateSettings(s.copyWith(shiftAMOut: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _timeBox(
                    context,
                    pal,
                    tr.t('Block 2 Start', '午后开始', '午後開始'),
                    s.shiftPMIn,
                    (v) => c.updateSettings(s.copyWith(shiftPMIn: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _timeBox(
                    context,
                    pal,
                    tr.t('Block 2 End', '午后结束', '午後結束'),
                    s.shiftPMOut,
                    (v) => c.updateSettings(s.copyWith(shiftPMOut: v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _timeBox(
                    context,
                    pal,
                    tr.t('Weekday OT Start', '平日加班起点', '平日加班起點'),
                    _minToHM(s.otStartMin),
                    (v) {
                      final m = Pay.toMinutes(v);
                      if (m != null) c.updateSettings(s.copyWith(otStartMin: m));
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _editNumberDialog(
                      context,
                      pal,
                      tr,
                      title: tr.t('OT Billing Unit (min)', '最小计费单位（分钟）', '最小計費單位（分鐘）'),
                      initial: s.otUnitMin.toDouble(),
                      onSave: (v) => c.updateSettings(
                        s.copyWith(otUnitMin: v.round().clamp(1, 120)),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      decoration: BoxDecoration(
                        color: pal.subPanel,
                        border: Border.all(color: pal.rule),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr.t('Min Unit', '最小单位', '最小單位'),
                            style: TextStyle(fontSize: 10, color: pal.ink2),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${s.otUnitMin} ${tr.t('min', '分钟', '分鐘')}',
                            style: EfMono.num(14.5, weight: FontWeight.w800, color: pal.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _rateBox(
                    context,
                    pal,
                    tr,
                    tr.t('Weekday', '平日倍数', '平日倍數'),
                    s.weekdayRate,
                    (v) => c.updateSettings(s.copyWith(weekdayRate: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _rateBox(
                    context,
                    pal,
                    tr,
                    tr.t('Weekend', '周末倍数', '週末倍數'),
                    s.weekendRate,
                    (v) => c.updateSettings(s.copyWith(weekendRate: v)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _rateBox(
                    context,
                    pal,
                    tr,
                    tr.t('Holiday', '节假日倍数', '節假日倍數'),
                    s.holidayRate,
                    (v) => c.updateSettings(s.copyWith(holidayRate: v)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWebDavCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final cfg = c.webDavConfig;
    Future<void> saveFields() async {
      await c.updateWebDavConfig(cfg.copyWith(
        serverUrl: _davUrlCtrl.text.trim(),
        username: _davUserCtrl.text.trim(),
        password: _davPassCtrl.text,
        remotePath: _davPathCtrl.text.trim(),
      ));
    }

    final lastLabel = tr.t('Last sync', '上次同步', '上次同步');

    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _webDavExpanded = !_webDavExpanded),
            child: Row(
              children: [
                Expanded(
                  child: EfSectionHeader(title: tr.webDavTitle),
                ),
                EfSwitch(
                  value: cfg.enabled,
                  onChanged: (v) async {
                    await c.updateWebDavConfig(cfg.copyWith(enabled: v));
                    if (v) setState(() => _webDavExpanded = true);
                  },
                ),
                const SizedBox(width: 6),
                Icon(
                  _webDavExpanded
                      ? Icons.keyboard_arrow_up_sharp
                      : Icons.keyboard_arrow_down_sharp,
                  color: pal.ink2,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            cfg.lastSyncAt.isNotEmpty
                ? '${tr.webDavSub} · $lastLabel ${cfg.lastSyncAt.substring(0, 16).replaceFirst('T', ' ')}'
                : tr.webDavSub,
            style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
          ),
          if (_webDavExpanded) ...[
            const SizedBox(height: 12),
            _switchRow(
              pal,
              tr.t('Silent Auto-Sync on Punch & Save', '打卡与修改后后台静默同步', '打卡與修改後背景靜默同步'),
              cfg.autoSync,
              (v) => c.updateWebDavConfig(cfg.copyWith(autoSync: v)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _davUrlCtrl,
              style: EfMono.num(12, weight: FontWeight.w500, color: pal.ink),
              decoration: InputDecoration(
                labelText: tr.t('WebDAV Server URL', 'WebDAV 服务器地址', 'WebDAV 伺服器位址'),
                hintText: 'https://dav.jianguoyun.com/dav/',
              ),
              onChanged: (_) => saveFields(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _davUserCtrl,
                    style: TextStyle(fontSize: 12.5, color: pal.ink),
                    decoration: InputDecoration(
                      labelText: tr.t('Account / Email', '账号 / 邮箱', '帳號 / 信箱'),
                    ),
                    onChanged: (_) => saveFields(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _davPassCtrl,
                    obscureText: true,
                    style: TextStyle(fontSize: 12.5, color: pal.ink),
                    decoration: InputDecoration(
                      labelText: tr.t('App Password', '应用专用密码', '應用專用密碼'),
                    ),
                    onChanged: (_) => saveFields(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _davPathCtrl,
              style: EfMono.num(12, weight: FontWeight.w500, color: pal.ink),
              decoration: InputDecoration(
                labelText: tr.t('Remote Backup Path', '远程备份路径', '遠端備份路徑'),
              ),
              onChanged: (_) => saveFields(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: EfChamferButton(
                    label: tr.t('Test', '测试连接', '測試連線'),
                    style: EfActionStyle.secondary,
                    height: 38,
                    onTap: c.webDavSyncing
                        ? null
                        : () async {
                            await saveFields();
                            final res = await c.testWebDavConnection();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('WebDAV: ${res.message}')),
                              );
                            }
                          },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: EfChamferButton(
                    label: tr.t('Push', '立即上传', '立即上傳'),
                    style: EfActionStyle.primary,
                    height: 38,
                    onTap: c.webDavSyncing
                        ? null
                        : () async {
                            await saveFields();
                            final res = await c.syncWebDavPush();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('WebDAV: ${res.message}')),
                              );
                            }
                          },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: EfChamferButton(
                    label: tr.t('Pull', '拉取合并', '拉取合併'),
                    style: EfActionStyle.secondary,
                    height: 38,
                    onTap: c.webDavSyncing
                        ? null
                        : () async {
                            await saveFields();
                            final res = await c.syncWebDavPullMerge();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('WebDAV: ${res.message}')),
                              );
                            }
                          },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBackupAndAboutCard(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    return EfBox(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EfSectionHeader(title: tr.backupAboutTitle),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: EfChamferButton(
                  label: tr.btnExport,
                  icon: Icons.upload_file_outlined,
                  style: EfActionStyle.primary,
                  height: 44,
                  onTap: () async {
                    final jsonStr = c.exportBackup();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(tr.t(
                            'JSON backup copied to clipboard (${c.records.length} shifts, ${c.tasks.length} tasks)',
                            'JSON 备份已复制到剪贴板（${c.records.length} 条工时，${c.tasks.length} 条待办）',
                            'JSON 備份已複製到剪貼簿（${c.records.length} 筆工時，${c.tasks.length} 筆待辦）',
                          )),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: EfChamferButton(
                  label: tr.btnImport,
                  icon: Icons.download_outlined,
                  style: EfActionStyle.secondary,
                  height: 44,
                  onTap: () => _showImportDialog(context, pal, tr, c),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          EfChamferButton(
            label: tr.btnClearAll,
            icon: Icons.delete_sweep_outlined,
            style: EfActionStyle.danger,
            height: 42,
            onTap: () => _confirmClear(context, pal, tr, c),
          ),
          const SizedBox(height: 14),
          Text(
            tr.t(
              'EndShift v4.5.0 · Swiss Industrial Shift, Payroll & Weather Terminal\n'
                  'Color-coded 7-day weather & astronomy, expandable calendar with daily tasks & SMS extraction, hardened WebDAV sync & JSON/CSV file import.',
              'EndShift v4.5.0 · 终末地瑞士平面工业工时与气象终端\n'
                  '支持气象语义色阶、可展开大日历与短信待办日志、静谧休息色、加固版 WebDAV 同步与本地 JSON/CSV 文件直接导入。',
              'EndShift v4.5.0 · 終末地瑞士平面工業工時與氣象終端\n'
                  '支援氣象語意色階、可展開大日曆與簡訊待辦日誌、靜謐休息色、加固版 WebDAV 同步與本地 JSON/CSV 檔案直接匯入。',
            ),
            style: TextStyle(fontSize: 11, color: pal.ink2, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(EndShiftColors pal, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: pal.ink2,
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _switchRow(
    EndShiftColors pal,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: pal.ink),
          ),
        ),
        const SizedBox(width: 8),
        EfSwitch(value: value, onChanged: onChanged),
      ],
    );
  }

  Widget _valueTile(
    EndShiftColors pal, {
    required int index,
    required String title,
    required String valueText,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: pal.rule, width: 1.0)),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              padding: const EdgeInsets.symmetric(vertical: 2),
              color: pal.chip,
              alignment: Alignment.center,
              child: Text(
                index.toString().padLeft(2, '0'),
                style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: pal.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 10.5, color: pal.ink2),
                    ),
                ],
              ),
            ),
            Text(
              valueText,
              style: EfMono.num(13.5, weight: FontWeight.w800, color: pal.ink),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_sharp, size: 16, color: pal.ink2),
          ],
        ),
      ),
    );
  }

  Widget _timeBox(
    BuildContext context,
    EndShiftColors pal,
    String label,
    String value,
    ValueChanged<String> onChanged,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        final m = Pay.toMinutes(value) ?? 480;
        final picked = await show24HourTimePicker(
          context,
          initialTime: TimeOfDay(hour: (m ~/ 60) % 24, minute: m % 60),
        );
        if (picked != null) {
          onChanged('${Pay.pad2(picked.hour)}:${Pay.pad2(picked.minute)}');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: pal.subPanel,
          border: Border.all(color: pal.rule),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: pal.ink2)),
            const SizedBox(height: 3),
            Text(
              value,
              style: EfMono.num(14.5, weight: FontWeight.w800, color: pal.ink),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateBox(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    String label,
    double value,
    ValueChanged<double> onSave,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _editNumberDialog(
        context,
        pal,
        tr,
        title: label,
        initial: value,
        onSave: onSave,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: pal.subPanel,
          border: Border.all(color: pal.rule),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: pal.ink2)),
            const SizedBox(height: 3),
            Text(
              '×${value.toStringAsFixed(1)}',
              style: EfMono.num(14.5, weight: FontWeight.w800, color: pal.ink),
            ),
          ],
        ),
      ),
    );
  }

  void _editNumberDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr, {
    required String title,
    required double initial,
    required ValueChanged<double> onSave,
  }) {
    final ctrl = TextEditingController(
      text: initial == initial.roundToDouble()
          ? initial.round().toString()
          : initial.toString(),
    );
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
              EfSectionHeader(title: title),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: EfMono.num(16, color: pal.ink),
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
                        final v = double.tryParse(ctrl.text.trim());
                        if (v != null && v >= 0) {
                          onSave(v);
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

  void _showImportDialog(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    final ctrl = TextEditingController();
    String? pickedName;
    showNiriDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Dialog(
          backgroundColor: pal.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: pal.ink),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EfSectionHeader(title: tr.btnImport),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: EfChamferButton(
                        label: tr.t('Pick File', '选择文件', '選擇檔案'),
                        icon: Icons.folder_open_outlined,
                        style: EfActionStyle.secondary,
                        height: 36,
                        onTap: () async {
                          final picked = await NativeBridge.pickTextFile();
                          if (picked.ok && picked.content.isNotEmpty) {
                            ctrl.text = picked.content;
                            setDlgState(() => pickedName = picked.name);
                          } else if (!picked.cancelled && ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  picked.error ??
                                      tr.t('Failed to read file', '文件读取失败', '檔案讀取失敗'),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: EfChamferButton(
                        label: tr.t('Paste', '粘贴剪贴板', '貼上剪貼簿'),
                        icon: Icons.content_paste_outlined,
                        style: EfActionStyle.secondary,
                        height: 36,
                        onTap: () async {
                          final clip = await Clipboard.getData(Clipboard.kTextPlain);
                          if (clip?.text != null) {
                            ctrl.text = clip!.text!;
                            setDlgState(() => pickedName = null);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                if (pickedName != null && pickedName!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${tr.t('Selected', '已选文件', '已選檔案')}: $pickedName',
                    style: EfMono.tag(9.5, color: pal.ink2, letterSpacing: 0.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  maxLines: 6,
                  style: EfMono.num(11, weight: FontWeight.w500, color: pal.ink),
                  decoration: InputDecoration(
                    hintText: tr.t(
                      'Paste v2.0–v2.3 backup JSON or pick a .json file...',
                      '粘贴 v2.0–v2.3 备份 JSON，或点击上方直接选择 .json 文件...',
                      '貼上 v2.0–v2.3 備份 JSON，或點擊上方直接選擇 .json 檔案...',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                        label: tr.confirm,
                        style: EfActionStyle.primary,
                        height: 40,
                        onTap: () async {
                          final res = await c.importBackupDetailed(ctrl.text);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            final jumpNote = res.jumpedMonth != null
                                ? tr.t(
                                    ' · Jumped to ${res.jumpedMonth}',
                                    ' · 已切换到 ${res.jumpedMonth}',
                                    ' · 已切換到 ${res.jumpedMonth}',
                                  )
                                : '';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  res.ok
                                      ? tr.t(
                                          'Restored ${res.recordsCount} shifts, ${res.expensesCount} expenses, ${res.tasksCount} tasks$jumpNote',
                                          '已恢复 ${res.recordsCount} 条工时、${res.expensesCount} 笔开支、${res.tasksCount} 条待办$jumpNote',
                                          '已還原 ${res.recordsCount} 筆工時、${res.expensesCount} 筆開支、${res.tasksCount} 筆待辦$jumpNote',
                                        )
                                      : tr.t(
                                          'Import failed: ${res.error}',
                                          '导入失败：${res.error}',
                                          '匯入失敗：${res.error}',
                                        ),
                                ),
                              ),
                            );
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
      ),
    );
  }

  void _confirmClear(
    BuildContext context,
    EndShiftColors pal,
    S tr,
    AppController c,
  ) {
    showNiriDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: pal.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: pal.danger),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EfSectionHeader(title: tr.btnClearAll),
              const SizedBox(height: 10),
              Text(
                tr.t(
                  'This removes all local shift records. Export a backup first if needed.',
                  '此操作将清空本机全部工时记录，建议先导出备份或开启 WebDAV 同步。',
                  '此操作將清空本機全部工時記錄，建議先匯出備份或開啟 WebDAV 同步。',
                ),
                style: TextStyle(fontSize: 12, color: pal.ink2, height: 1.45),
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
                      label: tr.delete,
                      style: EfActionStyle.danger,
                      height: 40,
                      onTap: () {
                        c.clearRecords();
                        Navigator.pop(ctx);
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

  String _minToHM(int m) => '${Pay.pad2((m ~/ 60) % 24)}:${Pay.pad2(m % 60)}';
}
