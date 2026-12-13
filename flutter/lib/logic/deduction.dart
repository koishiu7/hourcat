/// 工时娘 · 东莞五险一金与个人所得税计算引擎（纯 Dart，无 UI 依赖）
///
/// 口径参考东莞市 2026 年现行标准：
/// - 东莞最低工资：2,300 元/月（2026 年 9 月起）
/// - 养老保险（个人 8%）：基数下限 5,521 元，上限 27,603 元（2026 年 7 月起）
/// - 医疗保险（含生育，个人）：单建统筹 0.5% / 统账结合 2.0%，基数下限 4,775 元，上限 27,549 元（2026 年 7 月起）
/// - 失业保险（个人 0.2%）：基数下限 2,300 元，上限 27,702 元（2026 年 9 月起）
/// - 工伤 / 生育保险：个人 0%（全额由单位承担）
/// - 住房公积金（个人 5%–12%）：基数下限 2,300 元，上限 27,700 元（2026 年 9 月起）
/// - 个人所得税：中国综合所得月度 7 级超额累进预扣税率表（起征点 5,000 元/月）
library;

class DongguanStandards {
  static const double minWage = 2300.0;

  static const double pensionMinBase = 5521.0;
  static const double pensionMaxBase = 27603.0;
  static const double pensionPersonalRate = 0.08;

  static const double medicalMinBase = 4775.0;
  static const double medicalMaxBase = 27549.0;
  static const double medicalSingleRate = 0.005;
  static const double medicalCombinedRate = 0.02;

  static const double unemploymentMinBase = 2300.0;
  static const double unemploymentMaxBase = 27702.0;
  static const double unemploymentPersonalRate = 0.002;

  static const double housingFundMinBase = 2300.0;
  static const double housingFundMaxBase = 27700.0;
  static const double housingFundMinRate = 0.05;
  static const double housingFundMaxRate = 0.12;

  static const double taxThreshold = 5000.0;
}

/// 社保与公积金缴费基数模式
enum ContributionBaseMode {
  dongguanMin, // 按东莞现行最低下限（厂区/普通企业常见口径）
  actualSalary, // 按当月应发工资（自动按东莞上下限裁剪）
  custom, // 自定义各项基数
}

extension ContributionBaseModeLabel on ContributionBaseMode {
  String get label {
    switch (this) {
      case ContributionBaseMode.dongguanMin:
        return '东莞现行下限';
      case ContributionBaseMode.actualSalary:
        return '按应发自动裁剪';
      case ContributionBaseMode.custom:
        return '自定义基数';
    }
  }

  String get description {
    switch (this) {
      case ContributionBaseMode.dongguanMin:
        return '养老 5,521 · 医保 4,775 · 失业/公积金 2,300';
      case ContributionBaseMode.actualSalary:
        return '按当月税前应发金额，在东莞各项上下限内自动取整计算';
      case ContributionBaseMode.custom:
        return '手动填写各项申报缴费基数，适配不同企业口径';
    }
  }
}

/// 东莞职工医保参保档次
enum DongguanMedicalPlan {
  singlePool, // 单建统筹（个人 0.5%，东莞普通企业主流）
  combinedAccount, // 统账结合有个账（个人 2.0%）
}

extension DongguanMedicalPlanLabel on DongguanMedicalPlan {
  String get label {
    switch (this) {
      case DongguanMedicalPlan.singlePool:
        return '单建统筹 0.5%';
      case DongguanMedicalPlan.combinedAccount:
        return '统账结合 2.0%';
    }
  }

  double get personalRate {
    switch (this) {
      case DongguanMedicalPlan.singlePool:
        return DongguanStandards.medicalSingleRate;
      case DongguanMedicalPlan.combinedAccount:
        return DongguanStandards.medicalCombinedRate;
    }
  }
}

/// 东莞社保、公积金、个税与固定补扣设置
class DeductionSettings {
  final bool enabled; // 总开关：是否启用税后估算
  final bool enableSocialInsurance; // 是否扣除东莞社保（养老+医疗+失业）
  final bool enableHousingFund; // 是否扣除住房公积金
  final bool enableIncomeTax; // 是否计算个人所得税
  final ContributionBaseMode baseMode;
  final DongguanMedicalPlan medicalPlan;
  final double housingFundRate; // 0.05 - 0.12
  final double customPensionBase;
  final double customMedicalBase;
  final double customUnemploymentBase;
  final double customHousingFundBase;
  final double specialAdditionalDeduction; // 个税专项附加扣除（元/月）
  final double monthlyAllowance; // 固定月度补贴（餐补/房补/全勤奖）
  final double otherDeduction; // 其他固定扣款（宿舍水电/食堂等）

  const DeductionSettings({
    this.enabled = true,
    this.enableSocialInsurance = true,
    this.enableHousingFund = true,
    this.enableIncomeTax = true,
    this.baseMode = ContributionBaseMode.dongguanMin,
    this.medicalPlan = DongguanMedicalPlan.singlePool,
    this.housingFundRate = 0.05,
    this.customPensionBase = DongguanStandards.pensionMinBase,
    this.customMedicalBase = DongguanStandards.medicalMinBase,
    this.customUnemploymentBase = DongguanStandards.unemploymentMinBase,
    this.customHousingFundBase = DongguanStandards.housingFundMinBase,
    this.specialAdditionalDeduction = 0,
    this.monthlyAllowance = 0,
    this.otherDeduction = 0,
  });

  DeductionSettings copyWith({
    bool? enabled,
    bool? enableSocialInsurance,
    bool? enableHousingFund,
    bool? enableIncomeTax,
    ContributionBaseMode? baseMode,
    DongguanMedicalPlan? medicalPlan,
    double? housingFundRate,
    double? customPensionBase,
    double? customMedicalBase,
    double? customUnemploymentBase,
    double? customHousingFundBase,
    double? specialAdditionalDeduction,
    double? monthlyAllowance,
    double? otherDeduction,
  }) {
    return DeductionSettings(
      enabled: enabled ?? this.enabled,
      enableSocialInsurance: enableSocialInsurance ?? this.enableSocialInsurance,
      enableHousingFund: enableHousingFund ?? this.enableHousingFund,
      enableIncomeTax: enableIncomeTax ?? this.enableIncomeTax,
      baseMode: baseMode ?? this.baseMode,
      medicalPlan: medicalPlan ?? this.medicalPlan,
      housingFundRate: housingFundRate ?? this.housingFundRate,
      customPensionBase: customPensionBase ?? this.customPensionBase,
      customMedicalBase: customMedicalBase ?? this.customMedicalBase,
      customUnemploymentBase: customUnemploymentBase ?? this.customUnemploymentBase,
      customHousingFundBase: customHousingFundBase ?? this.customHousingFundBase,
      specialAdditionalDeduction:
          specialAdditionalDeduction ?? this.specialAdditionalDeduction,
      monthlyAllowance: monthlyAllowance ?? this.monthlyAllowance,
      otherDeduction: otherDeduction ?? this.otherDeduction,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'enableSocialInsurance': enableSocialInsurance,
        'enableHousingFund': enableHousingFund,
        'enableIncomeTax': enableIncomeTax,
        'baseMode': baseMode.name,
        'medicalPlan': medicalPlan.name,
        'housingFundRate': housingFundRate,
        'customPensionBase': customPensionBase,
        'customMedicalBase': customMedicalBase,
        'customUnemploymentBase': customUnemploymentBase,
        'customHousingFundBase': customHousingFundBase,
        'specialAdditionalDeduction': specialAdditionalDeduction,
        'monthlyAllowance': monthlyAllowance,
        'otherDeduction': otherDeduction,
      };

  factory DeductionSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DeductionSettings();
    double d(Object? v, double fallback) =>
        (v is num) ? v.toDouble() : (v != null ? double.tryParse('$v') ?? fallback : fallback);
    bool b(Object? v, bool fallback) => (v is bool) ? v : fallback;

    ContributionBaseMode mode = ContributionBaseMode.dongguanMin;
    final modeStr = json['baseMode'] as String?;
    if (modeStr == ContributionBaseMode.actualSalary.name) {
      mode = ContributionBaseMode.actualSalary;
    } else if (modeStr == ContributionBaseMode.custom.name) {
      mode = ContributionBaseMode.custom;
    }

    DongguanMedicalPlan plan = DongguanMedicalPlan.singlePool;
    final planStr = json['medicalPlan'] as String?;
    if (planStr == DongguanMedicalPlan.combinedAccount.name) {
      plan = DongguanMedicalPlan.combinedAccount;
    }

    final rawHfRate = d(json['housingFundRate'], 0.05);
    final hfRate = rawHfRate.clamp(
      DongguanStandards.housingFundMinRate,
      DongguanStandards.housingFundMaxRate,
    );

    return DeductionSettings(
      enabled: b(json['enabled'], true),
      enableSocialInsurance: b(json['enableSocialInsurance'], true),
      enableHousingFund: b(json['enableHousingFund'], true),
      enableIncomeTax: b(json['enableIncomeTax'], true),
      baseMode: mode,
      medicalPlan: plan,
      housingFundRate: hfRate.toDouble(),
      customPensionBase: d(json['customPensionBase'], DongguanStandards.pensionMinBase),
      customMedicalBase: d(json['customMedicalBase'], DongguanStandards.medicalMinBase),
      customUnemploymentBase:
          d(json['customUnemploymentBase'], DongguanStandards.unemploymentMinBase),
      customHousingFundBase:
          d(json['customHousingFundBase'], DongguanStandards.housingFundMinBase),
      specialAdditionalDeduction: d(json['specialAdditionalDeduction'], 0),
      monthlyAllowance: d(json['monthlyAllowance'], 0),
      otherDeduction: d(json['otherDeduction'], 0),
    );
  }
}

/// 扣除明细与到手结果
class DeductionBreakdown {
  final bool enabled;
  final double grossBasePay; // 底薪 + 加班费 - 请假扣款
  final double monthlyAllowance; // 固定补贴
  final double grossTotal; // 税前应发合计

  final double pensionBase;
  final double pension; // 养老个人 8%
  final double medicalBase;
  final double medical; // 医疗个人 0.5% / 2%
  final double medicalRate;
  final double unemploymentBase;
  final double unemployment; // 失业个人 0.2%
  final double socialInsuranceTotal; // 个人社保合计

  final double housingFundBase;
  final double housingFundRate;
  final double housingFund; // 个人公积金
  final double housingFundEmployer; // 单位同步缴存公积金（参考）

  final double taxThreshold; // 个税起征点 5,000
  final double specialAdditionalDeduction; // 专项附加扣除
  final double taxableIncome; // 应纳税所得额
  final double taxRate; // 适用税率
  final double quickDeduction; // 速算扣除数
  final double incomeTax; // 当月预扣个人所得税

  final double otherDeduction; // 其他固定扣款
  final double totalDeductions; // 个人扣款总计
  final double netPay; // 预计到手实发

  const DeductionBreakdown({
    required this.enabled,
    required this.grossBasePay,
    required this.monthlyAllowance,
    required this.grossTotal,
    required this.pensionBase,
    required this.pension,
    required this.medicalBase,
    required this.medical,
    required this.medicalRate,
    required this.unemploymentBase,
    required this.unemployment,
    required this.socialInsuranceTotal,
    required this.housingFundBase,
    required this.housingFundRate,
    required this.housingFund,
    required this.housingFundEmployer,
    required this.taxThreshold,
    required this.specialAdditionalDeduction,
    required this.taxableIncome,
    required this.taxRate,
    required this.quickDeduction,
    required this.incomeTax,
    required this.otherDeduction,
    required this.totalDeductions,
    required this.netPay,
  });

  /// 公积金双边入账总额（个人 + 单位）
  double get housingFundMonthlyCredit =>
      DeductionCalculator.round2(housingFund + housingFundEmployer);
}

class _TaxBracket {
  final double limit;
  final double rate;
  final double quickDeduction;
  const _TaxBracket(this.limit, this.rate, this.quickDeduction);
}

/// 东莞五险一金与个税计算器
class DeductionCalculator {
  static const List<_TaxBracket> _monthlyBrackets = [
    _TaxBracket(3000, 0.03, 0),
    _TaxBracket(12000, 0.10, 210),
    _TaxBracket(25000, 0.20, 1410),
    _TaxBracket(35000, 0.25, 2660),
    _TaxBracket(55000, 0.30, 4410),
    _TaxBracket(80000, 0.35, 7160),
    _TaxBracket(double.infinity, 0.45, 15160),
  ];

  static double round2(double v) {
    final r = (v * 100).roundToDouble() / 100;
    return r == 0 ? 0.0 : r;
  }

  static double _clampBase(double value, double minVal, double maxVal) {
    if (value < minVal) return minVal;
    if (value > maxVal) return maxVal;
    return value;
  }

  static double _resolveBase({
    required ContributionBaseMode mode,
    required double grossTotal,
    required double minBase,
    required double maxBase,
    required double customBase,
  }) {
    switch (mode) {
      case ContributionBaseMode.dongguanMin:
        return minBase;
      case ContributionBaseMode.actualSalary:
        return _clampBase(grossTotal, minBase, maxBase);
      case ContributionBaseMode.custom:
        return customBase > 0 ? customBase : 0;
    }
  }

  /// 根据月应纳税所得额计算个税，返回 (税额, 适用税率, 速算扣除数)
  static (double, double, double) calcMonthlyIncomeTax(double taxableIncome) {
    if (taxableIncome <= 0) return (0.0, 0.0, 0.0);
    for (final b in _monthlyBrackets) {
      if (taxableIncome <= b.limit) {
        final tax = round2(taxableIncome * b.rate - b.quickDeduction);
        return (tax > 0 ? tax : 0.0, b.rate, b.quickDeduction);
      }
    }
    final top = _monthlyBrackets.last;
    final tax = round2(taxableIncome * top.rate - top.quickDeduction);
    return (tax > 0 ? tax : 0.0, top.rate, top.quickDeduction);
  }

  /// 完整计算东莞社保、公积金、个税与预计到手工资
  static DeductionBreakdown calculate(
    double grossBasePay,
    DeductionSettings settings,
  ) {
    final allowance = settings.monthlyAllowance > 0 ? round2(settings.monthlyAllowance) : 0.0;
    final grossTotal = round2(grossBasePay + allowance);
    final otherDed = settings.otherDeduction > 0 ? round2(settings.otherDeduction) : 0.0;

    if (!settings.enabled) {
      final net = round2(grossTotal - otherDed);
      return DeductionBreakdown(
        enabled: false,
        grossBasePay: round2(grossBasePay),
        monthlyAllowance: allowance,
        grossTotal: grossTotal,
        pensionBase: 0,
        pension: 0,
        medicalBase: 0,
        medical: 0,
        medicalRate: settings.medicalPlan.personalRate,
        unemploymentBase: 0,
        unemployment: 0,
        socialInsuranceTotal: 0,
        housingFundBase: 0,
        housingFundRate: settings.housingFundRate,
        housingFund: 0,
        housingFundEmployer: 0,
        taxThreshold: DongguanStandards.taxThreshold,
        specialAdditionalDeduction: settings.specialAdditionalDeduction,
        taxableIncome: 0,
        taxRate: 0,
        quickDeduction: 0,
        incomeTax: 0,
        otherDeduction: otherDed,
        totalDeductions: otherDed,
        netPay: net,
      );
    }

    // 1. 东莞社保（养老 + 医疗 + 失业）
    double pensionBase = 0;
    double pension = 0;
    double medicalBase = 0;
    double medical = 0;
    final medicalRate = settings.medicalPlan.personalRate;
    double unemploymentBase = 0;
    double unemployment = 0;

    if (settings.enableSocialInsurance) {
      pensionBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: DongguanStandards.pensionMinBase,
        maxBase: DongguanStandards.pensionMaxBase,
        customBase: settings.customPensionBase,
      );
      medicalBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: DongguanStandards.medicalMinBase,
        maxBase: DongguanStandards.medicalMaxBase,
        customBase: settings.customMedicalBase,
      );
      unemploymentBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: DongguanStandards.unemploymentMinBase,
        maxBase: DongguanStandards.unemploymentMaxBase,
        customBase: settings.customUnemploymentBase,
      );

      pension = round2(pensionBase * DongguanStandards.pensionPersonalRate);
      medical = round2(medicalBase * medicalRate);
      unemployment = round2(unemploymentBase * DongguanStandards.unemploymentPersonalRate);
    }
    final socialTotal = round2(pension + medical + unemployment);

    // 2. 东莞住房公积金
    double hfBase = 0;
    double hfPersonal = 0;
    double hfEmployer = 0;
    final hfRate = settings.housingFundRate
        .clamp(DongguanStandards.housingFundMinRate, DongguanStandards.housingFundMaxRate)
        .toDouble();

    if (settings.enableHousingFund) {
      hfBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: DongguanStandards.housingFundMinBase,
        maxBase: DongguanStandards.housingFundMaxBase,
        customBase: settings.customHousingFundBase,
      );
      hfPersonal = round2(hfBase * hfRate);
      hfEmployer = hfPersonal;
    }

    // 3. 个人所得税
    final specialDed =
        settings.specialAdditionalDeduction > 0 ? round2(settings.specialAdditionalDeduction) : 0.0;
    final rawTaxable = grossTotal -
        socialTotal -
        hfPersonal -
        DongguanStandards.taxThreshold -
        specialDed;
    final taxableIncome = rawTaxable > 0 ? round2(rawTaxable) : 0.0;

    double incomeTax = 0;
    double taxRate = 0;
    double quickDeduction = 0;
    if (settings.enableIncomeTax && taxableIncome > 0) {
      final (tax, rate, quick) = calcMonthlyIncomeTax(taxableIncome);
      incomeTax = tax;
      taxRate = rate;
      quickDeduction = quick;
    }

    final totalDeductions = round2(socialTotal + hfPersonal + incomeTax + otherDed);
    final netPay = round2(grossTotal - totalDeductions);

    return DeductionBreakdown(
      enabled: true,
      grossBasePay: round2(grossBasePay),
      monthlyAllowance: allowance,
      grossTotal: grossTotal,
      pensionBase: round2(pensionBase),
      pension: pension,
      medicalBase: round2(medicalBase),
      medical: medical,
      medicalRate: medicalRate,
      unemploymentBase: round2(unemploymentBase),
      unemployment: unemployment,
      socialInsuranceTotal: socialTotal,
      housingFundBase: round2(hfBase),
      housingFundRate: hfRate,
      housingFund: hfPersonal,
      housingFundEmployer: hfEmployer,
      taxThreshold: DongguanStandards.taxThreshold,
      specialAdditionalDeduction: specialDed,
      taxableIncome: taxableIncome,
      taxRate: taxRate,
      quickDeduction: quickDeduction,
      incomeTax: incomeTax,
      otherDeduction: otherDed,
      totalDeductions: totalDeductions,
      netPay: netPay,
    );
  }
}
