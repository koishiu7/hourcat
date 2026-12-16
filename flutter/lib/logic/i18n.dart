/// EndShift v3.3 · Pure Single-Language Trilingual Dictionary (English default / 简体中文 / 繁體中文)
library;

import 'package:flutter/material.dart';
import 'pay.dart';
import 'calendar.dart';
import 'weather.dart';
import 'task.dart';

enum AppLang { en, zh, zhTw }

class S {
  final bool en;
  final AppLang lang;
  const S(this.en) : lang = en ? AppLang.en : AppLang.zh;
  const S.fromLang(this.lang) : en = lang == AppLang.en;
  bool get zh => lang == AppLang.zh;
  bool get tw => lang == AppLang.zhTw;

  String t(String enText, String zhText, String twText) {
    switch (lang) {
      case AppLang.en:
        return enText;
      case AppLang.zh:
        return zhText;
      case AppLang.zhTw:
        return twText;
    }
  }

  static S of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    if (locale == null) return const S.fromLang(AppLang.en);
    final lc = locale.languageCode.toLowerCase();
    if (lc == 'zh') {
      final cc = (locale.countryCode ?? '').toUpperCase();
      final sc = (locale.scriptCode ?? '').toLowerCase();
      if (cc == 'TW' || cc == 'HK' || cc == 'MO' || sc == 'hant') {
        return const S.fromLang(AppLang.zhTw);
      }
      return const S.fromLang(AppLang.zh);
    }
    return const S.fromLang(AppLang.en);
  }

  // Brand
  static const String appName = 'EndShift';

  // Bottom Navigation (pure single-language, no duplicate English subtitle)
  String get navClock => t('Clock', '打卡', '打卡');
  String get navWork => t('Work', '工时', '工時');
  String get navFinance => t('Finance', '财务', '財務');
  String get navLogs => t('Logs', '记录', '記錄');
  String get navStats => t('Stats', '统计', '統計');
  String get navSettings => t('Settings', '设置', '設定');

  // Common
  String get cancel => t('Cancel', '取消', '取消');
  String get save => t('Save', '保存', '儲存');
  String get delete => t('Delete', '删除', '刪除');
  String get edit => t('Edit', '修改', '修改');
  String get rest => t('Rest', '休息', '休息');
  String get today => t('Today', '今天', '今天');
  String get tomorrow => t('Tomorrow', '明天', '明天');
  String get thisMonth => t('Now', '回本月', '回本月');
  String get search => t('Search', '搜索', '搜尋');
  String get fetching => t('Updating', '获取中', '獲取中');
  String get close => t('Close', '关闭', '關閉');
  String get confirm => t('Confirm', '确认', '確認');

  String monthTitle(int year, int month) {
    if (en) {
      const mNames = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${mNames[month.clamp(1, 12)]} $year';
    }
    return '$year 年 $month 月';
  }

  String weekdayShort(int weekday) {
    const zhDays = ['一', '二', '三', '四', '五', '六', '日'];
    const enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final idx = (weekday - 1).clamp(0, 6);
    if (en) return enDays[idx];
    return tw ? '週${zhDays[idx]}' : '周${zhDays[idx]}';
  }

  List<String> get calendarWeekdays => en
      ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
      : const ['一', '二', '三', '四', '五', '六', '日'];

  String dayTypeLabel(DayType dt) {
    switch (dt) {
      case DayType.workday:
        return t('Workday', '工作日', '工作日');
      case DayType.weekend:
        return t('Weekend', '周末', '週末');
      case DayType.holiday:
        return t('Holiday', '节假日', '節假日');
    }
  }

  String taskCategoryLabel(TaskCategory cat) {
    switch (cat) {
      case TaskCategory.pickup:
        return t('Parcel', '取件', '取件');
      case TaskCategory.travel:
        return t('Travel', '出行', '出行');
      case TaskCategory.bill:
        return t('Bill', '缴费', '繳費');
      case TaskCategory.schedule:
        return t('Event', '日程', '日程');
      case TaskCategory.general:
        return t('Task', '待办', '待辦');
    }
  }

  String baseModeLabel(ContributionBaseMode m) {
    switch (m) {
      case ContributionBaseMode.dongguanMin:
        return t('DG Minimum', '东莞下限', '東莞下限');
      case ContributionBaseMode.actualSalary:
        return t('Auto Gross', '按应发', '按應發');
      case ContributionBaseMode.custom:
        return t('Custom', '自定义', '自訂');
    }
  }

  String baseModeDesc(ContributionBaseMode m) {
    switch (m) {
      case ContributionBaseMode.dongguanMin:
        return t(
          'Pension 5,521 · Medical 4,775 · Unemp/HF 2,300',
          '养老 5,521 · 医保 4,775 · 失业与公积金 2,300',
          '養老 5,521 · 醫保 4,775 · 失業與公積金 2,300',
        );
      case ContributionBaseMode.actualSalary:
        return t(
          'Clamped automatically to Dongguan 2026 floor & ceiling',
          '按当月税前应发自动在东莞 2026 上下限内裁剪',
          '按當月稅前應發自動在東莞 2026 上下限內裁剪',
        );
      case ContributionBaseMode.custom:
        return t(
          'Manually configure each contribution base',
          '手动指定养老、医保与公积金缴费基数',
          '手動指定養老、醫保與公積金繳費基數',
        );
    }
  }

  String medicalPlanLabel(DongguanMedicalPlan plan) {
    switch (plan) {
      case DongguanMedicalPlan.singlePool:
        return t('Basic Pool 0.5%', '单建统筹 0.5%', '單建統籌 0.5%');
      case DongguanMedicalPlan.combinedAccount:
        return t('Full Acct 2.0%', '统账结合 2.0%', '統帳結合 2.0%');
    }
  }

  String weatherDesc(int code) {
    if (en) {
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
    final zhName = weatherCodeName(code);
    if (zh) return zhName;
    return zhName
        .replaceAll('多云', '多雲')
        .replaceAll('阴', '陰')
        .replaceAll('雾', '霧')
        .replaceAll('冻', '凍')
        .replaceAll('阵', '陣')
        .replaceAll('强', '強');
  }

  String moonPhaseName(int idx) {
    const enM = [
      'New Moon', 'Waxing Crescent', 'First Quarter', 'Waxing Gibbous',
      'Full Moon', 'Waning Gibbous', 'Last Quarter', 'Waning Crescent',
    ];
    const zhM = ['新月', '娥眉月', '上弦月', '盈凸月', '满月', '亏凸月', '下弦月', '残月'];
    const twM = ['新月', '娥眉月', '上弦月', '盈凸月', '滿月', '虧凸月', '下弦月', '殘月'];
    final i = idx.clamp(0, 7);
    return t(enM[i], zhM[i], twM[i]);
  }

  String commuteTip(Weather w) {
    final rainProb = w.todayPrecipProb ?? 0;
    if (w.code >= 95) {
      return t('Thunderstorm alert — stay safe commuting.',
          '有雷阵雨，上下班注意避雨与雷电安全', '有雷陣雨，上下班注意避雨與雷電安全');
    }
    if ((w.code >= 51 && w.code <= 67) ||
        (w.code >= 80 && w.code <= 82) ||
        rainProb >= 55) {
      return t('Rain chance $rainProb% — bring an umbrella today.',
          '降水概率 $rainProb%，出门记得随身带伞', '降水機率 $rainProb%，出門記得隨身帶傘');
    }
    if (w.temp >= 33 || w.feels >= 35) {
      return t('High heat — stay hydrated and avoid direct sun.',
          '天气炎热，注意防晒补水，小心中暑', '天氣炎熱，注意防曬補水，小心中暑');
    }
    if (w.temp <= 12) {
      return t('Chilly outside — bring a windproof jacket.',
          '早晚偏凉，通勤记得加件防风外套', '早晚偏涼，通勤記得加件防風外套');
    }
    if ((w.wind ?? 0) >= 28) {
      return t('Strong gusts — be careful commuting.',
          '阵风较大，骑行或步行通勤注意安全', '陣風較大，騎行或步行通勤注意安全');
    }
    if (w.code == 45 || w.code == 48) {
      return t('Low visibility fog — take care on the road.',
          '有雾能见度偏低，通勤路上注意慢行', '有霧能見度偏低，通勤路上注意慢行');
    }
    return t('Clear commuting weather — have a smooth shift.',
        '天气舒爽，祝今天顺顺利利、准点收工', '天氣舒爽，祝今天順順利利、準點收工');
  }

  String calendarDesc(String dateStr) {
    if (!en && !tw) return CalendarData.detailDescription(dateStr);
    if (CalendarData.isStatutoryTriplePay(dateStr)) {
      return t(
        '${CalendarData.nameOf(dateStr)} · Statutory Holiday (×3 OT)',
        '${CalendarData.nameOf(dateStr)} · 法定节假日（×3 加班）',
        '${CalendarData.nameOf(dateStr)} · 法定節假日（×3 加班）',
      );
    }
    if (CalendarData.isHoliday(dateStr)) {
      return t(
        '${CalendarData.nameOf(dateStr)} · Public Holiday Break',
        '${CalendarData.nameOf(dateStr)} · 公共假期休息',
        '${CalendarData.nameOf(dateStr)} · 公共假期休息',
      );
    }
    if (CalendarData.isWorkday(dateStr)) {
      return t(
        '${CalendarData.nameOf(dateStr)} · Adjusted Makeup Workday',
        '${CalendarData.nameOf(dateStr)} · 调休补班工作日',
        '${CalendarData.nameOf(dateStr)} · 調休補班工作日',
      );
    }
    final d = DateTime.tryParse(dateStr);
    if (d != null && (d.weekday == 6 || d.weekday == 7)) {
      return t('Weekend (×2 OT)', '周末（×2 加班）', '週末（×2 加班）');
    }
    return t('Regular Workday (×1.5 OT after OT start)',
        '普通工作日（加班起点后 ×1.5）', '普通工作日（加班起點後 ×1.5）');
  }

  // Home status (concise, pure single-language)
  String get statusRest => t('Rest Day', '休息日', '休息日');
  String get statusStandby => t('Standby', '待打卡', '待打卡');
  String get statusWorking => t('On Duty', '上班中', '上班中');
  String get statusOvertime => t('Overtime', '加班中', '加班中');
  String get statusDone => t('Off Duty', '已收工', '已收工');

  String heroStatusRest() => t('Rest day scheduled', '今日设为休息日', '今日設為休息日');
  String heroStatusStandby(String inTime) =>
      t('Shift starts $inTime', '班次 $inTime 开始', '班次 $inTime 開始');
  String heroStatusWorking(String inTime) =>
      t('On duty · Active', '上班中 · 计时中', '上班中 · 計時中');
  String heroStatusOvertime(String inTime, String ot) =>
      t('Overtime +$ot', '加班中 +$ot', '加班中 +$ot');
  String heroStatusDone(String inTime, String outTime) =>
      t('Shift complete', '今日已结算', '今日已結算');

  String get todayHours => t('Today Hours', '今日累计工时', '今日累計工時');
  String get todayOtPay => t('Today OT Pay', '今日加班收益', '今日加班收益');
  String get monthNetEst => t('Est. Net Pay', '本月预计到手', '本月預計到手');
  String get monthGrossEst => t('Est. Gross Pay', '本月预估应发', '本月預估應發');
  String get includesDgTax => t('Incl. Tax & Fund', '已含五险一金与个税', '已含五險一金與個稅');
  String get tapForBreakdown => t('Tap for breakdown', '点击查看薪资明细', '點擊查看薪資明細');
  String get monthOverview => t('Monthly Overview', '本月概览', '本月概覽');
  String get attendanceDays => t('Days', '出勤天数', '出勤天數');
  String get totalOt => t('Total OT', '加班合计', '加班合計');
  String get otHourlyRate => t('OT Rate', '加班时薪', '加班時薪');
  String get btnClockOut => t('Clock Out', '下班打卡收工', '下班打卡收工');
  String get btnClockIn => t('Clock In Now', '开始上班打卡', '開始上班打卡');
  String get btnDoneToday => t('Shift Complete', '今日已结算', '今日已結算');
  String get btnCancelRest => t('Resting · Tap to Resume', '今日休息 · 点此取消', '今日休息 · 點此取消');
  String get confirmClockOutTitle => t('Clock Out Now?', '确认下班收工？', '確認下班收工？');
  String get confirmClockOutBtn => t('Confirm', '确认收工', '確認收工');
  String get waitABit => t('Not Yet', '再等等', '再等等');
  String get punchSpan => t('Shift Span', '打卡区间', '打卡區間');
  String get validOt => t('Valid OT', '有效加班', '有效加班');
  String get aphorismTitle => t('Aphorism', '哲人名言', '哲人名言');
  String get tapNextQuote => t('Next', '换一句', '換一句');

  // Tasks & SMS Sync
  String get todayTasksTitle => t('Today\'s Tasks', '今日待办', '今日待辦');
  String get segTasks => t('Tasks', '待办', '待辦');
  String get btnAddTask => t('Add Task', '新建待办', '新增待辦');
  String get btnSyncSms => t('Sync SMS', '读取短信', '讀取簡訊');
  String get btnPasteSms => t('Paste SMS', '粘贴短信', '貼上簡訊');
  String get expandCalendar => t('Expand', '放大日历', '放大日曆');
  String get emptyTasksTitle => t('No Tasks Scheduled', '暂无待办事项', '暫無待辦事項');
  String get emptyTasksSub => t(
      'Add daily tasks manually or extract parcel codes, tickets, and reminders from local SMS.',
      '可手动添加今日待办，或读取本机短信自动提取取件码、车票与日程提醒。',
      '可手動新增今日待辦，或讀取本機簡訊自動提取取件碼、車票與日程提醒。');

  // Weather System (pure single-language)
  String get weatherSystemTitle => t('Weather', '气象详情', '氣象詳情');
  String get weatherFeels => t('Feels like', '体感', '體感');
  String get weatherDeltaT => t('Range', '温差', '溫差');
  String get weatherHourly => t('24-Hour Forecast', '24 小时逐时预报', '24 小時逐時預報');
  String get weather7Day => t('7-Day Forecast', '7 日趋势预报', '7 日趨勢預報');
  String get weatherHumidity => t('Humidity', '湿度', '濕度');
  String get weatherDewPoint => t('Dew Point', '露点', '露點');
  String get weatherVisibility => t('Visibility', '能见度', '能見度');
  String get weatherPressure => t('Pressure', '气压', '氣壓');
  String get weatherWind => t('Wind', '风速风向', '風速風向');
  String get weatherAstronomy => t('Sun & Moon', '日出日落与月相', '日出日落與月相');
  String get weatherSunrise => t('Sunrise', '日出', '日出');
  String get weatherSunset => t('Sunset', '日落', '日落');
  String get weatherDaylight => t('Daylight', '昼长', '晝長');
  String get weatherMoonPhase => t('Moon Phase', '月相', '月相');
  String get weatherTapDetail => t('Tap any card for details', '点击卡片查看详情', '點擊卡片查看詳情');

  // Records & Expense Ledger
  String get logsTitle => t('Shift Logs', '工时记录', '工時記錄');
  String get segShiftLogs => t('Shifts', '工时', '工時');
  String get segExpenses => t('Expenses', '开支', '開支');
  String get btnAddLog => t('Add', '补记', '補記');
  String get btnAddExpense => t('Add', '记一笔', '記一筆');
  String get btnImportCsv => t('Import CSV', '导入账单', '匯入帳單');
  String get btnDemoDedup => t('Demo Dedup', '测试去重', '測試去重');
  String get stripDays => t('Days', '出勤', '出勤');
  String get stripHours => t('Hours', '总工时', '總工時');
  String get stripOt => t('OT', '加班', '加班');
  String get stripOtPay => t('OT Pay', '加班费', '加班費');
  String get expIncome => t('Est. Income', '预计实发', '預計實發');
  String get expSpent => t('Net Spent', '净开支', '淨開支');
  String get expNetSave => t('Net Saved', '本月结余', '本月結餘');
  String get emptyLogsTitle => t('No Shift Logs This Month', '本月还没有工时记录', '本月還沒有工時記錄');
  String get emptyLogsSub => t(
      'Auto-clock starts on workdays, or tap below to backfill.',
      '工作日到点会自动开始计时，也可随时手动补记',
      '工作日到點會自動開始計時，也可隨時手動補記');
  String get emptyExpTitle => t('No Expenses Logged Yet', '暂无开支记录', '暫無開支記錄');
  String get emptyExpSub => t(
      'Import WeChat / Alipay / UnionPay / Douyin / Taobao CSV with automatic cross-platform dedup & refund offsetting.',
      '支持导入微信、支付宝、云闪付、抖音、淘宝账单 CSV，自动跨平台去重与退款冲销。',
      '支援匯入微信、支付寶、雲閃付、抖音、淘寶帳單 CSV，自動跨平台去重與退款沖銷。');
  String get btnBackfillOne => t('Backfill a Shift', '补记一笔', '補記一筆');
  String get autoTag => t('Auto', '自动', '自動');
  String get normalLabel => t('Normal', '正常', '正常');
  String get ongoingLabel => t('Active', '计时中', '計時中');

  // Record Editor Sheet
  String get sheetAddTitle => t('Backfill Shift', '补记工时', '補記工時');
  String get sheetEditTitle => t('Edit Shift Log', '修改工时记录', '修改工時記錄');
  String get fieldDate => t('Date', '日期', '日期');
  String get fieldClockIn => t('Clock In', '上班时间', '上班時間');
  String get fieldClockOut => t('Clock Out (blank = active)', '下班时间（留空为进行中）', '下班時間（留空為進行中）');
  String get fieldBreak => t('Break (min)', '休息（分钟）', '休息（分鐘）');
  String get fieldOtStart => t('OT Start', '加班起点', '加班起點');
  String get fieldNote => t('Note', '备注', '備註');
  String get fieldNoteHint => t('e.g. Rush order, leave 2h', '例如：加急出货、调休、请假 2 小时', '例如：加急出貨、調休、請假 2 小時');
  String get chipStandardShift => t('Standard Shift', '套用标准班次', '套用標準班次');
  String get chipOt21 => t('OT till 21:00', '加班到 21:00', '加班到 21:00');
  String get chipClearOut => t('Active (Clear Out)', '清空下班', '清空下班');
  String get fieldType => t('Day Type', '日期类型', '日期類型');
  String get btnSaveRecord => t('Save Record', '保存记录', '儲存記錄');
  String get errInvalidDate => t('Invalid date format (use YYYY-MM-DD)', '日期格式无效，请使用 YYYY-MM-DD', '日期格式無效，請使用 YYYY-MM-DD');
  String get errInvalidTime => t('Invalid 24H time (use HH:MM, e.g. 07:50)', '时间格式无效，请使用 24 小时制（如 07:50）', '時間格式無效，請使用 24 小時制（如 07:50）');
  String savedToast(String date) => t('Saved shift log for $date', '已保存 $date 工时记录', '已儲存 $date 工時記錄');

  // Stats Page (pure single-language, zero //)
  String get statsTitle => t('Payroll & Stats', '薪资与统计', '薪資與統計');
  String get dgDeductShortcut => t('Tax & Fund', '扣款设置', '扣款設定');
  String get netPayHero => t('Est. Take-Home Net Pay', '本月预计到手实发', '本月預計到手實發');
  String get grossPayHero => t('Est. Pre-Tax Gross Pay', '本月预估税前应发', '本月預估稅前應發');
  String get grossBadge => t('Pre-Tax', '税前应发', '稅前應發');
  String get baseSalaryRow => t('Base Salary (Full Month)', '底薪（全月）', '底薪（全月）');
  String get weekdayOtRow => t('Weekday OT', '平日加班', '平日加班');
  String get weekendOtRow => t('Weekend OT', '周末加班', '週末加班');
  String get holidayOtRow => t('Holiday OT', '节假日', '節假日');
  String get allowanceRow => t('Monthly Allowance', '月度固定补贴', '月度固定補貼');
  String get leaveDeductRow => t('Leave Deduction', '请假扣款', '請假扣款');
  String get grossSubtotal => t('Gross Subtotal', '应发小计', '應發小計');
  String get dgDeductTitle => t('Social, Fund & Income Tax', '五险一金与个税', '五險一金與個稅');
  String get pensionLabel => t('Pension 8%', '养老保险 8%', '養老保險 8%');
  String get medicalLabel => t('Medical', '医疗保险', '醫療保險');
  String get unempLabel => t('Unemployment 0.2%', '失业保险 0.2%', '失業保險 0.2%');
  String get housingFundLabel => t('Housing Fund', '住房公积金', '住房公積金');
  String get incomeTaxLabel => t('Income Tax', '个人所得税', '個人所得稅');
  String get otherDeductLabel => t('Other Deductions', '其他扣款', '其他扣款');
  String get otherDeductSub => t('Dorm utilities / canteen', '水电 / 食堂等固定扣款', '水電 / 食堂等固定扣款');
  String get netPayTotal => t('Est. Take-Home Net', '预计到手实发', '預計到手實發');
  String get hoursDistTitle => t('Hours Breakdown', '工时分布', '工時分佈');
  String get totalHoursLabel => t('Total Hours', '总工时', '總工時');
  String get weekendHoursLabel => t('Weekend', '周末工时', '週末工時');
  String get dailyChartTitle => t('Daily Hours', '每日工时', '每日工時');
  String get dailyChartRef => t('Dashed = 8h std', '虚线 = 8 小时基准', '虛線 = 8 小時基準');
  String get calendarTitle => t('Calendar & Tasks', '日历与待办', '日曆與待辦');
  String get calendarHint => t('Tap day to view', '点击日期查看', '點擊日期查看');
  String get weatherTitle => t('Commute Weather', '通勤天气', '通勤天氣');
  String get cityPickerTitle => t('Select Weather City', '切换天气城市', '切換天氣城市');
  String get citySearchHint => t('Search city (e.g. Shenzhen, Tokyo)', '搜索任意城市或区县（如：常平、苏州）', '搜尋任意城市或區縣（如：常平、蘇州）');
  String get dgTownsSection => t('Dongguan Towns', '东莞常用镇街', '東莞常用鎮街');
  String get majorCitiesSection => t('Major Cities', '珠三角与全国城市', '珠三角與全國城市');

  // Settings Page
  String get settingsTitle => t('Preferences', '参数设置', '參數設定');
  String get appearanceTitle => t('Appearance & Language', '外观与语言', '外觀與語言');
  String get languageLabel => t('Language', '应用语言', '應用語言');
  String get themeLabel => t('Visual Mode', '视觉主题', '視覺主題');
  String get themeStandard => t('Standard', '日间标准', '日間標準');
  String get themeNightshift => t('Nightshift', '夜班模式', '夜班模式');
  String get themeRedline => t('Redline', '临界红', '臨界紅');
  String get mascotLabel => t('Perlica Hero Art', '首页佩丽卡立绘', '首頁佩麗卡立繪');
  String get mascotSub => t('Disable for minimal instrument-only dashboard', '关闭后切换为极简纯仪表模式', '關閉後切換為極簡純儀表模式');
  String get salaryCardTitle => t('Salary Parameters', '薪资参数', '薪資參數');
  String get shiftCardTitle => t('Shift Preset', '班次预设', '班次預設');
  String get otCardTitle => t('Overtime Rules', '加班规则', '加班規則');
  String get webDavTitle => t('WebDAV Cloud Sync', 'WebDAV 云同步', 'WebDAV 雲同步');
  String get webDavSub => t('Compatible with v3.1+ backups', '兼容 v3.1 及后续版本备份', '相容 v3.1 及後續版本備份');
  String get backupAboutTitle => t('Backup & About', '数据备份与关于', '資料備份與關於');
  String get btnExport => t('Export JSON', '导出备份', '匯出備份');
  String get btnImport => t('Import JSON', '导入恢复', '匯入還原');
  String get btnClearAll => t('Clear All Shift Logs', '清空全部工时记录', '清空全部工時記錄');
}
