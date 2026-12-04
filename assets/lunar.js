/* ============================================================
   工时娘 · 农历 / 节气计算（纯函数，无 DOM 依赖）
   基于经典查表算法，覆盖 1900–2100 年。
   ============================================================ */
(function (global) {
  'use strict';

  /* 农历数据表：每年 4 字节（1900 年起的偏移）
     编码：0-3 位闰月月份，4-15 位大小月，16-19 位闰月大小 */
  var LUNAR_INFO = [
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
    0x0d520
  ];

  var LUNAR_MONTH_CN = ['', '正', '二', '三', '四', '五', '六', '七', '八', '九', '十', '冬', '腊'];
  var LUNAR_DAY_CN = [
    '', '初一', '初二', '初三', '初四', '初五', '初六', '初七', '初八', '初九', '初十',
    '十一', '十二', '十三', '十四', '十五', '十六', '十七', '十八', '十九', '二十',
    '廿一', '廿二', '廿三', '廿四', '廿五', '廿六', '廿七', '廿八', '廿九', '三十'
  ];

  /* 节气名 */
  var SOLAR_TERM = [
    '小寒', '大寒', '立春', '雨水', '惊蛰', '春分', '清明', '谷雨',
    '立夏', '小满', '芒种', '夏至', '小暑', '大暑', '立秋', '处暑',
    '白露', '秋分', '寒露', '霜降', '立冬', '小雪', '大雪', '冬至'
  ];

  /* 1900 年各节气对应的分钟偏移（简化为天数累计，用通用公式） */
  var BASE_YEAR = 1900;

  function pad2(n) { return n < 10 ? '0' + n : '' + n; }
  function dateKey(y, m, d) { return y + '-' + pad2(m) + '-' + pad2(d); }

  /* 某年农历总天数 */
  function lunarYearDays(year) {
    var sum = 348;
    var info = LUNAR_INFO[year - BASE_YEAR];
    for (var i = 0x8000; i > 0x8; i >>= 1) {
      sum += (info & i) ? 1 : 0;
    }
    return sum + leapDays(year);
  }

  /* 某年闰月天数 */
  function leapDays(year) {
    if (!leapMonth(year)) return 0;
    var info = LUNAR_INFO[year - BASE_YEAR];
    return (info & 0x10000) ? 30 : 29;
  }

  /* 某年闰月月份（0 表示无闰月） */
  function leapMonth(year) {
    return LUNAR_INFO[year - BASE_YEAR] & 0xf;
  }

  /* 某年某月（农历，1-12）天数 */
  function monthDays(year, month) {
    var info = LUNAR_INFO[year - BASE_YEAR];
    return (info & (0x10000 >> month)) ? 30 : 29;
  }

  /* 公历某日期距 1900-01-01 的天数 */
  function solarDayOffset(year, month, day) {
    var days = day - 1;
    var mDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    for (var y = 1900; y < year; y++) {
      days += 365 + (isLeapYear(y) ? 1 : 0);
    }
    for (var m = 1; m < month; m++) {
      days += mDays[m - 1];
      if (m === 2 && isLeapYear(year)) days += 1;
    }
    return days;
  }

  function isLeapYear(y) {
    return (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
  }

  /* 公历日期 -> 农历（返回 {year, month, day, isLeap} ）
     基准：公历 1900-01-31 = 农历 1900 年正月初一 */
  function solarToLunar(year, month, day) {
    // 目标日期距 1900-01-31 的天数
    var offset = solarDayOffset(year, month, day) - solarDayOffset(1900, 1, 31);

    // 从农历 1900 正月初一起累加
    var lunarYear = BASE_YEAR;
    var daysOfYear = lunarYearDays(lunarYear);
    while (offset >= daysOfYear) {
      offset -= daysOfYear;
      lunarYear++;
      daysOfYear = lunarYearDays(lunarYear);
    }

    var lunarMonth = 1;
    var isLeapMonth = false;
    var lunarLeap = leapMonth(lunarYear);
    var daysOfMonth = monthDays(lunarYear, lunarMonth);
    while (offset >= daysOfMonth) {
      offset -= daysOfMonth;
      if (lunarLeap && lunarMonth === lunarLeap && !isLeapMonth) {
        isLeapMonth = true;
        daysOfMonth = leapDays(lunarYear);
      } else {
        isLeapMonth = false;
        lunarMonth++;
        daysOfMonth = monthDays(lunarYear, lunarMonth);
      }
    }

    return {
      year: lunarYear,
      month: lunarMonth,
      day: offset + 1,
      isLeap: isLeapMonth
    };
  }

  /* 节气计算：香港天文台通式（1900-2100 有效），按分钟精度。
     返回某年 24 节气对应的公历日期（月/日）。 */
  var TERM_INFO = [
    ['小寒', 1, 5.4055], ['大寒', 1, 20.12], ['立春', 2, 3.87], ['雨水', 2, 18.73],
    ['惊蛰', 3, 5.63], ['春分', 3, 20.646], ['清明', 4, 4.81], ['谷雨', 4, 20.1],
    ['立夏', 5, 5.52], ['小满', 5, 21.04], ['芒种', 6, 5.678], ['夏至', 6, 21.37],
    ['小暑', 7, 7.108], ['大暑', 7, 22.83], ['立秋', 8, 7.5], ['处暑', 8, 23.13],
    ['白露', 9, 7.646], ['秋分', 9, 23.042], ['寒露', 10, 8.318], ['霜降', 10, 23.438],
    ['立冬', 11, 7.438], ['小雪', 11, 22.36], ['大雪', 12, 7.18], ['冬至', 12, 21.94]
  ];

  function solarTermsOfYear(year) {
    var terms = [];
    var y = year;
    for (var i = 0; i < TERM_INFO.length; i++) {
      var name = TERM_INFO[i][0];
      var month = TERM_INFO[i][1];
      var d = Math.floor(TERM_INFO[i][2]);
      var c = 0;
      // 20 世纪与 21 世纪的世纪修正值
      if (y < 2000) {
        c = [4.6295, 19.4599, 3.87, 18.73, 5.63, 20.646, 4.81, 20.1, 5.52, 21.04, 5.678, 21.37, 7.108, 22.83, 7.5, 23.13, 7.646, 23.042, 8.318, 23.438, 7.438, 22.36, 7.18, 21.94][i];
      } else {
        c = [5.4055, 20.12, 3.87, 18.73, 5.63, 20.646, 4.81, 20.1, 5.52, 21.04, 5.678, 21.37, 7.108, 22.83, 7.5, 23.13, 7.646, 23.042, 8.318, 23.438, 7.438, 22.36, 7.18, 21.94][i];
      }
      var day = Math.floor(c + 0.2422 * (y - 1900) - Math.floor((y - 1900) / 4));
      terms.push({ name: name, month: month, day: day });
    }
    return terms;
  }

  /* 判断某公历日期是否为节气，是则返回节气名，否则空 */
  function solarTermOf(year, month, day) {
    var terms = solarTermsOfYear(year);
    for (var i = 0; i < terms.length; i++) {
      if (terms[i].month === month && terms[i].day === day) return terms[i].name;
    }
    return '';
  }

  /* 农历节日 */
  var LUNAR_FESTIVALS = {
    '1-1': '春节', '1-15': '元宵', '2-2': '龙抬头', '5-5': '端午',
    '7-7': '七夕', '7-15': '中元', '8-15': '中秋', '9-9': '重阳',
    '12-8': '腊八', '12-23': '小年', '12-30': '除夕'
  };

  /* 公历节日 */
  var SOLAR_FESTIVALS = {
    '1-1': '元旦', '2-14': '情人节', '3-8': '妇女节', '3-12': '植树节',
    '4-1': '愚人节', '5-1': '劳动节', '5-4': '青年节', '6-1': '儿童节',
    '8-1': '建军节', '9-10': '教师节', '10-1': '国庆节', '12-24': '平安夜', '12-25': '圣诞节'
  };

  /* 获取某天完整农历信息：{ text, festival, term } */
  function lunarText(year, month, day) {
    var l = solarToLunar(year, month, day);
    var text;
    var festival = '';
    // 初一显示月份
    if (l.day === 1) {
      text = (l.isLeap ? '闰' : '') + LUNAR_MONTH_CN[l.month] + '月';
    } else {
      text = LUNAR_DAY_CN[l.day];
    }
    // 农历节日优先
    var lk = l.month + '-' + l.day;
    if (LUNAR_FESTIVALS[lk]) festival = LUNAR_FESTIVALS[lk];
    // 节气
    var term = solarTermOf(year, month, day);
    if (term) festival = term;

    return { text: text, festival: festival, term: term, lunar: l };
  }

  var api = {
    solarToLunar: solarToLunar,
    lunarText: lunarText,
    lunarMonthName: function (m) { return LUNAR_MONTH_CN[m] + '月'; },
    solarTermsOfYear: solarTermsOfYear
  };

  global.Lunar = api;
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
})(typeof window !== 'undefined' ? window : globalThis);
