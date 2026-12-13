/// 工时娘 · 农历 / 节气计算（纯 Dart，无 UI 依赖）
/// 基于经典查表算法，覆盖 1900–2100 年。
/// v2.1 修复：21 世纪 24 节气常数偏移问题、腊月小月（29 天）除夕识别问题，并新增干支生肖全称。
library;

class LunarDate {
  final int year;
  final int month; // 1-12
  final int day; // 1-30
  final bool isLeap;
  const LunarDate(this.year, this.month, this.day, this.isLeap);
}

class LunarText {
  final String text; // 农历日期文本（初一显示月份，其余显示初几/廿几）
  final String festival; // 节日名（农历节日、节气或公历节日）
  final String term; // 节气名
  final LunarDate lunar;
  final String fullDate; // 如 "丙午(马)年 冬月初四"

  const LunarText(
    this.text,
    this.festival,
    this.term,
    this.lunar, {
    this.fullDate = '',
  });

  /// 日历格优先展示标签：节日/节气 > 农历日
  String get displayLabel => festival.isNotEmpty ? festival : text;
}

class Lunar {
  static const List<int> _lunarInfo = [
    0x04bd8, 0x04ae0, 0x0a570, 0x054d5, 0x0d260, 0x0d950, 0x16554, 0x056a0, 0x09ad0, 0x055d2,
    0x04ae0, 0x0a5b6, 0x0a4d0, 0x0d250, 0x1d255, 0x0b540, 0x0d6a0, 0x0ada2, 0x095b0, 0x14977,
    0x04970, 0x0a4b0, 0x0b4b5, 0x06a50, 0x06d40, 0x1ab54, 0x02b60, 0x09570, 0x052f2, 0x04970,
    0x06566, 0x0d4a0, 0x0ea50, 0x06e95, 0x05ad0, 0x02b60, 0x186e3, 0x092e0, 0x1c8d7, 0x0c950,
    0x0d4a0, 0x1d8a6, 0x0b550, 0x056a0, 0x1a5b4, 0x025d0, 0x092d0, 0x0d2b2, 0x0a950, 0x0b557,
    0x06ca0, 0x0b550, 0x15355, 0x04da0, 0x0a5d0, 0x14573, 0x052d0, 0x0a9a8, 0x0e950, 0x06aa0,
    0x0aea6, 0x0ab50, 0x04b60, 0x0aae4, 0x0a570, 0x05260, 0x0f263, 0x0d950, 0x05b57, 0x056a0,
    0x096d0, 0x04dd5, 0x04ad0, 0x0a4d0, 0x0d4d4, 0x0d250, 0x0d558, 0x0b540, 0x0b5a0, 0x195a6,
    0x095b0, 0x049b0, 0x0a974, 0x0a4b0, 0x0b27a, 0x06a50, 0x06d40, 0x0af46, 0x0ab60, 0x09570,
    0x04af5, 0x04970, 0x064b0, 0x074a3, 0x0ea50, 0x06b58, 0x055c0, 0x0ab60, 0x096d5, 0x092e0,
    0x0c960, 0x0d954, 0x0d4a0, 0x0da50, 0x07552, 0x056a0, 0x0abb7, 0x025d0, 0x092d0, 0x0cab5,
    0x0a950, 0x0b4a0, 0x0baa4, 0x0ad50, 0x055d9, 0x04ba0, 0x0a5b0, 0x15176, 0x052b0, 0x0a930,
    0x07954, 0x06aa0, 0x0ad50, 0x05b52, 0x04b60, 0x0a6e6, 0x0a4e0, 0x0d260, 0x0ea65, 0x0d530,
    0x05aa0, 0x076a3, 0x096d0, 0x04bd7, 0x04ad0, 0x0a4d0, 0x1d0b6, 0x0d250, 0x0d520, 0x0dd45,
    0x0b5a0, 0x056d0, 0x055b2, 0x049b0, 0x0a577, 0x0a4b0, 0x0aa50, 0x1b255, 0x06d20, 0x0ada0,
    0x14b63, 0x09370, 0x049f8, 0x04970, 0x064b0, 0x168a6, 0x0ea50, 0x06b20, 0x1a6c4, 0x0aae0,
    0x0a2e0, 0x0d2e3, 0x0c960, 0x0d557, 0x0d4a0, 0x0da50, 0x05d55, 0x056a0, 0x0a6d0, 0x055d4,
    0x052d0, 0x0a9b8, 0x0a950, 0x0b4a0, 0x0b6a6, 0x0ad50, 0x055a0, 0x0aba4, 0x0a5b0, 0x052b0,
    0x0b273, 0x06930, 0x07337, 0x06aa0, 0x0ad50, 0x14b55, 0x04b60, 0x0a570, 0x054e4, 0x0d160,
    0x0e968, 0x0d520, 0x0daa0, 0x16aa6, 0x056d0, 0x04ae0, 0x0a9d4, 0x0a2d0, 0x0d150, 0x0f252,
    0x0d520,
  ];

  static const List<String> _gan = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
  static const List<String> _zhi = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
  static const List<String> _zodiac = ['鼠', '牛', '虎', '兔', '龙', '蛇', '马', '羊', '猴', '鸡', '狗', '猪'];

  static const List<String> _monthCn = [
    '', '正', '二', '三', '四', '五', '六', '七', '八', '九', '十', '冬', '腊'
  ];
  static const List<String> _dayCn = [
    '', '初一', '初二', '初三', '初四', '初五', '初六', '初七', '初八', '初九', '初十',
    '十一', '十二', '十三', '十四', '十五', '十六', '十七', '十八', '十九', '二十',
    '廿一', '廿二', '廿三', '廿四', '廿五', '廿六', '廿七', '廿八', '廿九', '三十'
  ];

  static const List<String> _solarTerm = [
    '小寒', '大寒', '立春', '雨水', '惊蛰', '春分', '清明', '谷雨',
    '立夏', '小满', '芒种', '夏至', '小暑', '大暑', '立秋', '处暑',
    '白露', '秋分', '寒露', '霜降', '立冬', '小雪', '大雪', '冬至'
  ];

  /// 20 世纪（1900–1999）寿星公式 C 值
  static const List<List<double>> _termInfo20 = [
    [1, 6.11], [1, 20.84], [2, 4.6295], [2, 19.4599],
    [3, 6.3826], [3, 21.4155], [4, 5.59], [4, 20.888],
    [5, 6.318], [5, 21.86], [6, 6.5], [6, 22.2],
    [7, 7.928], [7, 23.65], [8, 8.35], [8, 23.95],
    [9, 8.44], [9, 23.822], [10, 9.098], [10, 24.218],
    [11, 8.218], [11, 23.08], [12, 7.9], [12, 22.6],
  ];

  /// 21 世纪（2000–2099）寿星公式 C 值
  static const List<List<double>> _termInfo21 = [
    [1, 5.4055], [1, 20.12], [2, 3.87], [2, 18.73],
    [3, 5.63], [3, 20.646], [4, 4.81], [4, 20.1],
    [5, 5.52], [5, 21.04], [6, 5.678], [6, 21.37],
    [7, 7.108], [7, 22.83], [8, 7.5], [8, 23.13],
    [9, 7.646], [9, 23.042], [10, 8.318], [10, 23.438],
    [11, 7.438], [11, 22.36], [12, 7.18], [12, 21.94],
  ];

  static const Map<String, String> _lunarFestivals = {
    '1-1': '春节', '1-15': '元宵', '2-2': '龙抬头', '5-5': '端午',
    '7-7': '七夕', '7-15': '中元', '8-15': '中秋', '9-9': '重阳',
    '12-8': '腊八', '12-23': '小年',
  };

  static const Map<String, String> _solarFestivals = {
    '1-1': '元旦', '2-14': '情人节', '3-8': '妇女节', '3-12': '植树节',
    '4-1': '愚人节', '5-1': '劳动节', '5-4': '青年节', '6-1': '儿童节',
    '8-1': '建军节', '9-10': '教师节', '10-1': '国庆节', '12-24': '平安夜', '12-25': '圣诞节',
  };

  static bool _isLeapYear(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

  static int _leapMonth(int year) => _lunarInfo[year - 1900] & 0xf;

  static int _leapDays(int year) {
    if (_leapMonth(year) == 0) return 0;
    return (_lunarInfo[year - 1900] & 0x10000) != 0 ? 30 : 29;
  }

  static int _monthDays(int year, int month) {
    return (_lunarInfo[year - 1900] & (0x10000 >> month)) != 0 ? 30 : 29;
  }

  static int _lunarYearDays(int year) {
    var sum = 348;
    final info = _lunarInfo[year - 1900];
    for (var i = 0x8000; i > 0x8; i >>= 1) {
      if ((info & i) != 0) sum++;
    }
    return sum + _leapDays(year);
  }

  /// 农历年份干支与生肖，如 "丙午(马)年"
  static String ganZhiYear(int lunarYear) {
    final idx = (lunarYear - 4) % 60;
    final g = _gan[idx % 10];
    final z = _zhi[idx % 12];
    final animal = _zodiac[idx % 12];
    return '$g$z($animal)年';
  }

  /// 公历某日期距 1900-01-01 的天数
  static int _solarDayOffset(int year, int month, int day) {
    const mDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    var days = day - 1;
    for (var y = 1900; y < year; y++) {
      days += 365 + (_isLeapYear(y) ? 1 : 0);
    }
    for (var m = 1; m < month; m++) {
      days += mDays[m - 1];
      if (m == 2 && _isLeapYear(year)) days += 1;
    }
    return days;
  }

  /// 公历日期 -> 农历
  static LunarDate solarToLunar(int year, int month, int day) {
    var offset = _solarDayOffset(year, month, day) - _solarDayOffset(1900, 1, 31);
    var lunarYear = 1900;
    var daysOfYear = _lunarYearDays(lunarYear);
    while (offset >= daysOfYear) {
      offset -= daysOfYear;
      lunarYear++;
      daysOfYear = _lunarYearDays(lunarYear);
    }
    var lunarMonth = 1;
    var isLeapMonth = false;
    final lunarLeap = _leapMonth(lunarYear);
    var daysOfMonth = _monthDays(lunarYear, lunarMonth);
    while (offset >= daysOfMonth) {
      offset -= daysOfMonth;
      if (lunarLeap != 0 && lunarMonth == lunarLeap && !isLeapMonth) {
        isLeapMonth = true;
        daysOfMonth = _leapDays(lunarYear);
      } else {
        isLeapMonth = false;
        lunarMonth++;
        daysOfMonth = _monthDays(lunarYear, lunarMonth);
      }
    }
    return LunarDate(lunarYear, lunarMonth, offset + 1, isLeapMonth);
  }

  /// 某年 24 节气（返回 [month, day] 列表）
  static List<List<int>> solarTermsOfYear(int year) {
    final is21st = year >= 2000;
    final table = is21st ? _termInfo21 : _termInfo20;
    final y = is21st ? (year - 2000) : (year - 1900);
    final terms = <List<int>>[];
    for (var i = 0; i < table.length; i++) {
      final month = table[i][0].toInt();
      final c = table[i][1];
      // 1、2 月节气在闰日之前，按 (y - 1) 折算闰年数
      final leapAdjust = (month <= 2) ? ((y - 1) / 4).floor() : (y / 4).floor();
      final day = (y * 0.2422 + c).floor() - leapAdjust;
      terms.add([month, day]);
    }
    return terms;
  }

  /// 判断某公历日期是否为节气
  static String solarTermOf(int year, int month, int day) {
    final terms = solarTermsOfYear(year);
    for (var i = 0; i < terms.length; i++) {
      if (terms[i][0] == month && terms[i][1] == day) return _solarTerm[i];
    }
    return '';
  }

  /// 获取某天完整农历信息
  static LunarText lunarText(int year, int month, int day) {
    final l = solarToLunar(year, month, day);
    final monthStr = (l.isLeap ? '闰' : '') + _monthCn[l.month] + '月';
    final text = l.day == 1 ? monthStr : _dayCn[l.day];
    final fullDate = '${ganZhiYear(l.year)} $monthStr${_dayCn[l.day]}';

    var festival = '';
    if (!l.isLeap) {
      // 动态识别除夕（兼容腊月大月 30 天与小月 29 天）
      if (l.month == 12 && l.day == _monthDays(l.year, 12)) {
        festival = '除夕';
      } else {
        final lk = '${l.month}-${l.day}';
        if (_lunarFestivals.containsKey(lk)) festival = _lunarFestivals[lk]!;
      }
    }
    final term = solarTermOf(year, month, day);
    if (festival.isEmpty && term.isNotEmpty) {
      festival = term;
    }
    if (festival.isEmpty) {
      final sk = '$month-$day';
      if (_solarFestivals.containsKey(sk)) festival = _solarFestivals[sk]!;
    }
    return LunarText(text, festival, term, l, fullDate: fullDate);
  }
}
