/// EndShift · 双语国际化字典（简体中文 / English）
library;

import 'package:flutter/material.dart';
import 'pay.dart';
import 'calendar.dart';
import 'weather.dart';

class S {
  final bool en;
  const S(this.en);

  static S of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'zh';
    return S(code.toLowerCase().startsWith('en'));
  }

  // 品牌
  static const String appName = 'EndShift';

  // 底部导航
  String get navClock => en ? 'Clock' : '打卡';
  String get navLogs => en ? 'Logs' : '记录';
  String get navStats => en ? 'Stats' : '统计';
  String get navSettings => en ? 'Settings' : '设置';

  // 通用
  String get cancel => en ? 'Cancel' : '取消';
  String get save => en ? 'Save' : '保存';
  String get delete => en ? 'Delete' : '删除';
  String get edit => en ? 'Edit' : '修改';
  String get rest => en ? 'Rest' : '休息';
  String get today => en ? 'Today' : '今天';
  String get tomorrow => en ? 'Tmrw' : '明天';
  String get thisMonth => en ? 'Now' : '回本月';
  String get search => en ? 'Go' : '搜索';
  String get fetching => en ? 'Syncing' : '获取中';

  String monthTitle(int year, int month) {
    if (!en) return '$year 年 $month 月';
    const mNames = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${mNames[month.clamp(1, 12)]} $year';
  }

  String weekdayShort(int weekday) {
    const zh = ['一', '二', '三', '四', '五', '六', '日'];
    const e = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final idx = (weekday - 1).clamp(0, 6);
    return en ? e[idx] : '周${zh[idx]}';
  }

  List<String> get calendarWeekdays =>
      en ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S'] : const ['一', '二', '三', '四', '五', '六', '日'];

  String dayTypeLabel(DayType t) {
    if (!en) return t.label;
    switch (t) {
      case DayType.workday:
        return 'Workday';
      case DayType.weekend:
        return 'Weekend';
      case DayType.holiday:
        return 'Holiday';
    }
  }

  String baseModeLabel(ContributionBaseMode m) {
    if (!en) return m.label;
    switch (m) {
      case ContributionBaseMode.dongguanMin:
        return 'DG Minimum';
      case ContributionBaseMode.actualSalary:
        return 'Auto by Gross';
      case ContributionBaseMode.custom:
        return 'Custom Base';
    }
  }

  String baseModeDesc(ContributionBaseMode m) {
    if (!en) return m.description;
    switch (m) {
      case ContributionBaseMode.dongguanMin:
        return 'Pension 5,521 · Medical 4,775 · Unemp/HF 2,300';
      case ContributionBaseMode.actualSalary:
        return 'Clamped automatically to Dongguan 2026 floor & ceiling';
      case ContributionBaseMode.custom:
        return 'Manually configure each contribution base';
    }
  }

  String medicalPlanLabel(DongguanMedicalPlan plan) {
    if (!en) return plan.label;
    switch (plan) {
      case DongguanMedicalPlan.singlePool:
        return 'Basic Pool 0.5%';
      case DongguanMedicalPlan.combinedAccount:
        return 'Full Account 2.0%';
    }
  }

  String weatherDesc(int code) {
    if (!en) return weatherCodeName(code);
    if (code == 0) return 'Clear';
    if (code == 1) return 'Mostly Clear';
    if (code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Overcast';
    if (code == 45 || code == 48) return 'Fog';
    if (code >= 51 && code <= 57) return 'Drizzle';
    if (code >= 61 && code <= 67) return 'Rain';
    if (code >= 71 && code <= 77) return 'Snow';
    if (code >= 80 && code <= 82) return 'Showers';
    if (code >= 85 && code <= 86) return 'Snow Showers';
    if (code >= 95) return 'Thunderstorm';
    return 'Cloudy';
  }

  String commuteTip(Weather w) {
    if (!en) return w.commuteTip;
    final rainProb = w.todayPrecipProb ?? 0;
    if (w.code >= 95) return 'Thunderstorm alert — stay safe commuting.';
    if ((w.code >= 51 && w.code <= 67) ||
        (w.code >= 80 && w.code <= 82) ||
        rainProb >= 55) {
      return 'Rain chance $rainProb% — bring an umbrella today.';
    }
    if (w.temp >= 33 || w.feels >= 35) {
      return 'High heat — stay hydrated and avoid direct sun.';
    }
    if (w.temp <= 12) return 'Chilly outside — bring a windproof jacket.';
    if ((w.wind ?? 0) >= 28) return 'Strong gusts — be careful commuting.';
    if (w.code == 45 || w.code == 48) return 'Low visibility fog — take care on the road.';
    return 'Clear commuting weather — have a smooth shift.';
  }

  String calendarDesc(String dateStr) {
    if (!en) return CalendarData.detailDescription(dateStr);
    if (CalendarData.isStatutoryTriplePay(dateStr)) {
      return '${CalendarData.nameOf(dateStr)} · Statutory Holiday (×3 OT)';
    }
    if (CalendarData.isHoliday(dateStr)) {
      return '${CalendarData.nameOf(dateStr)} · Public Holiday Break';
    }
    if (CalendarData.isWorkday(dateStr)) {
      return '${CalendarData.nameOf(dateStr)} · Adjusted Makeup Workday';
    }
    final d = DateTime.tryParse(dateStr);
    if (d != null && (d.weekday == 6 || d.weekday == 7)) {
      return 'Weekend (×2 OT)';
    }
    return 'Regular Workday (×1.5 OT after OT start)';
  }

  // 首页
  String get statusRest => en ? '● Resting' : '● 休息中';
  String get statusStandby => en ? '○ Standby' : '○ 待上班';
  String get statusWorking => en ? '● On Duty' : '● 上班中';
  String get statusOvertime => en ? '● Overtime' : '● 加班中';
  String get statusDone => en ? '✓ Off Duty' : '✓ 已收工';

  String get todayHours => en ? 'Worked' : '今日工时';
  String get todayOtPay => en ? 'Today OT Pay' : '今日加班费';
  String get monthNetEst => en ? 'Est. Net Pay' : '本月预计到手';
  String get monthGrossEst => en ? 'Est. Gross Pay' : '本月预估应发';
  String get includesDgTax => en ? 'Incl. DG Tax & Fund' : '已含东莞五险一金与个税';
  String get tapForBreakdown => en ? 'Tap for breakdown' : '点击查看薪资明细';
  String get monthOverview => en ? 'Monthly Overview' : '本月概览';
  String get attendanceDays => en ? 'Days' : '出勤天数';
  String get totalOt => en ? 'Total OT' : '加班合计';
  String get otHourlyRate => en ? 'OT Rate' : '加班时薪';
  String get btnClockOut => en ? 'Clock Out' : '下班打卡收工';
  String get btnClockIn => en ? 'Clock In Now' : '开始上班打卡';
  String get btnDoneToday => en ? 'Shift Complete' : '今天已收工';
  String get btnCancelRest => en ? 'Resting · Tap to Resume' : '今天已休息 · 点此取消';
  String get confirmClockOutTitle => en ? 'Clock Out Now?' : '确认下班收工？';
  String get confirmClockOutBtn => en ? 'Confirm' : '确认收工';
  String get waitABit => en ? 'Not Yet' : '再等等';
  String get punchSpan => en ? 'Shift Span (24H)' : '打卡区间（24H）';
  String get validOt => en ? 'Valid OT' : '有效加班';

  // 记录页
  String get logsTitle => en ? 'Shift Logs' : '工时记录';
  String get btnAddLog => en ? 'Add' : '补记';
  String get stripDays => en ? 'Days' : '出勤';
  String get stripHours => en ? 'Hours' : '总工时';
  String get stripOt => en ? 'OT' : '加班';
  String get stripOtPay => en ? 'OT Pay' : '加班费';
  String get emptyLogsTitle => en ? 'No Shift Logs This Month' : '本月还没有工时记录';
  String get emptyLogsSub =>
      en ? 'Auto-clock starts on workdays, or tap below to backfill.' : '工作日到点会自动开始计时，也可随时手动补记';
  String get btnBackfillOne => en ? 'Backfill a Shift' : '补记一笔';
  String get autoTag => en ? 'Auto' : '自动';
  String get normalLabel => en ? 'Normal' : '正常';
  String get ongoingLabel => en ? 'On Duty' : '计时中';

  // 补记弹层
  String get sheetAddTitle => en ? 'Backfill Shift (24H)' : '补记工时（24H）';
  String get sheetEditTitle => en ? 'Edit Shift Log' : '修改工时记录';
  String get fieldDate => en ? 'Date (YYYY-MM-DD)' : '日期';
  String get fieldClockIn => en ? 'Clock In (24H)' : '上班（24H）';
  String get fieldClockOut => en ? 'Clock Out (24H)' : '下班（留空=进行中）';
  String get fieldBreak => en ? 'Break (min)' : '休息（分钟）';
  String get fieldOtStart => en ? 'OT Start (24H)' : '加班起点（24H）';
  String get fieldNote => en ? 'Note' : '备注';
  String get fieldNoteHint => en ? 'e.g. Rush order, leave 2h' : '例如：加急出货、调休、请假 2 小时';
  String get chipStandardShift => en ? 'Standard Shift' : '套用标准班次';
  String get chipOt21 => en ? 'OT till 21:00' : '加班到 21:00';
  String get chipClearOut => en ? 'Ongoing (Clear Out)' : '清空下班(进行中)';
  String get fieldType => en ? 'Day Type' : '日期类型';
  String get btnSaveRecord => en ? 'Save Record' : '保存记录';
  String get errInvalidDate => en ? 'Invalid date format (use YYYY-MM-DD)' : '日期格式无效，请使用 YYYY-MM-DD';
  String get errInvalidTime => en ? 'Invalid 24H time (use HH:MM, e.g. 07:50)' : '时间格式无效，请使用 24H 格式（如 07:50）';
  String savedToast(String date) => en ? 'Saved shift log for $date' : '已保存 $date 工时记录';

  // 统计页
  String get statsTitle => en ? 'Payroll & Stats' : '薪资与统计';
  String get dgDeductShortcut => en ? 'DG Tax Rules' : '东莞扣款设置';
  String get netPayHero => en ? 'NET PAY // Est. Take-Home' : 'NET PAY // 本月预计到手实发';
  String get grossPayHero => en ? 'GROSS PAY // Est. Pre-Tax' : 'GROSS PAY // 本月预估税前应发';
  String get grossBadge => en ? 'Pre-Tax' : '税前应发';
  String get baseSalaryRow => en ? 'Base Salary (Full Month)' : '底薪（全月）';
  String get weekdayOtRow => en ? 'Weekday OT' : '平日加班';
  String get weekendOtRow => en ? 'Weekend OT' : '周末加班';
  String get holidayOtRow => en ? 'Holiday OT' : '节假日';
  String get allowanceRow => en ? 'Monthly Allowance' : '月度固定补贴';
  String get leaveDeductRow => en ? 'Leave Deduction' : '请假扣款';
  String get grossSubtotal => en ? 'Gross Subtotal' : '应发小计';
  String get dgDeductTitle => en ? 'Dongguan Social, Fund & Tax' : '东莞五险一金与个税';
  String get pensionLabel => en ? 'Pension 8%' : '养老保险 8%';
  String get medicalLabel => en ? 'Medical' : '医疗保险';
  String get unempLabel => en ? 'Unemployment 0.2%' : '失业保险 0.2%';
  String get housingFundLabel => en ? 'Housing Fund' : '住房公积金';
  String get incomeTaxLabel => en ? 'Income Tax (IIT)' : '个人所得税';
  String get otherDeductLabel => en ? 'Other Deductions' : '其他扣款';
  String get otherDeductSub => en ? 'Dorm utilities / canteen' : '水电 / 食堂等固定扣款';
  String get netPayTotal => en ? 'Est. Take-Home Net' : '预计到手实发';
  String get hoursDistTitle => en ? 'Hours Breakdown' : '工时分布';
  String get totalHoursLabel => en ? 'Total Hours' : '总工时';
  String get weekendHoursLabel => en ? 'Weekend' : '周末工时';
  String get dailyChartTitle => en ? 'Daily Hours' : '每日工时';
  String get dailyChartRef => en ? 'Dashed = 8h std' : '虚线 = 8h 基准';
  String get calendarTitle => en ? 'Lunar Calendar' : '农历月历';
  String get calendarHint => en ? 'Tap day to view/log' : '点按日期查看/补记';
  String get weatherTitle => en ? 'Commute Weather' : '通勤天气';
  String get cityPickerTitle => en ? 'Select Weather City' : '切换天气城市';
  String get citySearchHint => en ? 'Search city (e.g. Shenzhen, Tokyo)' : '搜索任意城市或区县（如：常平、顺德、苏州）';
  String get dgTownsSection => en ? 'Dongguan Towns' : '东莞常用镇街';
  String get majorCitiesSection => en ? 'Major Cities' : '珠三角与全国城市';

  // 设置页
  String get settingsTitle => en ? 'Preferences' : '参数设置';
  String get appearanceTitle => en ? 'Appearance & Language' : '外观、语言与立绘';
  String get languageLabel => en ? 'Language / 语言' : '应用语言 / Language';
  String get langAuto => en ? 'System' : '跟随系统';
  String get themeLabel => en ? 'Theme' : '主题模式';
  String get themeAuto => en ? 'System' : '跟随系统';
  String get themeLight => en ? 'Sky Light' : '浅色晴空';
  String get themeDark => en ? 'Night Dark' : '深色夜航';
  String get mascotLabel => en ? 'Home Visual' : '首页立绘风格';
  String get mascotEndfield => en ? 'Endfield Art' : '终末地立绘';
  String get mascotMinimal => en ? 'Minimal HUD' : '极简纯仪表';
  String get mascotClassic => en ? 'Classic Seaside' : '经典海边';
  String get salaryCardTitle => en ? 'Salary Parameters' : '薪资参数';
  String get shiftCardTitle => en ? 'Shift Preset (24H)' : '班次预设（24H）';
  String get otCardTitle => en ? 'Overtime Rules (24H)' : '加班规则（24H）';
  String get backupAboutTitle => en ? 'Backup & About' : '数据备份与关于';
  String get btnExport => en ? 'Export JSON' : '导出备份';
  String get btnImport => en ? 'Import JSON' : '导入恢复';
  String get btnClearAll => en ? 'Clear All Shift Logs' : '清空全部工时记录';
}
