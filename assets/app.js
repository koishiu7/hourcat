/* ============================================================
   工时喵 · 交互逻辑
   ============================================================ */
(function () {
  'use strict';

  var Pay = window.Pay;
  var Pixel = window.Pixel;
  var KEY = 'hourcat.v1';
  var WD = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

  var ICONS = {
    clock: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><rect x="2" y="2" width="16" height="16"/><path d="M10 5.5V10l3.5 2"/></svg>',
    list: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><path d="M7 5h10M7 10h10M7 15h7"/><rect x="2.5" y="3.5" width="2" height="2" fill="currentColor" stroke="none"/><rect x="2.5" y="8.5" width="2" height="2" fill="currentColor" stroke="none"/><rect x="2.5" y="13.5" width="2" height="2" fill="currentColor" stroke="none"/></svg>',
    chart: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><path d="M2 18h16M4 18V11M9 18V5M14 18v-5M18 18V8"/></svg>',
    gear: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><rect x="6" y="6" width="8" height="8"/><path d="M10 2v2M10 16v2M2 10h2M16 10h2M4.4 4.4 5.8 5.8M14.2 14.2l1.4 1.4M15.6 4.4l-1.4 1.4M5.8 14.2l-1.4 1.4"/></svg>',
    left: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><path d="M12 3 5 10l7 7"/></svg>',
    right: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><path d="M8 3l7 7-7 7"/></svg>',
    x: '<svg class="ic" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="square"><path d="M4 4l12 12M16 4L4 16"/></svg>'
  };

  var el = function (id) { return document.getElementById(id); };
  var state = null;
  var editingId = null;

  /* ---------------- 存取 ---------------- */
  function uid() {
    return Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
  }

  function sanitizeRecords(list) {
    if (!Array.isArray(list)) return [];
    return list.filter(function (r) {
      return r && typeof r === 'object' && typeof r.date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(r.date);
    }).map(function (r) {
      return {
        id: r.id || uid(),
        date: r.date,
        in: typeof r.in === 'string' ? r.in : '',
        out: typeof r.out === 'string' ? r.out : '',
        breakMin: isFinite(parseInt(r.breakMin, 10)) ? Math.max(0, parseInt(r.breakMin, 10)) : undefined,
        dayType: ['workday', 'weekend', 'holiday'].indexOf(r.dayType) >= 0 ? r.dayType : 'auto',
        note: typeof r.note === 'string' ? r.note.slice(0, 40) : ''
      };
    });
  }

  function load() {
    state = {
      settings: Pay.normalizeSettings(Pay.DEFAULTS),
      records: [],
      month: Pay.monthKey()
    };
    try {
      var raw = localStorage.getItem(KEY);
      if (raw) {
        var data = JSON.parse(raw);
        if (data && typeof data === 'object') {
          state.settings = Pay.normalizeSettings(data.settings);
          state.records = sanitizeRecords(data.records);
          if (typeof data.month === 'string' && /^\d{4}-\d{2}$/.test(data.month)) state.month = data.month;
        }
      }
    } catch (e) { /* 私密模式 / 数据损坏，按空数据启动 */ }
  }

  function save() {
    try {
      localStorage.setItem(KEY, JSON.stringify({
        settings: state.settings,
        records: state.records,
        month: state.month
      }));
    } catch (e) { toast('保存失败：浏览器存储不可用'); }
  }

  /* ---------------- 小工具 ---------------- */
  function hhmm(date) {
    return Pay.pad2(date.getHours()) + ':' + Pay.pad2(date.getMinutes());
  }

  function dateLabel(dateStr) {
    var d = new Date(dateStr + 'T00:00:00');
    return (d.getMonth() + 1) + '月' + d.getDate() + '日 ' + WD[d.getDay()];
  }

  function monthLabel(ym) {
    var p = ym.split('-');
    return p[0] + '年' + parseInt(p[1], 10) + '月';
  }

  function shiftMonth(ym, delta) {
    var p = ym.split('-');
    var d = new Date(parseInt(p[0], 10), parseInt(p[1], 10) - 1 + delta, 1);
    return Pay.monthKey(d);
  }

  function daysInMonth(ym) {
    var p = ym.split('-');
    return new Date(parseInt(p[0], 10), parseInt(p[1], 10), 0).getDate();
  }

  function byDateDesc(a, b) { return a.date < b.date ? 1 : a.date > b.date ? -1 : 0; }

  function findRecord(dateStr) {
    for (var i = 0; i < state.records.length; i++) {
      if (state.records[i].date === dateStr) return state.records[i];
    }
    return null;
  }

  function calcLive(rec, settings) {
    if (!rec || !rec.in || rec.out) return Pay.calcRecord(rec || {}, settings);
    var now = new Date();
    var tmp = {};
    for (var k in rec) if (Object.prototype.hasOwnProperty.call(rec, k)) tmp[k] = rec[k];
    tmp.out = hhmm(now);
    return Pay.calcRecord(tmp, settings);
  }

  function escapeHTML(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  var toastTimer = null;
  function toast(msg) {
    var t = el('toast');
    t.textContent = msg;
    t.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(function () { t.classList.remove('show'); }, 2200);
  }

  /* ---------------- 视图 ---------------- */
  function go(view) {
    document.querySelectorAll('.view').forEach(function (v) {
      v.hidden = v.getAttribute('data-view') !== view;
    });
    document.querySelectorAll('.tab').forEach(function (b) {
      b.classList.toggle('active', b.getAttribute('data-go') === view);
    });
    try { history.replaceState(null, '', '#' + view); } catch (e) { /* file:// 下忽略 */ }
    window.scrollTo({ top: 0, behavior: 'auto' });
  }

  function paintDeco() {
    document.querySelectorAll('[data-deco]').forEach(function (node) {
      var name = node.getAttribute('data-deco');
      var rows = Pixel.SPRITES[name];
      if (!rows) return;
      node.innerHTML = Pixel.render(name);
      var svg = node.querySelector('svg');
      var w = parseFloat(node.getAttribute('data-w')) || 24;
      if (svg) {
        svg.style.width = w + 'px';
        svg.style.height = (w * rows.length / rows[0].length) + 'px';
      }
    });
  }

  function paintIcons() {
    document.querySelectorAll('[data-icon]').forEach(function (node) {
      var name = node.getAttribute('data-icon');
      if (name === 'popsicle') {
        node.innerHTML = Pixel.render('popsicle');
        var svg = node.querySelector('svg');
        if (svg) { svg.style.width = '15px'; svg.style.height = '15px'; }
        return;
      }
      if (ICONS[name]) node.innerHTML = ICONS[name];
    });
  }

  /* ---------------- 首页 ---------------- */
  function setCat(node, name) {
    if (node.getAttribute('data-sprite') === name) return;
    node.setAttribute('data-sprite', name);
    node.innerHTML = Hero.render();
  }

  function renderHome() {
    var today = Pay.dateKey();
    var rec = findRecord(today);
    var s = state.settings;
    var calc = calcLive(rec, s);
    var now = new Date();
    var running = !!(rec && rec.in && !rec.out);

    el('todayLabel').textContent = dateLabel(today);
    el('clock').textContent = Pay.pad2(now.getHours()) + ':' + Pay.pad2(now.getMinutes()) + ':' + Pay.pad2(now.getSeconds());

    var pill = el('todayPill');
    pill.className = 'pill';
    if (!rec) {
      pill.textContent = '未打卡';
      setCat(el('catFloat'), 'girl-sleep');
      el('clockSub').textContent = '海面还静着，等你开工';
      el('btnPunch').textContent = '上班打卡';
      el('btnPunch').className = 'btn btn-main';
      el('btnPunch').disabled = false;
      el('btnEditToday').textContent = '补记';
    } else if (running) {
      pill.textContent = '上班中';
      pill.classList.add('on');
      setCat(el('catFloat'), 'girl');
      el('clockSub').textContent = rec.in + ' 上班 · 已 ' + Pay.durationText(calc.minutes);
      el('btnPunch').textContent = '下班打卡';
      el('btnPunch').className = 'btn btn-main';
      el('btnPunch').disabled = false;
      el('btnEditToday').textContent = '修改';
    } else {
      pill.textContent = '已收工';
      pill.classList.add('done');
      setCat(el('catFloat'), 'girl-happy');
      el('clockSub').textContent = rec.in + ' → ' + rec.out + ' · 休息 ' + (typeof rec.breakMin === 'number' ? rec.breakMin : s.breakMin) + ' 分钟';
      el('btnPunch').textContent = '今天已收工';
      el('btnPunch').className = 'btn btn-main done';
      el('btnPunch').disabled = true;
      el('btnEditToday').textContent = '修改';
    }

    var stdMin = s.stdHours * 60;
    var scale = Math.max(stdMin, calc.minutes, 1);
    el('barNormal').style.width = (Math.min(calc.minutes, stdMin) / scale * 100) + '%';
    el('barOt').style.width = (Math.max(0, calc.minutes - stdMin) / scale * 100) + '%';
    el('todayBarNote').textContent = Pay.durationText(calc.minutes) + ' / ' + s.stdHours + 'h00';
    el('todayBarRight').textContent = '今日 ' + Pay.money(calc.pay);

    el('statHours').textContent = Pay.durationText(calc.minutes);
    el('statHoursNote').textContent = calc.otMinutes > 0
      ? '加班 ' + Pay.durationText(calc.otMinutes) + ' · ×' + s.weekdayRate
      : '目标 ' + s.stdHours + 'h';
    el('statPay').textContent = Pay.money(calc.pay);
    el('statPayNote').textContent = calc.minutes > 0
      ? calc.typeLabel + ' ×' + (calc.type === 'workday' ? s.weekdayRate : calc.type === 'weekend' ? s.weekendRate : s.holidayRate)
      : '还没开始';

    var rate = Pay.hourlyRate(s);
    el('rateNow').textContent = Pay.money(rate) + ' / h';
    el('rateFormula').textContent = s.otBase + ' ÷ ' + s.monthDays + ' ÷ ' + s.stdHours;

    var summary = Pay.summarize(state.records, state.month, s);
    el('topPay').textContent = Pay.money(summary.totals.pay);
    el('monthMini').innerHTML =
      '<div class="hour-cell"><span>出勤</span><strong>' + summary.totals.days + ' 天</strong></div>' +
      '<div class="hour-cell"><span>加班合计</span><strong>' + Pay.durationText(summary.totals.otMinutes) + '</strong></div>' +
      '<div class="hour-cell money"><span>加班费</span><strong>' + Pay.money(summary.totals.pay) + '</strong></div>';
  }

  /* ---------------- 记录 ---------------- */
  function renderRecords() {
    var s = state.settings;
    var ym = state.month;
    var list = state.records.filter(function (r) { return r.date.slice(0, 7) === ym; }).slice().sort(byDateDesc);
    var totalMin = 0;
    list.forEach(function (r) { totalMin += calcLive(r, s).minutes; });

    el('monthLabel').textContent = monthLabel(ym);
    el('monthSub').textContent = '出勤 ' + list.filter(function (r) { return calcLive(r, s).minutes > 0; }).length + ' 天 · 合计 ' + Pay.durationText(totalMin);

    renderHolidays(ym);

    var box = el('recList');
    if (!list.length) {
      box.innerHTML =
        '<div class="empty">' + Hero.render() +
        '<p>这个月还没有记录。<br>点下面的「补记一笔」，或者去打卡。</p></div>';
      return;
    }

    box.innerHTML = list.map(function (r) {
      var c = calcLive(r, s);
      var d = new Date(r.date + 'T00:00:00');
      var badge = c.type === 'weekend' ? '<span class="badge weekend">周末</span>'
        : c.type === 'holiday' ? '<span class="badge holiday">节假日</span>'
          : '<span class="badge">工作日</span>';
      var ot = c.otMinutes > 0 ? '<span class="badge ot">加班 ' + Pay.durationText(c.otMinutes) + '</span>' : '';
      var span = r.in ? (r.in + ' → ' + (r.out || '进行中')) : '未填写时间';
      var note = r.note ? '<span>' + escapeHTML(r.note) + '</span>' : '';
      return '<button class="rec" type="button" data-id="' + r.id + '">' +
        '<div class="rec-date">' + Pay.pad2(d.getDate()) + '<small>' + WD[d.getDay()] + '</small></div>' +
        '<div class="rec-main">' +
        '<div class="rec-time">' + span + '</div>' +
        '<div class="rec-meta">' + badge + ot + '<span>休 ' + (c.spanMinutes - c.minutes) + '′</span>' + note + '</div>' +
        '</div>' +
        '<div class="rec-right"><div class="rec-pay">' + (r.out ? Pay.money(c.pay) : '—') + '</div>' +
        '<div class="rec-dur">' + Pay.durationText(c.minutes) + '</div></div>' +
        '</button>';
    }).join('');
  }

  /* ---------------- 法定节假日 ---------------- */
  function renderHolidays(ym) {
    var list = el('holidayList');
    var hint = el('holidayHint');
    if (!list || !window.Calendar) return;

    var items = [];
    var today = Pay.dateKey();
    Object.keys(Calendar.holidays).forEach(function (dateStr) {
      if (dateStr.slice(0, 7) !== ym) return;
      var name = Calendar.holidays[dateStr];
      items.push({ date: dateStr, name: name, kind: 'holiday' });
    });
    Object.keys(Calendar.workdays).forEach(function (dateStr) {
      if (dateStr.slice(0, 7) !== ym) return;
      items.push({ date: dateStr, name: Calendar.workdays[dateStr], kind: 'workday' });
    });
    items.sort(function (a, b) { return a.date < b.date ? -1 : 1; });

    if (!items.length) {
      list.innerHTML = '<div class="holiday-empty">这个月没有法定节假日</div>';
      hint.textContent = '法定节假日全天 ×' + state.settings.holidayRate + '，调休补班按正常工作日计。';
      return;
    }

    var groups = {};
    items.forEach(function (it) {
      (groups[it.name] = groups[it.name] || []).push(it);
    });

    list.innerHTML = Object.keys(groups).map(function (name) {
      var days = groups[name];
      var kindCls = days[0].kind === 'holiday' ? 'holiday' : 'workday';
      var label = days.map(function (d) {
        var isToday = d.date === today ? ' is-today' : '';
        return '<span class="holiday-day' + isToday + '">' + parseInt(d.date.slice(8), 10) + '</span>';
      }).join('');
      return '<div class="holiday-row ' + kindCls + '">' +
        '<div class="holiday-name">' + escapeHTML(name) + '</div>' +
        '<div class="holiday-days">' + label + '</div>' +
        '<div class="holiday-rate">' + (days[0].kind === 'holiday' ? '×' + state.settings.holidayRate : '工作日') + '</div>' +
        '</div>';
    }).join('');

    hint.textContent = '法定节假日全天 ×' + state.settings.holidayRate + '，调休补班按正常工作日计。';
  }

  /* ---------------- 统计 ---------------- */
  function renderStats() {
    var s = state.settings;
    var sum = Pay.summarize(state.records, state.month, s);
    var t = sum.totals;

    el('payBig').textContent = Pay.money(sum.gross);
    el('payNote').textContent = monthLabel(state.month) + ' · 底薪 + 加班费（税前）';

    el('payRows').innerHTML =
      '<div class="pay-row"><span>底薪（全月）</span><strong>' + Pay.money(s.baseSalary) + '</strong></div>' +
      '<div class="pay-row"><span>平日加班 ' + Pay.durationText(t.workdayOtMinutes) + '</span><strong>' + Pay.money(t.workdayPay) + '</strong></div>' +
      '<div class="pay-row"><span>周末 ' + Pay.durationText(t.weekendMinutes) + '</span><strong>' + Pay.money(t.weekendPay) + '</strong></div>' +
      '<div class="pay-row"><span>节假日 ' + Pay.durationText(t.holidayMinutes) + '</span><strong>' + Pay.money(t.holidayPay) + '</strong></div>' +
      '<div class="pay-row total"><span>合计</span><strong>' + Pay.money(sum.gross) + '</strong></div>';

    el('hourGrid').innerHTML =
      '<div class="hour-cell"><span>总工时</span><strong>' + Pay.durationText(t.minutes) + '</strong></div>' +
      '<div class="hour-cell"><span>加班合计</span><strong>' + Pay.durationText(t.otMinutes) + '</strong></div>' +
      '<div class="hour-cell"><span>周末工时</span><strong>' + Pay.durationText(t.weekendMinutes) + '</strong></div>' +
      '<div class="hour-cell"><span>出勤天数</span><strong>' + t.days + ' 天</strong></div>';

    // 每日柱状图
    var n = daysInMonth(state.month);
    var maxH = 0;
    var perDay = {};
    sum.list.forEach(function (item) {
      var day = parseInt(item.rec.date.slice(8, 10), 10);
      perDay[day] = item.calc;
      maxH = Math.max(maxH, item.calc.hours);
    });
    maxH = Math.max(10, Math.ceil(maxH));

    var today = Pay.dateKey();
    var cols = [];
    var axis = [];
    for (var d = 1; d <= n; d++) {
      var key = state.month + '-' + Pay.pad2(d);
      var c = perDay[d];
      var cls = 'col';
      if (key === today) cls += ' today';
      var inner;
      if (!c || c.minutes <= 0) {
        cls += ' empty';
        inner = '<i style="height:2px"></i>';
      } else {
        var dayType = c.type === 'workday' ? '' : c.type;
        if (dayType) cls += ' ' + dayType;
        var normalHours = c.normalMinutes / 60;
        var otHours = c.otMinutes / 60;
        if (c.type !== 'workday') {
          inner = '<i class="base" style="height:' + Math.max(3, (c.hours / maxH) * 100) + '%"></i>';
        } else {
          inner = '<i class="base" style="height:' + Math.max(0, (normalHours / maxH) * 100) + '%"></i>' +
            (otHours > 0 ? '<i class="ot" style="height:' + Math.max(2, (otHours / maxH) * 100) + '%"></i>' : '');
        }
      }
      cols.push('<div class="' + cls + '" title="' + Pay.pad2(d) + '日 ' + (c ? Pay.durationText(c.minutes) : '无记录') + '">' + inner + '</div>');
      axis.push('<span>' + ((d === 1 || d % 5 === 0) ? d : '&nbsp;') + '</span>');
    }
    el('chart').innerHTML = cols.join('');
    el('chartAxis').innerHTML = axis.join('');

    el('statsHint').textContent = '按 ' + s.otBase + ' ÷ ' + s.monthDays + ' ÷ ' + s.stdHours + ' = ' +
      Pay.money(sum.rate) + '/时 计加班；不含社保与个税。';
  }

  /* ---------------- 设置 ---------------- */
  var OT_PRESETS = [
    { v: 2350, label: '2350' },
    { v: 2500, label: '广州 2500' },
    { v: 2520, label: '深圳 2520' },
    { v: 2080, label: '二类 2080' },
    { v: 1850, label: '三类 1850' },
    { v: 1750, label: '四类 1750' }
  ];

  function renderSettings() {
    var s = state.settings;
    el('inBase').value = s.baseSalary;
    el('inOtBase').value = s.otBase;
    el('inMonthDays').value = s.monthDays;
    el('inStdHours').value = s.stdHours;
    el('inWeekdayRate').value = s.weekdayRate;
    el('inWeekendRate').value = s.weekendRate;
    el('inHolidayRate').value = s.holidayRate;
    el('inBreak').value = s.breakMin;

    el('otPresets').innerHTML = OT_PRESETS.map(function (p) {
      return '<button type="button" class="preset' + (p.v === s.otBase ? ' active' : '') + '" data-ot="' + p.v + '">' + p.label + '</button>';
    }).join('');

    el('rateHint').innerHTML = '时薪 <b>' + Pay.money(Pay.hourlyRate(s)) + '</b> ＝ ' + s.otBase + ' ÷ ' + s.monthDays + ' 天 ÷ ' + s.stdHours + ' h';
  }

  var SETTING_FIELDS = [
    ['inBase', 'baseSalary'], ['inOtBase', 'otBase'], ['inMonthDays', 'monthDays'],
    ['inStdHours', 'stdHours'], ['inWeekdayRate', 'weekdayRate'], ['inWeekendRate', 'weekendRate'],
    ['inHolidayRate', 'holidayRate'], ['inBreak', 'breakMin']
  ];

  function readSettingsForm() {
    var next = {};
    SETTING_FIELDS.forEach(function (pair) {
      next[pair[1]] = el(pair[0]).value;
    });
    state.settings = Pay.normalizeSettings(next);
    save();
    el('rateHint').innerHTML = '时薪 <b>' + Pay.money(Pay.hourlyRate(state.settings)) + '</b> ＝ ' +
      state.settings.otBase + ' ÷ ' + state.settings.monthDays + ' 天 ÷ ' + state.settings.stdHours + ' h';
    document.querySelectorAll('#otPresets .preset').forEach(function (b) {
      b.classList.toggle('active', parseFloat(b.getAttribute('data-ot')) === state.settings.otBase);
    });
    renderHome();
    renderRecords();
    renderStats();
  }

  /* ---------------- 弹层 ---------------- */
  function openSheet(rec) {
    editingId = rec ? rec.id : null;
    el('sheetTitle').textContent = rec ? '修改记录' : '补记一笔';

    var today = Pay.dateKey();
    el('fDate').value = rec ? rec.date : today;
    el('fIn').value = rec && rec.in ? rec.in : '09:00';
    el('fOut').value = rec && rec.out ? rec.out : '';
    el('fBreak').value = rec && typeof rec.breakMin === 'number' ? rec.breakMin : state.settings.breakMin;
    el('fType').value = rec && rec.dayType ? rec.dayType : 'auto';
    el('fNote').value = rec && rec.note ? rec.note : '';
    el('btnDelete').style.display = rec ? '' : 'none';

    updatePreview();
    el('sheetBackdrop').hidden = false;
    document.body.classList.add('sheet-open');
    document.body.style.overflow = 'hidden';
  }

  function closeSheet() {
    el('sheetBackdrop').hidden = true;
    document.body.classList.remove('sheet-open');
    document.body.style.overflow = '';
    editingId = null;
  }

  function formRecord() {
    var date = el('fDate').value || Pay.dateKey();
    var type = el('fType').value;
    return {
      id: editingId || uid(),
      date: date,
      in: el('fIn').value,
      out: el('fOut').value,
      breakMin: Math.max(0, parseInt(el('fBreak').value, 10) || 0),
      dayType: type,
      note: el('fNote').value.slice(0, 40)
    };
  }

  function updatePreview() {
    var rec = formRecord();
    var c = Pay.calcRecord(rec, state.settings);
    var box = el('fPreview');
    if (!rec.in) { box.textContent = '填上上班时间，我来开始算'; return; }
    if (!rec.out) {
      box.textContent = rec.date + ' ' + rec.in + ' 起 · 进行中 · ' + c.typeLabel;
      return;
    }
    box.innerHTML = Pay.durationText(c.minutes) + ' · 加班 ' + Pay.durationText(c.otMinutes) +
      ' · <b>' + Pay.money(c.pay) + '</b> · ' + c.typeLabel + ' ×' +
      (c.type === 'workday' ? state.settings.weekdayRate : c.type === 'weekend' ? state.settings.weekendRate : state.settings.holidayRate) +
      (c.overnight ? ' · 跨夜' : '');
  }

  /* ---------------- 打卡 ---------------- */
  var lastPunch = 0;

  function punch() {
    // 防手滑连点：400ms 内的重复点击忽略
    if (Date.now() - lastPunch < 400) return;
    lastPunch = Date.now();

    var today = Pay.dateKey();
    var rec = findRecord(today);
    var now = new Date();
    var hm = hhmm(now);

    if (!rec) {
      state.records.push({
        id: uid(), date: today, in: hm, out: '',
        breakMin: state.settings.breakMin, dayType: 'auto', note: ''
      });
      save();
      renderHome(); renderRecords(); renderStats();
      toast('上班打卡 ' + hm + ' · 今天也要好好吃饭');
      return;
    }

    if (!rec.out) {
      rec.out = hm;
      if (typeof rec.breakMin !== 'number') rec.breakMin = state.settings.breakMin;
      save();
      var c = Pay.calcRecord(rec, state.settings);
      renderHome(); renderRecords(); renderStats();
      toast(c.minutes > 0
        ? '下班啦 · ' + Pay.durationText(c.minutes) + ' · 加班费 ' + Pay.money(c.pay)
        : '下班啦 · 工时不足 1 分钟，可以点「修改」调整');
      return;
    }

    openSheet(rec);
    toast('今天已收工，改一下时间就好');
  }

  /* ---------------- 导入导出 ---------------- */
  function exportData() {
    var payload = {
      app: 'hourcat',
      version: 1,
      exportedAt: new Date().toISOString(),
      settings: state.settings,
      records: state.records
    };
    var blob = new Blob([JSON.stringify(payload, null, 2)], { type: 'application/json' });
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    a.href = url;
    a.download = 'hourcat-' + Pay.dateKey() + '.json';
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
    toast('已导出 ' + state.records.length + ' 条记录');
  }

  function importData(file) {
    var reader = new FileReader();
    reader.onload = function () {
      try {
        var data = JSON.parse(String(reader.result));
        var list = sanitizeRecords(data.records || data);
        if (!list.length) { toast('文件里没有可导入的记录'); return; }
        if (!window.confirm('导入会覆盖当前的 ' + state.records.length + ' 条记录，继续？')) return;
        state.records = list;
        if (data.settings) state.settings = Pay.normalizeSettings(data.settings);
        save();
        renderAll();
        toast('已导入 ' + list.length + ' 条记录');
      } catch (e) {
        toast('文件格式不对，导入失败');
      }
    };
    reader.readAsText(file);
  }

  /* ---------------- 初始化 ---------------- */
  function renderAll() {
    renderHome();
    renderRecords();
    renderStats();
    renderSettings();
  }

  function bind() {
    el('tabbar').addEventListener('click', function (e) {
      var btn = e.target.closest('.tab');
      if (btn) go(btn.getAttribute('data-go'));
    });
    el('btnJumpStats').addEventListener('click', function () { go('stats'); });
    el('btnPunch').addEventListener('click', punch);
    el('btnEditToday').addEventListener('click', function () {
      openSheet(findRecord(Pay.dateKey()));
    });
    el('btnAdd').addEventListener('click', function () { openSheet(null); });
    el('prevMonth').addEventListener('click', function () {
      state.month = shiftMonth(state.month, -1); save(); renderRecords(); renderStats();
    });
    el('nextMonth').addEventListener('click', function () {
      state.month = shiftMonth(state.month, 1); save(); renderRecords(); renderStats();
    });
    el('recList').addEventListener('click', function (e) {
      var row = e.target.closest('.rec');
      if (!row) return;
      var id = row.getAttribute('data-id');
      var rec = state.records.filter(function (r) { return r.id === id; })[0];
      if (rec) openSheet(rec);
    });

    el('sheetClose').addEventListener('click', closeSheet);
    el('sheetBackdrop').addEventListener('click', function (e) {
      if (e.target === el('sheetBackdrop')) closeSheet();
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && !el('sheetBackdrop').hidden) closeSheet();
    });

    ['fDate', 'fIn', 'fOut', 'fBreak', 'fType'].forEach(function (id) {
      el(id).addEventListener('input', updatePreview);
      el(id).addEventListener('change', updatePreview);
    });

    el('sheetForm').addEventListener('submit', function (e) {
      e.preventDefault();
      var rec = formRecord();
      if (!rec.date) { toast('选个日期吧'); return; }
      if (!rec.in) { toast('上班时间还没填'); return; }
      if (rec.out && Pay.toMinutes(rec.out) === null) { toast('下班时间格式不对'); return; }

      var existing = null;
      for (var i = 0; i < state.records.length; i++) {
        if (state.records[i].id === rec.id) { existing = state.records[i]; break; }
      }
      if (existing) {
        // 同一天只保留一条：把同日期其它记录清掉
        state.records = state.records.filter(function (r) { return r.id !== rec.id && r.date !== rec.date; });
        state.records.push(rec);
      } else {
        state.records = state.records.filter(function (r) { return r.date !== rec.date; });
        state.records.push(rec);
      }
      save();
      closeSheet();
      state.month = rec.date.slice(0, 7);
      save();
      renderAll();
      toast('已保存 ' + rec.date.slice(5).replace('-', '/'));
    });

    el('btnDelete').addEventListener('click', function () {
      if (!editingId) return;
      if (!window.confirm('删除这条记录？')) return;
      state.records = state.records.filter(function (r) { return r.id !== editingId; });
      save();
      closeSheet();
      renderAll();
      toast('已删除');
    });

    SETTING_FIELDS.forEach(function (pair) {
      el(pair[0]).addEventListener('change', readSettingsForm);
      el(pair[0]).addEventListener('input', readSettingsForm);
    });

    el('otPresets').addEventListener('click', function (e) {
      var b = e.target.closest('.preset');
      if (!b) return;
      el('inOtBase').value = b.getAttribute('data-ot');
      readSettingsForm();
      renderSettings();
      toast('加班基数改为 ' + b.getAttribute('data-ot') + ' 元');
    });

    el('btnExport').addEventListener('click', exportData);
    el('btnImport').addEventListener('click', function () { el('fileImport').click(); });
    el('fileImport').addEventListener('change', function (e) {
      var f = e.target.files && e.target.files[0];
      if (f) importData(f);
      e.target.value = '';
    });

    el('btnClear').addEventListener('click', function () {
      if (!state.records.length) { toast('本来就没有记录'); return; }
      if (!window.confirm('确定清空全部 ' + state.records.length + ' 条工时记录？此操作不可撤销。')) return;
      state.records = [];
      save();
      renderAll();
      toast('记录已清空');
    });
  }

  function tick() {
    var now = new Date();
    var clock = el('clock');
    if (clock) {
      clock.textContent = Pay.pad2(now.getHours()) + ':' + Pay.pad2(now.getMinutes()) + ':' + Pay.pad2(now.getSeconds());
    }
    var rec = findRecord(Pay.dateKey());
    if (rec && rec.in && !rec.out) renderHome();
    else {
      // 跨天时刷新一次首页
      var label = el('todayLabel');
      if (label && label.textContent !== dateLabel(Pay.dateKey())) renderHome();
    }
  }

  function init() {
    load();
    paintIcons();
    setCat(el('brandMark'), 'girl-happy');
    bind();
    renderAll();
    var hash = (location.hash || '').replace('#', '');
    go(['home', 'records', 'stats', 'settings'].indexOf(hash) >= 0 ? hash : 'home');
    window.addEventListener('hashchange', function () {
      var h = (location.hash || '').replace('#', '');
      if (['home', 'records', 'stats', 'settings'].indexOf(h) >= 0) go(h);
    });
    setInterval(tick, 1000);

    // 注册 Service Worker（仅 https / localhost）
    if ('serviceWorker' in navigator && location.protocol !== 'file:') {
      window.addEventListener('load', function () {
        navigator.serviceWorker.register('sw.js').catch(function () { /* 忽略，离线缓存不是必须的 */ });
      });
    }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
