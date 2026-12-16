/// 工时娘 · 薪资计算核心（纯 Dart，无 UI 依赖）
///
/// 规则：
/// - 时薪 = 加班基数 ÷ 月计薪天数 ÷ 日标准工时（加班基数 = 东莞最低工资 2300）
/// - 正常班次 8 小时按底薪算（底薪 5000 = 2300 基本 + 2700 绩效；缺勤按时数精确扣）
/// - 平日加班：从「加班起点」起，每满 30 分钟计一次有效加班 ×1.5
/// - 周末：全部工时 ×2（同样按 30 分钟取整）
/// - 节假日：全部工时 ×3（一般不加）
library;

import 'deduction.dart';

export 'deduction.dart';

class PaySettings {
  final double baseSalary; // 底薪（元/月）= 2300 基本 + 2700 绩效
  final double otBase; // 加班基数（元/月，东莞最低工资）
  final double monthDays; // 月计薪天数
  final double stdHours; // 日标准工时
  final double weekdayRate; // 平日加班倍数
  final double weekendRate; // 周末加班倍数
  final double holidayRate; // 节假日倍数
  final int breakMin; // 默认休息时长（分钟）
  final int otStartMin; // 加班起点（分钟，默认 18:00）
  final int otUnitMin; // 加班最小计费单位（分钟）
  final String shiftAMIn;
  final String shiftAMOut;
  final String shiftPMIn;
  final String shiftPMOut;
  final DeductionSettings deduction;

  const PaySettings({
    this.baseSalary = 5000,
    this.otBase = 2300,
    this.monthDays = 21.75,
    this.stdHours = 8,
    this.weekdayRate = 1.5,
    this.weekendRate = 2,
    this.holidayRate = 3,
    this.breakMin = 60,
    this.otStartMin = 18 * 60,
    this.otUnitMin = 30,
    this.shiftAMIn = '07:50',
    this.shiftAMOut = '11:50',
    this.shiftPMIn = '13:20',
    this.shiftPMOut = '17:20',
    this.deduction = const DeductionSettings(),
  });

  PaySettings copyWith({
    double? baseSalary,
    double? otBase,
    double? monthDays,
    double? stdHours,
    double? weekdayRate,
    double? weekendRate,
    double? holidayRate,
    int? breakMin,
    int? otStartMin,
    int? otUnitMin,
    String? shiftAMIn,
    String? shiftAMOut,
    String? shiftPMIn,
    String? shiftPMOut,
    DeductionSettings? deduction,
  }) {
    return PaySettings(
      baseSalary: baseSalary ?? this.baseSalary,
      otBase: otBase ?? this.otBase,
      monthDays: monthDays ?? this.monthDays,
      stdHours: stdHours ?? this.stdHours,
      weekdayRate: weekdayRate ?? this.weekdayRate,
      weekendRate: weekendRate ?? this.weekendRate,
      holidayRate: holidayRate ?? this.holidayRate,
      breakMin: breakMin ?? this.breakMin,
      otStartMin: otStartMin ?? this.otStartMin,
      otUnitMin: otUnitMin ?? this.otUnitMin,
      shiftAMIn: shiftAMIn ?? this.shiftAMIn,
      shiftAMOut: shiftAMOut ?? this.shiftAMOut,
      shiftPMIn: shiftPMIn ?? this.shiftPMIn,
      shiftPMOut: shiftPMOut ?? this.shiftPMOut,
      deduction: deduction ?? this.deduction,
    );
  }

  Map<String, dynamic> toJson() => {
        'baseSalary': baseSalary,
        'otBase': otBase,
        'monthDays': monthDays,
        'stdHours': stdHours,
        'weekdayRate': weekdayRate,
        'weekendRate': weekendRate,
        'holidayRate': holidayRate,
        'breakMin': breakMin,
        'otStartMin': otStartMin,
        'otUnitMin': otUnitMin,
        'shiftAMIn': shiftAMIn,
        'shiftAMOut': shiftAMOut,
        'shiftPMIn': shiftPMIn,
        'shiftPMOut': shiftPMOut,
        'deduction': deduction.toJson(),
      };

  factory PaySettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaySettings();
    double d(Object? v, double fallback) =>
        (v is num) ? v.toDouble() : (v != null ? double.tryParse('$v') ?? fallback : fallback);
    int i(Object? v, int fallback) =>
        (v is num) ? v.toInt() : (v != null ? int.tryParse('$v') ?? fallback : fallback);
    String str(Object? v, String fallback) => (v is String && v.isNotEmpty) ? v : fallback;
    return PaySettings(
      baseSalary: d(json['baseSalary'], 5000),
      otBase: d(json['otBase'], 2300),
      monthDays: d(json['monthDays'], 21.75),
      stdHours: d(json['stdHours'], 8),
      weekdayRate: d(json['weekdayRate'], 1.5),
      weekendRate: d(json['weekendRate'], 2),
      holidayRate: d(json['holidayRate'], 3),
      breakMin: i(json['breakMin'], 60),
      otStartMin: i(json['otStartMin'], 18 * 60),
      otUnitMin: i(json['otUnitMin'], 30),
      shiftAMIn: str(json['shiftAMIn'], '07:50'),
      shiftAMOut: str(json['shiftAMOut'], '11:50'),
      shiftPMIn: str(json['shiftPMIn'], '13:20'),
      shiftPMOut: str(json['shiftPMOut'], '17:20'),
      deduction: DeductionSettings.fromJson(json['deduction'] as Map<String, dynamic>?),
    );
  }
}

enum DayType { workday, weekend, holiday }

extension DayTypeLabel on DayType {
  String get label {
    switch (this) {
      case DayType.workday:
        return '工作日';
      case DayType.weekend:
        return '周末';
      case DayType.holiday:
        return '节假日';
    }
  }
}

/// 单条工时记录
class WorkRecord {
  final String id;
  final String date; // YYYY-MM-DD
  final String? inTime; // HH:MM
  final String? outTime; // HH:MM
  final int? breakMin;
  final int? otStartMin; // 单条可覆盖加班起点
  final DayType dayType;
  final String note;
  final bool auto; // 是否为自动上班生成的记录

  const WorkRecord({
    required this.id,
    required this.date,
    this.inTime,
    this.outTime,
    this.breakMin,
    this.otStartMin,
    this.dayType = DayType.workday,
    this.note = '',
    this.auto = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'in': inTime,
        'out': outTime,
        'breakMin': breakMin,
        'otStartMin': otStartMin,
        'dayType': dayType.name,
        'note': note,
        'auto': auto,
      };

  factory WorkRecord.fromJson(Map<String, dynamic> json) {
    DayType t = DayType.workday;
    final dt = json['dayType']?.toString();
    if (dt == 'weekend') t = DayType.weekend;
    if (dt == 'holiday') t = DayType.holiday;
    int? asInt(Object? v) =>
        v is num ? v.round() : (v != null ? int.tryParse('$v') : null);
    String? asTime(Object? v) {
      if (v == null) return null;
      final str = v.toString().trim();
      return str.isEmpty ? null : str;
    }
    return WorkRecord(
      id: json['id']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      inTime: asTime(json['in'] ?? json['inTime']),
      outTime: asTime(json['out'] ?? json['outTime']),
      breakMin: asInt(json['breakMin']),
      otStartMin: asInt(json['otStartMin']),
      dayType: t,
      note: json['note']?.toString() ?? '',
      auto: json['auto'] == true,
    );
  }
}

/// 单条记录计算结果
class RecordCalc {
  final int minutes; // 实际工时（扣休息后）
  final int spanMinutes; // 在岗时长（未扣休息）
  final bool overnight;
  final DayType type;
  final int normalMinutes; // 正常出勤分钟（工作日）
  final int otMinutes; // 加班分钟
  final double rate; // 时薪
  final double pay; // 加班费

  const RecordCalc({
    required this.minutes,
    required this.spanMinutes,
    required this.overnight,
    required this.type,
    required this.normalMinutes,
    required this.otMinutes,
    required this.rate,
    required this.pay,
  });

  double get hours => minutes / 60;
  double get otHours => otMinutes / 60;
  String get typeLabel => type.label;
}

class Totals {
  int days = 0;
  int minutes = 0;
  int otMinutes = 0;
  int workdayOtMinutes = 0;
  int weekendMinutes = 0;
  int holidayMinutes = 0;
  int workdayMinutes = 0;
  int leaveMinutes = 0; // 工作日缺勤分钟数
  double pay = 0;
  double workdayPay = 0;
  double weekendPay = 0;
  double holidayPay = 0;
  double leaveDeduction = 0; // 请假扣款

  double get otHours => otMinutes / 60;
  double get hours => minutes / 60;
}

class Summary {
  final String month;
  final PaySettings settings;
  final double rate;
  final double baseSalary;
  final double gross; // 底薪 + 加班费 - 请假扣款
  final DeductionBreakdown deduction;
  final Totals totals;
  final List<(WorkRecord, RecordCalc)> list;

  const Summary({
    required this.month,
    required this.settings,
    required this.rate,
    required this.baseSalary,
    required this.gross,
    required this.deduction,
    required this.totals,
    required this.list,
  });

  /// 含月度补贴的税前应发合计
  double get totalGross => deduction.grossTotal;

  /// 扣完东莞社保、公积金、个税及其他扣款后的预计到手实发
  double get netPay => deduction.netPay;
}

class Pay {
  static const DayType dayTypes = DayType.workday;

  static double round2(double v) => (v * 100).roundToDouble() / 100;

  /// "HH:MM" -> 分钟数，非法返回 null
  static int? toMinutes(String? hm) {
    if (hm == null) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hm.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final mi = int.parse(m.group(2)!);
    if (h > 24 || mi > 59 || (h == 24 && mi != 0)) return null;
    return h * 60 + mi;
  }

  static String pad2(int n) => n < 10 ? '0$n' : '$n';

  static String dateKey(DateTime? d) {
    d ??= DateTime.now();
    return '${d.year}-${pad2(d.month)}-${pad2(d.day)}';
  }

  static String monthKey(DateTime? d) {
    d ??= DateTime.now();
    return '${d.year}-${pad2(d.month)}';
  }

  /// 分钟 -> "9h30"
  static String durationText(int minutes) {
    final m = minutes < 0 ? 0 : minutes;
    final h = m ~/ 60;
    final mm = m % 60;
    return '${h}h${pad2(mm)}';
  }

  /// 金额格式化：¥1,234.56
  static String money(double v) {
    final neg = v < 0;
    final abs = v.abs();
    final fixed = abs.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    return (neg ? '-¥' : '¥') + buf.toString() + '.' + parts[1];
  }

  /// 时薪 = 加班基数 ÷ 月计薪天数 ÷ 日标准工时
  static double hourlyRate(PaySettings s) => s.otBase / s.monthDays / s.stdHours;

  /// 班次预设总时长（分钟）
  static int shiftDuration(PaySettings s) {
    final amIn = toMinutes(s.shiftAMIn);
    final amOut = toMinutes(s.shiftAMOut);
    final pmIn = toMinutes(s.shiftPMIn);
    final pmOut = toMinutes(s.shiftPMOut);
    int am = 0, pm = 0;
    if (amIn != null && amOut != null) {
      var a = amOut - amIn;
      if (a < 0) a += 1440;
      am = a > 0 ? a : 0;
    }
    if (pmIn != null && pmOut != null) {
      var p = pmOut - pmIn;
      if (p < 0) p += 1440;
      pm = p > 0 ? p : 0;
    }
    if (am > 0 || pm > 0) return am + pm;
    return (s.stdHours * 60).round();
  }

  /// 班次中午休息时长（分钟）= 下午班开始 - 上午班结束
  static int shiftBreakMinutes(PaySettings s) {
    final amOut = toMinutes(s.shiftAMOut);
    final pmIn = toMinutes(s.shiftPMIn);
    if (amOut == null || pmIn == null) return s.breakMin;
    var b = pmIn - amOut;
    if (b < 0) b += 1440;
    return b > 0 ? b : 0;
  }

  /// 按最小计费单位向下取整
  static int floorToUnit(int minutes, int unit) {
    final u = unit > 0 ? unit : 30;
    final m = minutes > 0 ? minutes : 0;
    return (m ~/ u) * u;
  }

  /// 推断某天的类型（调用方需注入节假日判断）
  static DayType inferDayType(String dateStr, DayType Function(String)? resolver) {
    if (resolver != null) return resolver(dateStr);
    final d = DateTime.tryParse(dateStr);
    if (d == null) return DayType.workday;
    final w = d.weekday; // 1=周一 .. 7=周日
    return (w == 6 || w == 7) ? DayType.weekend : DayType.workday;
  }

  /// 单条记录 -> 计算结果
  static RecordCalc calcRecord(
    WorkRecord rec,
    PaySettings settings, {
    DayType Function(String)? dayTypeResolver,
  }) {
    final rate = hourlyRate(settings);
    final inM = toMinutes(rec.inTime);
    final outM = toMinutes(rec.outTime);
    int span = 0;
    bool overnight = false;
    if (inM != null && outM != null) {
      span = outM - inM;
      if (span < 0) {
        span += 1440;
        overnight = true;
      }
    }

    int breakMin = rec.breakMin ?? settings.breakMin;
    if (breakMin < 0) breakMin = 0;
    final worked = (span - breakMin) > 0 ? (span - breakMin) : 0;

    // 类型优先级：显式指定 weekend/holiday > resolver（节假日表）> 星期几推断
    DayType type;
    if (rec.dayType == DayType.weekend || rec.dayType == DayType.holiday) {
      type = rec.dayType;
    } else if (dayTypeResolver != null) {
      type = dayTypeResolver(rec.date);
    } else {
      type = inferDayType(rec.date, null);
    }
    int normalMin = 0;
    int otMin = 0;
    double pay = 0;
    final otStart = rec.otStartMin ?? settings.otStartMin;

    if (type == DayType.workday) {
      final stdMin = shiftDuration(settings);
      normalMin = worked < stdMin ? worked : stdMin;
      var otSpan = outM != null ? (outM - otStart) : 0;
      if (otSpan < 0 && overnight) otSpan += 1440;
      if (otSpan < 0) otSpan = 0;
      otMin = floorToUnit(otSpan, settings.otUnitMin);
      pay = (otMin / 60) * settings.weekdayRate * rate;
    } else if (type == DayType.weekend) {
      otMin = floorToUnit(worked, settings.otUnitMin);
      pay = (otMin / 60) * settings.weekendRate * rate;
    } else {
      otMin = floorToUnit(worked, settings.otUnitMin);
      pay = (otMin / 60) * settings.holidayRate * rate;
    }

    return RecordCalc(
      minutes: worked,
      spanMinutes: span,
      overnight: overnight,
      type: type,
      normalMinutes: normalMin,
      otMinutes: otMin,
      rate: rate,
      pay: round2(pay),
    );
  }

  /// 月度汇总
  static Summary summarize(
    List<WorkRecord> records,
    String month,
    PaySettings settings, {
    DayType Function(String)? dayTypeResolver,
  }) {
    final totals = Totals();
    final list = <(WorkRecord, RecordCalc)>[];
    final stdMin = shiftDuration(settings);

    for (final rec in records) {
      if (!rec.date.startsWith(month)) continue;
      final c = calcRecord(rec, settings, dayTypeResolver: dayTypeResolver);
      if (c.minutes <= 0) continue;
      list.add((rec, c));
      totals.days += 1;
      totals.minutes += c.minutes;
      totals.otMinutes += c.otMinutes;
      totals.pay += c.pay;
      if (c.type == DayType.workday) {
        totals.workdayMinutes += c.minutes;
        totals.workdayOtMinutes += c.otMinutes;
        totals.workdayPay += c.pay;
        final leaveMin = (stdMin - c.normalMinutes) > 0 ? (stdMin - c.normalMinutes) : 0;
        if (leaveMin > 0) {
          totals.leaveMinutes += leaveMin;
          totals.leaveDeduction +=
              (leaveMin / 60) * settings.baseSalary / settings.monthDays / settings.stdHours;
        }
      }
      if (c.type == DayType.weekend) {
        totals.weekendMinutes += c.minutes;
        totals.weekendPay += c.pay;
      }
      if (c.type == DayType.holiday) {
        totals.holidayMinutes += c.minutes;
        totals.holidayPay += c.pay;
      }
    }

    list.sort((a, b) => b.$1.date.compareTo(a.$1.date));

    totals.pay = round2(totals.pay);
    totals.workdayPay = round2(totals.workdayPay);
    totals.weekendPay = round2(totals.weekendPay);
    totals.holidayPay = round2(totals.holidayPay);
    totals.leaveDeduction = round2(totals.leaveDeduction);

    final gross = round2(settings.baseSalary + totals.pay - totals.leaveDeduction);
    final deduction = DeductionCalculator.calculate(gross, settings.deduction);

    return Summary(
      month: month,
      settings: settings,
      rate: hourlyRate(settings),
      baseSalary: settings.baseSalary,
      gross: gross,
      deduction: deduction,
      totals: totals,
      list: list,
    );
  }
}
