/* ============================================================
   工时喵 · 薪资计算核心（纯函数，无 DOM 依赖）
   规则：
   - 时薪 = 加班基数 ÷ 月计薪天数 ÷ 日标准工时（加班基数 = 东莞最低工资 2300）
   - 正常班次 8 小时按底薪算（底薪 5000 = 2300 基本 + 2700 绩效；缺勤按时数精确扣）
   - 平日加班：从「加班起点」起，每满 30 分钟计一次有效加班 ×1.5
   - 周末：全部工时 ×2（同样按 30 分钟取整）
   - 节假日：全部工时 ×3（一般不加）
   ============================================================ */
(function (global) {
  'use strict';

  var DEFAULTS = {
    baseSalary: 5000,   // 底薪（元/月）= 2300 基本 + 2700 绩效
    otBase: 2300,       // 加班基数（元/月，东莞最低工资标准）
    monthDays: 21.75,   // 月计薪天数
    stdHours: 8,        // 日标准工时（班次模式下的兜底值）
    weekdayRate: 1.5,   // 平日加班倍数
    weekendRate: 2,     // 周末加班倍数
    holidayRate: 3,     // 法定节假日倍数
    breakMin: 60,       // 默认休息时长（分钟）
    otStartMin: 18 * 60, // 加班起点（分钟，默认 18:00）
    otUnitMin: 30,      // 加班最小计费单位（分钟，不足一个单位不计）
    // 班次预设：标准班次（上午 + 下午），超出班次总时长即算加班
    shiftAMIn: '07:50',
    shiftAMOut: '11:50',
    shiftPMIn: '13:20',
    shiftPMOut: '17:20'
  };

  var DAY_TYPES = ['workday', 'weekend', 'holiday'];
  var DAY_TYPE_LABEL = { workday: '工作日', weekend: '周末', holiday: '节假日' };

  function num(v, fallback) {
    var n = typeof v === 'number' ? v : parseFloat(v);
    return isFinite(n) ? n : fallback;
  }

  function round2(v) {
    return Math.round((v + Number.EPSILON) * 100) / 100;
  }

  /* 规范化设置，坏数据回落到默认值 */
  function normalizeSettings(input) {
    var src = input || {};
    var s = {
      baseSalary: num(src.baseSalary, DEFAULTS.baseSalary),
      otBase: num(src.otBase, DEFAULTS.otBase),
      monthDays: num(src.monthDays, DEFAULTS.monthDays),
      stdHours: num(src.stdHours, DEFAULTS.stdHours),
      weekdayRate: num(src.weekdayRate, DEFAULTS.weekdayRate),
      weekendRate: num(src.weekendRate, DEFAULTS.weekendRate),
      holidayRate: num(src.holidayRate, DEFAULTS.holidayRate),
      breakMin: num(src.breakMin, DEFAULTS.breakMin),
      otStartMin: num(src.otStartMin, DEFAULTS.otStartMin),
      otUnitMin: num(src.otUnitMin, DEFAULTS.otUnitMin),
      shiftAMIn: toMinutes(src.shiftAMIn) !== null ? src.shiftAMIn : DEFAULTS.shiftAMIn,
      shiftAMOut: toMinutes(src.shiftAMOut) !== null ? src.shiftAMOut : DEFAULTS.shiftAMOut,
      shiftPMIn: toMinutes(src.shiftPMIn) !== null ? src.shiftPMIn : DEFAULTS.shiftPMIn,
      shiftPMOut: toMinutes(src.shiftPMOut) !== null ? src.shiftPMOut : DEFAULTS.shiftPMOut
    };
    if (!(s.monthDays > 0)) s.monthDays = DEFAULTS.monthDays;
    if (!(s.stdHours > 0)) s.stdHours = DEFAULTS.stdHours;
    if (!(s.breakMin >= 0)) s.breakMin = 0;
    if (!(s.otUnitMin > 0)) s.otUnitMin = DEFAULTS.otUnitMin;
    if (s.otStartMin < 0) s.otStartMin = 0;
    if (s.baseSalary < 0) s.baseSalary = 0;
    if (s.otBase < 0) s.otBase = 0;
    return s;
  }

  /* 小时工资：2300 / 21.75 / 8 = 13.2183... */
  function hourlyRate(settings) {
    var s = normalizeSettings(settings);
    return s.otBase / s.monthDays / s.stdHours;
  }

  /* 班次预设总时长（分钟）：上午段 + 下午段。
     若班次时间非法（如未配置），回退到 stdHours * 60。 */
  function shiftDuration(settings) {
    var s = normalizeSettings(settings);
    var amIn = toMinutes(s.shiftAMIn), amOut = toMinutes(s.shiftAMOut);
    var pmIn = toMinutes(s.shiftPMIn), pmOut = toMinutes(s.shiftPMOut);
    var am = 0, pm = 0;
    if (amIn !== null && amOut !== null) {
      var a = amOut - amIn;
      if (a < 0) a += 1440;
      am = Math.max(0, a);
    }
    if (pmIn !== null && pmOut !== null) {
      var p = pmOut - pmIn;
      if (p < 0) p += 1440;
      pm = Math.max(0, p);
    }
    if (am > 0 || pm > 0) return am + pm;
    return Math.round(s.stdHours * 60);
  }

  /* 班次预设的中午休息时长（分钟）= 下午班开始 - 上午班结束。
     用于「套用班次」时自动填休息时长。 */
  function shiftBreakMinutes(settings) {
    var s = normalizeSettings(settings);
    var amOut = toMinutes(s.shiftAMOut), pmIn = toMinutes(s.shiftPMIn);
    if (amOut === null || pmIn === null) return s.breakMin;
    var b = pmIn - amOut;
    if (b < 0) b += 1440;
    return Math.max(0, b);
  }

  /* "HH:MM" -> 分钟数，非法返回 null */
  function toMinutes(hm) {
    if (typeof hm !== 'string') return null;
    var m = /^(\d{1,2}):(\d{2})$/.exec(hm.trim());
    if (!m) return null;
    var h = parseInt(m[1], 10);
    var mi = parseInt(m[2], 10);
    if (h > 24 || mi > 59 || h === 24 && mi !== 0) return null;
    return h * 60 + mi;
  }

  /* 分钟 -> "9h30" */
  function durationText(minutes) {
    var m = Math.max(0, Math.round(num(minutes, 0)));
    var h = Math.floor(m / 60);
    var mm = m % 60;
    return h + 'h' + (mm < 10 ? '0' + mm : mm);
  }

  function pad2(n) { return n < 10 ? '0' + n : '' + n; }

  function dateKey(d) {
    d = d || new Date();
    return d.getFullYear() + '-' + pad2(d.getMonth() + 1) + '-' + pad2(d.getDate());
  }

  function monthKey(d) {
    d = d || new Date();
    return d.getFullYear() + '-' + pad2(d.getMonth() + 1);
  }

  function weekdayIndex(dateStr) {
    var d = new Date(dateStr + 'T00:00:00');
    return isNaN(d.getTime()) ? -1 : d.getDay();
  }

  function inferDayType(dateStr) {
    // 优先用法定节假日表（节假日 ×3 / 调休补班按工作日），否则按星期几
    if (global.Calendar && global.Calendar.typeOf) {
      return global.Calendar.typeOf(dateStr);
    }
    var w = weekdayIndex(dateStr);
    return (w === 0 || w === 6) ? 'weekend' : 'workday';
  }

  /* 按最小计费单位向下取整（不足一个单位不计） */
  function floorToUnit(minutes, unit) {
    var u = num(unit, DEFAULTS.otUnitMin);
    if (!(u > 0)) u = DEFAULTS.otUnitMin;
    return Math.floor(Math.max(0, minutes) / u) * u;
  }

  /* 单条记录 -> 工时 / 类型 / 加班费 */
  function calcRecord(rec, settings) {
    var s = normalizeSettings(settings);
    var rate = hourlyRate(s);
    var inM = toMinutes(rec && rec.in);
    var outM = toMinutes(rec && rec.out);
    var span = 0;
    var overnight = false;

    if (inM !== null && outM !== null) {
      span = outM - inM;
      if (span < 0) { span += 1440; overnight = true; }
    }

    var breakMin = num(rec && rec.breakMin, s.breakMin);
    if (breakMin < 0) breakMin = 0;
    var worked = Math.max(0, span - breakMin);

    var type = DAY_TYPES.indexOf(rec && rec.dayType) >= 0 ? rec.dayType : inferDayType(rec && rec.date);
    var normalMin = 0;
    var otMin = 0;
    var pay = 0;
    var otStart = num(rec && rec.otStartMin, s.otStartMin);

    if (type === 'workday') {
      var stdMin = shiftDuration(s);
      // 正常出勤：8 小时班次内（不足 8 小时部分记为请假，由 summarize 扣底薪）
      normalMin = Math.min(worked, stdMin);
      // 加班：从「加班起点」起算，每满 otUnitMin 分钟计一次
      // 加班起点取「设置的加班起点」与「实际下班时间」中的较晚者？不，规则是：
      // 加班 = 下班时间 - 加班起点（18:00），且只算加班起点之后的部分
      var otSpan = outM !== null ? (outM - otStart) : 0;
      if (otSpan < 0 && overnight) otSpan += 1440;
      // 跨夜加班：若下班早于加班起点（如次日凌晨），按跨天补偿
      if (otSpan < 0) otSpan = 0;
      otMin = floorToUnit(otSpan, s.otUnitMin);
      pay = (otMin / 60) * s.weekdayRate * rate;
    } else if (type === 'weekend') {
      // 周末：全部工时 ×2，同样按 30 分钟取整
      otMin = floorToUnit(worked, s.otUnitMin);
      pay = (otMin / 60) * s.weekendRate * rate;
    } else {
      // 节假日：全部工时 ×3，同样按 30 分钟取整
      otMin = floorToUnit(worked, s.otUnitMin);
      pay = (otMin / 60) * s.holidayRate * rate;
    }

    return {
      minutes: worked,
      hours: worked / 60,
      spanMinutes: span,
      overnight: overnight,
      type: type,
      typeLabel: DAY_TYPE_LABEL[type],
      normalMinutes: normalMin,
      otMinutes: otMin,
      otHours: otMin / 60,
      rate: rate,
      pay: round2(pay)
    };
  }

  function emptyTotals() {
    return {
      days: 0,
      minutes: 0,
      otMinutes: 0,
      workdayOtMinutes: 0,
      weekendMinutes: 0,
      holidayMinutes: 0,
      workdayMinutes: 0,
      leaveMinutes: 0,   // 工作日缺勤分钟数（不足 8h 部分）
      pay: 0,
      workdayPay: 0,
      weekendPay: 0,
      holidayPay: 0,
      leaveDeduction: 0  // 请假扣款
    };
  }

  /* 月度汇总 */
  function summarize(records, month, settings) {
    var s = normalizeSettings(settings);
    var totals = emptyTotals();
    var list = [];
    var stdMin = shiftDuration(s);

    (records || []).forEach(function (rec) {
      if (!rec || typeof rec.date !== 'string' || rec.date.slice(0, 7) !== month) return;
      var c = calcRecord(rec, s);
      if (c.minutes <= 0) return;
      list.push({ rec: rec, calc: c });
      totals.days += 1;
      totals.minutes += c.minutes;
      totals.otMinutes += c.otMinutes;
      totals.pay += c.pay;
      if (c.type === 'workday') {
        totals.workdayMinutes += c.minutes;
        totals.workdayOtMinutes += c.otMinutes;
        totals.workdayPay += c.pay;
        // 请假：工作日不足标准班时的部分，按时数精确扣底薪
        var leaveMin = Math.max(0, stdMin - c.normalMinutes);
        if (leaveMin > 0) {
          totals.leaveMinutes += leaveMin;
          totals.leaveDeduction += (leaveMin / 60) * s.baseSalary / s.monthDays / s.stdHours;
        }
      }
      if (c.type === 'weekend') { totals.weekendMinutes += c.minutes; totals.weekendPay += c.pay; }
      if (c.type === 'holiday') { totals.holidayMinutes += c.minutes; totals.holidayPay += c.pay; }
    });

    list.sort(function (a, b) { return a.rec.date < b.rec.date ? 1 : -1; });

    totals.pay = round2(totals.pay);
    totals.workdayPay = round2(totals.workdayPay);
    totals.weekendPay = round2(totals.weekendPay);
    totals.holidayPay = round2(totals.holidayPay);
    totals.leaveDeduction = round2(totals.leaveDeduction);
    totals.otHours = totals.otMinutes / 60;
    totals.hours = totals.minutes / 60;

    return {
      month: month,
      settings: s,
      rate: hourlyRate(s),
      baseSalary: s.baseSalary,
      gross: round2(s.baseSalary + totals.pay - totals.leaveDeduction),
      totals: totals,
      list: list
    };
  }

  function money(v) {
    var n = num(v, 0);
    var fixed = Math.abs(n).toFixed(2);
    var parts = fixed.split('.');
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ',');
    return (n < 0 ? '-¥' : '¥') + parts.join('.');
  }

  var api = {
    DEFAULTS: DEFAULTS,
    DAY_TYPES: DAY_TYPES,
    DAY_TYPE_LABEL: DAY_TYPE_LABEL,
    normalizeSettings: normalizeSettings,
    hourlyRate: hourlyRate,
    shiftDuration: shiftDuration,
    shiftBreakMinutes: shiftBreakMinutes,
    toMinutes: toMinutes,
    durationText: durationText,
    floorToUnit: floorToUnit,
    dateKey: dateKey,
    monthKey: monthKey,
    pad2: pad2,
    inferDayType: inferDayType,
    calcRecord: calcRecord,
    summarize: summarize,
    money: money,
    round2: round2
  };

  global.Pay = api;
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
})(typeof window !== 'undefined' ? window : globalThis);
