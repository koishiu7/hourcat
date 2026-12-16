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

/// 城市 / 地区五险一金与最低工资标准档案（支持广东、福建、湖南、一线与国际通用）
class RegionProfile {
  final String id;
  final String code; // 工业 HUD 区域代号，如 DG / SZ / XM / QZ / CS / CD / INTL
  final String groupZh;
  final String groupEn;
  final String nameZh;
  final String nameTw;
  final String nameEn;
  final String defaultCity; // 联动天气与经纬度的默认城市名
  final double minWage; // 当地最低工资（用作默认加班基数）
  final double pensionMinBase;
  final double pensionMaxBase;
  final double pensionRate;
  final double medicalMinBase;
  final double medicalMaxBase;
  final double medicalSingleRate;
  final double medicalCombinedRate;
  final double unemploymentMinBase;
  final double unemploymentMaxBase;
  final double unemploymentRate;
  final double housingFundMinBase;
  final double housingFundMaxBase;
  final double taxThreshold;
  final bool defaultCombinedMedical;

  const RegionProfile({
    required this.id,
    required this.code,
    required this.groupZh,
    required this.groupEn,
    required this.nameZh,
    required this.nameTw,
    required this.nameEn,
    required this.defaultCity,
    required this.minWage,
    required this.pensionMinBase,
    required this.pensionMaxBase,
    this.pensionRate = 0.08,
    required this.medicalMinBase,
    required this.medicalMaxBase,
    this.medicalSingleRate = 0.005,
    this.medicalCombinedRate = 0.02,
    required this.unemploymentMinBase,
    required this.unemploymentMaxBase,
    this.unemploymentRate = 0.002,
    required this.housingFundMinBase,
    required this.housingFundMaxBase,
    this.taxThreshold = 5000.0,
    this.defaultCombinedMedical = true,
  });
}

const List<RegionProfile> regionProfiles = [
  // ---- 广东 Guangdong ----
  RegionProfile(
    id: 'dongguan',
    code: 'DG',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '东莞',
    nameTw: '東莞',
    nameEn: 'Dongguan',
    defaultCity: '东莞大宁',
    minWage: 2300.0,
    pensionMinBase: 5521.0,
    pensionMaxBase: 27603.0,
    medicalMinBase: 4775.0,
    medicalMaxBase: 27549.0,
    unemploymentMinBase: 2300.0,
    unemploymentMaxBase: 27702.0,
    housingFundMinBase: 2300.0,
    housingFundMaxBase: 27700.0,
    defaultCombinedMedical: false,
  ),
  RegionProfile(
    id: 'shenzhen',
    code: 'SZ',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '深圳',
    nameTw: '深圳',
    nameEn: 'Shenzhen',
    defaultCity: '深圳',
    minWage: 2520.0,
    pensionMinBase: 4492.0,
    pensionMaxBase: 27501.0,
    medicalMinBase: 6733.0,
    medicalMaxBase: 33666.0,
    unemploymentMinBase: 2520.0,
    unemploymentMaxBase: 27501.0,
    housingFundMinBase: 2520.0,
    housingFundMaxBase: 43659.0,
  ),
  RegionProfile(
    id: 'guangzhou',
    code: 'GZ',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '广州',
    nameTw: '廣州',
    nameEn: 'Guangzhou',
    defaultCity: '广州',
    minWage: 2500.0,
    pensionMinBase: 5510.0,
    pensionMaxBase: 27549.0,
    medicalMinBase: 6236.0,
    medicalMaxBase: 31179.0,
    unemploymentMinBase: 2500.0,
    unemploymentMaxBase: 39579.0,
    housingFundMinBase: 2500.0,
    housingFundMaxBase: 39579.0,
  ),
  RegionProfile(
    id: 'foshan',
    code: 'FS',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '佛山',
    nameTw: '佛山',
    nameEn: 'Foshan',
    defaultCity: '佛山',
    minWage: 2080.0,
    pensionMinBase: 4775.0,
    pensionMaxBase: 27549.0,
    medicalMinBase: 4775.0,
    medicalMaxBase: 27549.0,
    unemploymentMinBase: 2080.0,
    unemploymentMaxBase: 27549.0,
    housingFundMinBase: 2080.0,
    housingFundMaxBase: 28770.0,
  ),
  RegionProfile(
    id: 'zhuhai',
    code: 'ZH',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '珠海',
    nameTw: '珠海',
    nameEn: 'Zhuhai',
    defaultCity: '珠海',
    minWage: 2080.0,
    pensionMinBase: 4775.0,
    pensionMaxBase: 27549.0,
    medicalMinBase: 4775.0,
    medicalMaxBase: 27549.0,
    unemploymentMinBase: 2080.0,
    unemploymentMaxBase: 27549.0,
    housingFundMinBase: 2080.0,
    housingFundMaxBase: 31176.0,
  ),
  RegionProfile(
    id: 'huizhou',
    code: 'HZ',
    groupZh: '广东',
    groupEn: 'Guangdong',
    nameZh: '惠州',
    nameTw: '惠州',
    nameEn: 'Huizhou',
    defaultCity: '惠州',
    minWage: 1850.0,
    pensionMinBase: 4775.0,
    pensionMaxBase: 27549.0,
    medicalMinBase: 4775.0,
    medicalMaxBase: 27549.0,
    unemploymentMinBase: 1850.0,
    unemploymentMaxBase: 27549.0,
    housingFundMinBase: 1850.0,
    housingFundMaxBase: 26184.0,
  ),
  // ---- 福建 Fujian ----
  RegionProfile(
    id: 'xiamen',
    code: 'XM',
    groupZh: '福建',
    groupEn: 'Fujian',
    nameZh: '厦门',
    nameTw: '廈門',
    nameEn: 'Xiamen',
    defaultCity: '厦门',
    minWage: 2265.0,
    pensionMinBase: 4433.0,
    pensionMaxBase: 22164.0,
    medicalMinBase: 4433.0,
    medicalMaxBase: 22164.0,
    unemploymentMinBase: 2265.0,
    unemploymentMaxBase: 22164.0,
    unemploymentRate: 0.005,
    housingFundMinBase: 2265.0,
    housingFundMaxBase: 34191.0,
  ),
  RegionProfile(
    id: 'quanzhou',
    code: 'QZ',
    groupZh: '福建',
    groupEn: 'Fujian',
    nameZh: '泉州',
    nameTw: '泉州',
    nameEn: 'Quanzhou',
    defaultCity: '泉州',
    minWage: 2195.0,
    pensionMinBase: 4433.0,
    pensionMaxBase: 22164.0,
    medicalMinBase: 4433.0,
    medicalMaxBase: 22164.0,
    unemploymentMinBase: 2195.0,
    unemploymentMaxBase: 22164.0,
    unemploymentRate: 0.005,
    housingFundMinBase: 2195.0,
    housingFundMaxBase: 26646.0,
  ),
  // ---- 湖南 Hunan ----
  RegionProfile(
    id: 'changsha',
    code: 'CS',
    groupZh: '湖南',
    groupEn: 'Hunan',
    nameZh: '长沙',
    nameTw: '長沙',
    nameEn: 'Changsha',
    defaultCity: '长沙',
    minWage: 2100.0,
    pensionMinBase: 4027.0,
    pensionMaxBase: 20133.0,
    medicalMinBase: 4027.0,
    medicalMaxBase: 20133.0,
    unemploymentMinBase: 2100.0,
    unemploymentMaxBase: 20133.0,
    unemploymentRate: 0.003,
    housingFundMinBase: 2100.0,
    housingFundMaxBase: 31300.0,
  ),
  RegionProfile(
    id: 'changde',
    code: 'CD',
    groupZh: '湖南',
    groupEn: 'Hunan',
    nameZh: '常德',
    nameTw: '常德',
    nameEn: 'Changde',
    defaultCity: '常德',
    minWage: 1900.0,
    pensionMinBase: 4027.0,
    pensionMaxBase: 20133.0,
    medicalMinBase: 4027.0,
    medicalMaxBase: 20133.0,
    unemploymentMinBase: 1900.0,
    unemploymentMaxBase: 20133.0,
    unemploymentRate: 0.003,
    housingFundMinBase: 1900.0,
    housingFundMaxBase: 22500.0,
  ),
  // ---- 一线与国际 Major & Global ----
  RegionProfile(
    id: 'shanghai',
    code: 'SH',
    groupZh: '全国/国际',
    groupEn: 'National & Global',
    nameZh: '上海',
    nameTw: '上海',
    nameEn: 'Shanghai',
    defaultCity: '上海',
    minWage: 2690.0,
    pensionMinBase: 7384.0,
    pensionMaxBase: 36921.0,
    medicalMinBase: 7384.0,
    medicalMaxBase: 36921.0,
    unemploymentMinBase: 7384.0,
    unemploymentMaxBase: 36921.0,
    unemploymentRate: 0.005,
    housingFundMinBase: 2690.0,
    housingFundMaxBase: 36921.0,
  ),
  RegionProfile(
    id: 'beijing',
    code: 'BJ',
    groupZh: '全国/国际',
    groupEn: 'National & Global',
    nameZh: '北京',
    nameTw: '北京',
    nameEn: 'Beijing',
    defaultCity: '北京',
    minWage: 2420.0,
    pensionMinBase: 6821.0,
    pensionMaxBase: 35283.0,
    medicalMinBase: 6821.0,
    medicalMaxBase: 35283.0,
    unemploymentMinBase: 6821.0,
    unemploymentMaxBase: 35283.0,
    unemploymentRate: 0.005,
    housingFundMinBase: 2420.0,
    housingFundMaxBase: 35283.0,
  ),
  RegionProfile(
    id: 'hongkong',
    code: 'HK',
    groupZh: '全国/国际',
    groupEn: 'National & Global',
    nameZh: '香港',
    nameTw: '香港',
    nameEn: 'Hong Kong',
    defaultCity: '香港',
    minWage: 8000.0,
    pensionMinBase: 7100.0,
    pensionMaxBase: 30000.0,
    pensionRate: 0.05,
    medicalMinBase: 0.0,
    medicalMaxBase: 0.0,
    medicalSingleRate: 0.0,
    medicalCombinedRate: 0.0,
    unemploymentMinBase: 0.0,
    unemploymentMaxBase: 0.0,
    unemploymentRate: 0.0,
    housingFundMinBase: 0.0,
    housingFundMaxBase: 0.0,
    taxThreshold: 11000.0,
  ),
  RegionProfile(
    id: 'global',
    code: 'INTL',
    groupZh: '全国/国际',
    groupEn: 'National & Global',
    nameZh: '国际/通用',
    nameTw: '國際/通用',
    nameEn: 'Global / Custom',
    defaultCity: 'Tokyo',
    minWage: 2500.0,
    pensionMinBase: 4500.0,
    pensionMaxBase: 30000.0,
    medicalMinBase: 4500.0,
    medicalMaxBase: 30000.0,
    unemploymentMinBase: 2500.0,
    unemploymentMaxBase: 30000.0,
    housingFundMinBase: 2500.0,
    housingFundMaxBase: 30000.0,
  ),
];

RegionProfile regionProfileById(String? id) {
  if (id != null && id.isNotEmpty) {
    for (final p in regionProfiles) {
      if (p.id == id) return p;
    }
  }
  return regionProfiles.first;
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
  final String regionId; // 地区标准 ID（dongguan / shenzhen / xiamen / quanzhou / changsha / changde / global ...）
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
    this.regionId = 'dongguan',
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
    String? regionId,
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
      regionId: regionId ?? this.regionId,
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
        'regionId': regionId,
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
      regionId: (json['regionId'] as String?) ?? 'dongguan',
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
        taxThreshold: regionProfileById(settings.regionId).taxThreshold,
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

    final reg = regionProfileById(settings.regionId);

    // 1. 社保（养老 + 医疗 + 失业，按所选城市/地区标准动态核算）
    double pensionBase = 0;
    double pension = 0;
    double medicalBase = 0;
    double medical = 0;
    final medicalRate = settings.medicalPlan == DongguanMedicalPlan.singlePool
        ? reg.medicalSingleRate
        : reg.medicalCombinedRate;
    double unemploymentBase = 0;
    double unemployment = 0;

    if (settings.enableSocialInsurance) {
      pensionBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: reg.pensionMinBase,
        maxBase: reg.pensionMaxBase,
        customBase: settings.customPensionBase,
      );
      medicalBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: reg.medicalMinBase,
        maxBase: reg.medicalMaxBase,
        customBase: settings.customMedicalBase,
      );
      unemploymentBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: reg.unemploymentMinBase,
        maxBase: reg.unemploymentMaxBase,
        customBase: settings.customUnemploymentBase,
      );

      pension = round2(pensionBase * reg.pensionRate);
      medical = round2(medicalBase * medicalRate);
      unemployment = round2(unemploymentBase * reg.unemploymentRate);
    }
    final socialTotal = round2(pension + medical + unemployment);

    // 2. 住房公积金
    double hfBase = 0;
    double hfPersonal = 0;
    double hfEmployer = 0;
    final hfRate = settings.housingFundRate
        .clamp(DongguanStandards.housingFundMinRate, DongguanStandards.housingFundMaxRate)
        .toDouble();

    if (settings.enableHousingFund && reg.housingFundMaxBase > 0) {
      hfBase = _resolveBase(
        mode: settings.baseMode,
        grossTotal: grossTotal,
        minBase: reg.housingFundMinBase,
        maxBase: reg.housingFundMaxBase,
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
        reg.taxThreshold -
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
      taxThreshold: regionProfileById(settings.regionId).taxThreshold,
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
