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

  /* 英文哲学名言（柏拉图 / 亚里士多德 / 阿奎那 / 奎因 等） */
  var QUOTES = [
    { en: 'The unexamined life is not worth living.', by: 'Socrates' },
    { en: 'Know thyself.', by: 'Socrates' },
    { en: 'Time is the wisest counsellor of all.', by: 'Pericles' },
    { en: 'Reality is created by the mind, we can change our reality by changing our mind.', by: 'Plato' },
    { en: 'The beginning is the most important part of the work.', by: 'Plato' },
    { en: 'We are what we repeatedly do. Excellence, then, is not an act, but a habit.', by: 'Aristotle' },
    { en: 'Time is the measure of change.', by: 'Aristotle' },
    { en: 'The whole is greater than the sum of its parts.', by: 'Aristotle' },
    { en: 'To be is to be perceived.', by: 'Berkeley' },
    { en: 'I think, therefore I am.', by: 'Descartes' },
    { en: 'Man is born free, and everywhere he is in chains.', by: 'Rousseau' },
    { en: 'Happiness is not an ideal of reason but of imagination.', by: 'Kant' },
    { en: 'The limits of my language mean the limits of my world.', by: 'Wittgenstein' },
    { en: 'Existence precedes essence.', by: 'Sartre' },
    { en: 'That which is moved must be moved by another.', by: 'Aquinas' },
    { en: 'To one who has faith, no explanation is necessary. To one without faith, no explanation is possible.', by: 'Aquinas' },
    { en: 'No entity without identity.', by: 'Quine' },
    { en: 'To be is to be the value of a variable.', by: 'Quine' }
  ];

  function setQuotes() {
    var bq = el('brandQuote');
    var fq = el('footQuote');
    if (!bq && !fq) return;
    var a = QUOTES[Math.floor(Math.random() * QUOTES.length)];
    var b = QUOTES[Math.floor(Math.random() * QUOTES.length)];
    if (a.en === b.en) b = QUOTES[(QUOTES.indexOf(a) + 1) % QUOTES.length];
    if (bq) { bq.textContent = a.en; bq.title = a.by; }
    if (fq) { fq.textContent = b.en; fq.title = b.by; }
  }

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
        otStartMin: isFinite(parseInt(r.otStartMin, 10)) ? Math.max(0, parseInt(r.otStartMin, 10)) : undefined,
        dayType: ['workday', 'weekend', 'holiday'].indexOf(r.dayType) >= 0 ? r.dayType : 'auto',
        note: typeof r.note === 'string' ? r.note.slice(0, 40) : '',
        auto: !!r.auto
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
          // 迁移：旧的错误加班基数 2350 → 2300（东莞最低工资标准）
          if (state.settings.otBase === 2350) {
            state.settings.otBase = Pay.DEFAULTS.otBase;
            save();
          }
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

  /* 分钟数 -> "HH:MM"（用于加班起点展示） */
  function minToHM(min) {
    var m = Math.max(0, Math.round(min % 1440));
    return Pay.pad2(Math.floor(m / 60)) + ':' + Pay.pad2(m % 60);
  }

  /* "HH:MM" -> 分钟数（加班起点） */
  function hmToMin(hm) {
    var m = Pay.toMinutes(hm);
    return m === null ? null : m;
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
    var restToday = isRestDay(today);
    var dayType = Pay.inferDayType(today);
    // 休息开关状态
    el('btnRest').classList.toggle('on', restToday);
    if (!rec) {
      if (restToday) {
        pill.textContent = '今天休息';
        pill.classList.add('done');
        setCat(el('catFloat'), 'girl-sleep');
        el('clockSub').textContent = '休息日，不自动记上班';
        el('btnPunch').textContent = '今天休息中';
        el('btnPunch').className = 'btn btn-main done';
        el('btnPunch').disabled = true;
      } else if (dayType !== 'workday') {
        pill.textContent = dayType === 'weekend' ? '周末' : '节假日';
        setCat(el('catFloat'), 'girl-sleep');
        el('clockSub').textContent = '今天不上班，好好休息';
        el('btnPunch').textContent = '今天休息中';
        el('btnPunch').className = 'btn btn-main done';
        el('btnPunch').disabled = true;
      } else {
        pill.textContent = '未打卡';
        setCat(el('catFloat'), 'girl-sleep');
        el('clockSub').textContent = '到 ' + s.shiftAMIn + ' 自动记上班，等你就绪';
        el('btnPunch').textContent = '下班打卡';
        el('btnPunch').className = 'btn btn-main btn-pulse';
        el('btnPunch').disabled = false;
      }
      el('btnEditToday').textContent = '补记';
    } else if (running) {
      pill.textContent = '上班中';
      pill.classList.add('on');
      setCat(el('catFloat'), 'girl');
      el('clockSub').textContent = rec.in + ' 自动上班 · 已 ' + Pay.durationText(calc.minutes);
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

    var stdMin = Pay.shiftDuration(s);
    var stdLabel = Pay.durationText(stdMin);
    var scale = Math.max(stdMin, calc.minutes, 1);
    el('barNormal').style.width = (Math.min(calc.minutes, stdMin) / scale * 100) + '%';
    el('barOt').style.width = (Math.max(0, calc.minutes - stdMin) / scale * 100) + '%';
    el('todayBarNote').textContent = Pay.durationText(calc.minutes) + ' / ' + stdLabel;
    el('todayBarRight').textContent = '今日 ' + Pay.money(calc.pay);

    el('statHours').textContent = Pay.durationText(calc.minutes);
    el('statHoursNote').textContent = calc.otMinutes > 0
      ? '加班 ' + Pay.durationText(calc.otMinutes) + ' · ×' + s.weekdayRate
      : '班次 ' + stdLabel + ' · ' + minToHM(s.otStartMin) + ' 起算加班';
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
      (t.leaveDeduction > 0 ? '<div class="pay-row leave"><span>请假扣款 ' + Pay.durationText(t.leaveMinutes) + '</span><strong>-' + Pay.money(t.leaveDeduction) + '</strong></div>' : '') +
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

    renderCalendar(state.month);

    el('statsHint').textContent = '按 ' + s.otBase + ' ÷ ' + s.monthDays + ' ÷ ' + s.stdHours + ' = ' +
      Pay.money(sum.rate) + '/时 计加班；加班 ' + minToHM(s.otStartMin) + ' 起、每满 ' + s.otUnitMin + ' 分钟计一次；不含社保与个税。';
  }

  /* ---------------- 月历 ---------------- */
  function renderCalendar(ym) {
    var grid = el('calGrid');
    var week = el('calWeek');
    if (!grid) return;

    el('calTitle').textContent = monthLabel(ym) + ' 日历';

    var weekdays = ['日', '一', '二', '三', '四', '五', '六'];
    week.innerHTML = weekdays.map(function (w) { return '<span>' + w + '</span>'; }).join('');

    var p = ym.split('-');
    var year = parseInt(p[0], 10);
    var month = parseInt(p[1], 10);
    var first = new Date(year, month - 1, 1);
    var startDow = first.getDay();
    var nDays = daysInMonth(ym);
    var today = Pay.dateKey();

    // 当月有记录的日期集合
    var hasRec = {};
    state.records.forEach(function (r) {
      if (r.date.slice(0, 7) === ym) hasRec[r.date.slice(8, 10)] = true;
    });

    // 休息日集合（用户标记的休息 + 周末）
    var restSet = restDates();

    var cells = [];
    for (var i = 0; i < startDow; i++) cells.push('<div class="cal-cell blank"></div>');

    for (var d = 1; d <= nDays; d++) {
      var dateStr = ym + '-' + Pay.pad2(d);
      var type = Pay.inferDayType(dateStr);
      var cls = 'cal-cell';
      if (type === 'weekend') cls += ' weekend';
      if (type === 'holiday') cls += ' holiday';
      if (dateStr === today) cls += ' today';
      if (hasRec[Pay.pad2(d)]) cls += ' has-rec';

      // 农历
      var lunar = window.Lunar ? Lunar.lunarText(year, month, d) : null;
      var lunarLabel = lunar ? lunar.text : '';
      var isFestival = lunar && lunar.festival;

      // 右上角标记：节假日名称 / 休息 / 班
      var cornerTag = '';
      if (type === 'holiday') {
        var holidayName = (window.Calendar && Calendar.nameOf(dateStr)) || '';
        // 节假日名取前两个字（春节/国庆/清明/劳动/端午/元旦）
        var shortName = holidayName ? holidayName.slice(0, 2) : '节';
        cornerTag = '<span class="cal-corner holiday-tag">' + shortName + '</span>';
      } else if (type === 'weekend') {
        cornerTag = '<span class="cal-corner rest-tag">休</span>';
      } else if (restSet.indexOf(dateStr) >= 0) {
        cornerTag = '<span class="cal-corner rest-tag">休</span>';
      } else {
        // 调休补班日显示「班」
        var isMakeup = window.Calendar && Calendar.workdays && Calendar.workdays[dateStr];
        if (isMakeup) cornerTag = '<span class="cal-corner work-tag">班</span>';
      }

      var lunarHtml = lunarLabel
        ? '<span class="cal-lunar' + (isFestival ? ' festival' : '') + '">' + lunarLabel + '</span>'
        : '<span class="cal-lunar" style="visibility:hidden">·</span>';

      cells.push(
        '<div class="' + cls + '" title="' + Pay.pad2(d) + '日 ' + Pay.DAY_TYPE_LABEL[type] + (lunarLabel ? ' · ' + lunarLabel : '') + '">' +
        cornerTag +
        '<span class="cal-num">' + d + '</span>' +
        lunarHtml +
        (hasRec[Pay.pad2(d)] ? '<span class="cal-mark"></span>' : '') +
        '</div>'
      );
    }

    grid.innerHTML = cells.join('');
  }

  /* ---------------- 天气 ---------------- */
  var WEATHER_ICONS = {
    clear: '<svg viewBox="0 0 64 64"><circle cx="32" cy="32" r="14" fill="#FFD166" stroke="#1B3A57" stroke-width="2.5"/><g stroke="#1B3A57" stroke-width="2.5" stroke-linecap="round"><line x1="32" y1="6" x2="32" y2="13"/><line x1="32" y1="51" x2="32" y2="58"/><line x1="6" y1="32" x2="13" y2="32"/><line x1="51" y1="32" x2="58" y2="32"/><line x1="13.6" y1="13.6" x2="18.5" y2="18.5"/><line x1="45.5" y1="45.5" x2="50.4" y2="50.4"/><line x1="50.4" y1="13.6" x2="45.5" y2="18.5"/><line x1="18.5" y1="45.5" x2="13.6" y2="50.4"/></g></svg>',
    clouds: '<svg viewBox="0 0 64 64"><path d="M18 46h30a10 10 0 0 0 2-19.8A14 14 0 0 0 23 20a13 13 0 0 0-12 9A10 10 0 0 0 18 46z" fill="#A8DFF3" stroke="#1B3A57" stroke-width="2.5"/></svg>',
    rain: '<svg viewBox="0 0 64 64"><path d="M16 38h30a9 9 0 0 0 2-17.8A13 13 0 0 0 22 16a12 12 0 0 0-11 8A9 9 0 0 0 16 38z" fill="#A8DFF3" stroke="#1B3A57" stroke-width="2.5"/><g stroke="#2E90C8" stroke-width="2.5" stroke-linecap="round"><line x1="22" y1="44" x2="19" y2="52"/><line x1="32" y1="44" x2="29" y2="52"/><line x1="42" y1="44" x2="39" y2="52"/></g></svg>',
    snow: '<svg viewBox="0 0 64 64"><path d="M16 36h30a9 9 0 0 0 2-17.8A13 13 0 0 0 22 14a12 12 0 0 0-11 8A9 9 0 0 0 16 36z" fill="#EAF6FC" stroke="#1B3A57" stroke-width="2.5"/><g fill="#1B3A57"><circle cx="24" cy="45" r="2"/><circle cx="33" cy="49" r="2"/><circle cx="42" cy="45" r="2"/></g></svg>',
    thunder: '<svg viewBox="0 0 64 64"><path d="M16 34h30a9 9 0 0 0 2-17.8A13 13 0 0 0 22 12a12 12 0 0 0-11 8A9 9 0 0 0 16 34z" fill="#A8DFF3" stroke="#1B3A57" stroke-width="2.5"/><path d="M32 34l-7 10h6l-3 9 10-12h-6z" fill="#FFD166" stroke="#1B3A57" stroke-width="2"/></svg>',
    fog: '<svg viewBox="0 0 64 64"><g stroke="#A8DFF3" stroke-width="4" stroke-linecap="round"><line x1="12" y1="26" x2="52" y2="26"/><line x1="12" y1="36" x2="52" y2="36"/><line x1="12" y1="46" x2="52" y2="46"/></g></svg>',
    night: '<svg viewBox="0 0 64 64"><path d="M40 12a20 20 0 1 0 12 36 24 24 0 0 1-12-36z" fill="#FFD166" stroke="#1B3A57" stroke-width="2.5"/></svg>'
  };

  // 天气城市坐标表（顺序即点击切换顺序），默认「东莞大宁」
  var WEATHER_CITIES = [
    { name: '东莞大宁', lat: 22.816, lon: 113.789 },
    { name: '东莞', lat: 23.0207, lon: 113.7518 },
    { name: '广州', lat: 23.1291, lon: 113.2644 },
    { name: '深圳', lat: 22.5431, lon: 114.0579 },
    { name: '佛山', lat: 23.0218, lon: 113.1219 },
    { name: '珠海', lat: 22.2707, lon: 113.5767 },
    { name: '香港', lat: 22.3193, lon: 114.1694 },
    { name: '北京', lat: 39.9042, lon: 116.4074 },
    { name: '上海', lat: 31.2304, lon: 121.4737 },
    { name: '杭州', lat: 30.2741, lon: 120.1551 },
    { name: '成都', lat: 30.5728, lon: 104.0668 },
    { name: '重庆', lat: 29.5630, lon: 106.5516 },
    { name: '武汉', lat: 30.5928, lon: 114.3055 },
    { name: '南京', lat: 32.0603, lon: 118.7969 },
    { name: '苏州', lat: 31.2989, lon: 120.5853 },
    { name: '西安', lat: 34.3416, lon: 108.9398 },
    { name: '天津', lat: 39.3434, lon: 117.3616 },
    { name: '长沙', lat: 28.2282, lon: 112.9388 },
    { name: '郑州', lat: 34.7466, lon: 113.6254 },
    { name: '青岛', lat: 36.0671, lon: 120.3826 },
    { name: '厦门', lat: 24.4798, lon: 118.0894 }
  ];

  function cityCoords(name) {
    for (var i = 0; i < WEATHER_CITIES.length; i++) {
      if (WEATHER_CITIES[i].name === name) return WEATHER_CITIES[i];
    }
    return WEATHER_CITIES[0];
  }

  function fetchWeather() {
    var box = el('weatherBox');
    if (!box) return;
    if (typeof fetch !== 'function' || location.protocol === 'file:') {
      box.innerHTML = '<div class="weather-error">天气需要联网才能获取</div>';
      return;
    }

    var city = null;
    try { city = localStorage.getItem('hourcat.city'); } catch (e) {}
    if (!city) city = '东莞大宁';
    var c = cityCoords(city);
    if (c.name !== city) city = c.name; // 存的名字无效则回退默认
    try { localStorage.setItem('hourcat.city', city); } catch (e) {}

    var coords = [c.lat, c.lon];
    var url = 'https://api.open-meteo.com/v1/forecast?latitude=' + coords[0] + '&longitude=' + coords[1] +
      '&current=temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m&timezone=auto';

    fetch(url, { cache: 'no-store' }).then(function (r) {
      if (!r.ok) throw new Error('http ' + r.status);
      return r.json();
    }).then(function (json) {
      var cur = json.current;
      if (!cur) throw new Error('no current');
      renderWeatherFromMeteo(city, cur);
    }).catch(function () {
      box.innerHTML = '<div class="weather-error">天气暂时获取不到，联网后重试</div>';
    });
  }

  function renderWeatherFromMeteo(city, cur) {
    var box = el('weatherBox');
    if (!box) return;
    var code = cur.weather_code;
    var desc = meteoNames[code] || '天气';
    var temp = Math.round(cur.temperature_2m);
    var feels = Math.round(cur.apparent_temperature);
    var humid = cur.relative_humidity_2m;
    var wind = cur.wind_speed_10m != null ? Math.round(cur.wind_speed_10m * 10) / 10 : null;

    box.innerHTML =
      '<div class="weather-icon">' + weatherIcon(code) + '</div>' +
      '<div class="weather-main">' +
      '<div class="weather-temp">' + temp + '°<small>C</small></div>' +
      '<div class="weather-desc">' + escapeHTML(desc) + ' · ' + escapeHTML(city) + '</div>' +
      '<div class="weather-meta">' +
      '<span>体感 ' + feels + '°</span>' +
      '<span>湿度 ' + humid + '%</span>' +
      (wind != null ? '<span>风 ' + wind + 'km/h</span>' : '') +
      '</div>' +
      '</div>';
  }

  // WMO 天气码 -> 中文（open-meteo 使用 WMO 码）
  var meteoNames = {
    0: '晴', 1: '大致晴朗', 2: '多云', 3: '阴',
    45: '雾', 48: '雾凇',
    51: '小毛毛雨', 53: '毛毛雨', 55: '大毛毛雨',
    56: '冻毛毛雨', 57: '冻毛毛雨',
    61: '小雨', 63: '中雨', 65: '大雨',
    66: '冻雨', 67: '冻雨',
    71: '小雪', 73: '中雪', 75: '大雪',
    77: '米雪',
    80: '阵雨', 81: '阵雨', 82: '强阵雨',
    85: '阵雪', 86: '阵雪',
    95: '雷阵雨', 96: '雷阵雨伴冰雹', 99: '雷阵雨伴冰雹'
  };

  function weatherIcon(code) {
    if (code === 0 || code === 1) return WEATHER_ICONS.clear;
    if (code === 2 || code === 3) return WEATHER_ICONS.clouds;
    if (code >= 45 && code <= 48) return WEATHER_ICONS.fog;
    if (code >= 51 && code <= 57) return WEATHER_ICONS.rain;
    if (code >= 61 && code <= 67) return WEATHER_ICONS.rain;
    if (code >= 71 && code <= 77) return WEATHER_ICONS.snow;
    if (code >= 80 && code <= 82) return WEATHER_ICONS.rain;
    if (code >= 85 && code <= 86) return WEATHER_ICONS.snow;
    if (code >= 95) return WEATHER_ICONS.thunder;
    return WEATHER_ICONS.clouds;
  }

  /* ---------------- 设置 ---------------- */
  var OT_PRESETS = [
    { v: 2300, label: '2300 东莞' },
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

    el('inOtStart').value = minToHM(s.otStartMin);
    el('inOtUnit').value = s.otUnitMin;

    el('inShiftAMIn').value = s.shiftAMIn;
    el('inShiftAMOut').value = s.shiftAMOut;
    el('inShiftPMIn').value = s.shiftPMIn;
    el('inShiftPMOut').value = s.shiftPMOut;
    renderShiftHint();

    el('otPresets').innerHTML = OT_PRESETS.map(function (p) {
      return '<button type="button" class="preset' + (p.v === s.otBase ? ' active' : '') + '" data-ot="' + p.v + '">' + p.label + '</button>';
    }).join('');

    el('rateHint').innerHTML = '时薪 <b>' + Pay.money(Pay.hourlyRate(s)) + '</b> ＝ ' + s.otBase + ' ÷ ' + s.monthDays + ' 天 ÷ ' + s.stdHours + ' h';

    // 加班规则说明
    el('otHint').innerHTML = '工作日 <b>' + minToHM(s.otStartMin) + '</b> 起算加班，每满 <b>' + s.otUnitMin + '</b> 分钟计一次有效加班；不足一个单位不计。周末 ×' + s.weekendRate + '、节假日 ×' + s.holidayRate + '，同样按 ' + s.otUnitMin + ' 分钟取整。';
  }

  function renderShiftHint() {
    var s = state.settings;
    var dur = Pay.shiftDuration(s);
    var brk = Pay.shiftBreakMinutes(s);
    el('shiftHint').innerHTML = '标准班次 <b>' + Pay.durationText(dur) + '</b> · 中午休息 <b>' + brk + ' 分钟</b> · 超出即按加班计';
  }

  var SETTING_FIELDS = [
    ['inBase', 'baseSalary'], ['inOtBase', 'otBase'], ['inMonthDays', 'monthDays'],
    ['inStdHours', 'stdHours'], ['inWeekdayRate', 'weekdayRate'], ['inWeekendRate', 'weekendRate'],
    ['inHolidayRate', 'holidayRate'], ['inBreak', 'breakMin'],
    ['inOtStart', 'otStartMin'], ['inOtUnit', 'otUnitMin']
  ];

  var SHIFT_FIELDS = [
    ['inShiftAMIn', 'shiftAMIn'], ['inShiftAMOut', 'shiftAMOut'],
    ['inShiftPMIn', 'shiftPMIn'], ['inShiftPMOut', 'shiftPMOut']
  ];

  function readSettingsForm() {
    var next = {};
    SETTING_FIELDS.forEach(function (pair) {
      if (pair[1] === 'otStartMin') {
        var m = hmToMin(el(pair[0]).value);
        next[pair[1]] = m !== null ? m : state.settings.otStartMin;
      } else {
        next[pair[1]] = el(pair[0]).value;
      }
    });
    SHIFT_FIELDS.forEach(function (pair) {
      next[pair[1]] = el(pair[0]).value;
    });
    state.settings = Pay.normalizeSettings(next);
    save();
    el('rateHint').innerHTML = '时薪 <b>' + Pay.money(Pay.hourlyRate(state.settings)) + '</b> ＝ ' +
      state.settings.otBase + ' ÷ ' + state.settings.monthDays + ' 天 ÷ ' + state.settings.stdHours + ' h';
    document.querySelectorAll('#otPresets .preset').forEach(function (b) {
      b.classList.toggle('active', parseFloat(b.getAttribute('data-ot')) === state.settings.otBase);
    });
    renderShiftHint();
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
    // 加班起点：有记录则用记录的，否则用设置默认
    var otStart = (rec && typeof rec.otStartMin === 'number') ? rec.otStartMin : state.settings.otStartMin;
    el('fOtStart').value = minToHM(otStart);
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
    var otStartMin = hmToMin(el('fOtStart').value);
    var rec = {
      id: editingId || uid(),
      date: date,
      in: el('fIn').value,
      out: el('fOut').value,
      breakMin: Math.max(0, parseInt(el('fBreak').value, 10) || 0),
      dayType: type,
      note: el('fNote').value.slice(0, 40)
    };
    if (otStartMin !== null) rec.otStartMin = otStartMin;
    return rec;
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
    var otStartLabel = (rec.otStartMin != null) ? minToHM(rec.otStartMin) : '18:00';
    var otPart = c.otMinutes > 0
      ? ('加班 ' + Pay.durationText(c.otMinutes) + '（' + otStartLabel + '起 · 30分/次）')
      : '无加班';
    box.innerHTML = Pay.durationText(c.minutes) + ' · ' + otPart +
      ' · <b>' + Pay.money(c.pay) + '</b> · ' + c.typeLabel + ' ×' +
      (c.type === 'workday' ? state.settings.weekdayRate : c.type === 'weekend' ? state.settings.weekendRate : state.settings.holidayRate) +
      (c.overnight ? ' · 跨夜' : '');
  }

  /* ---------------- 打卡 ---------------- */
  var lastPunch = 0;

  /* 触觉反馈（支持震动的设备上轻震一下） */
  function haptic(pattern) {
    try {
      if (typeof navigator !== 'undefined' && navigator.vibrate) navigator.vibrate(pattern);
    } catch (e) { /* 忽略 */ }
  }

  /* 自动上班：当前时间已到班次上班时间且今天还没记录时，自动记为上班中。
     周末/节假日、以及标记为休息的日期不自动记。 */
  var REST_KEY = 'hourcat.rest';

  function restDates() {
    try {
      var raw = localStorage.getItem(REST_KEY);
      var arr = raw ? JSON.parse(raw) : [];
      return Array.isArray(arr) ? arr : [];
    } catch (e) { return []; }
  }

  function isRestDay(dateStr) {
    return restDates().indexOf(dateStr) >= 0;
  }

  function setRestDay(dateStr, on) {
    var arr = restDates();
    var idx = arr.indexOf(dateStr);
    if (on && idx < 0) arr.push(dateStr);
    if (!on && idx >= 0) arr.splice(idx, 1);
    try { localStorage.setItem(REST_KEY, JSON.stringify(arr)); } catch (e) {}
  }

  function autoStartWork() {
    var today = Pay.dateKey();
    if (findRecord(today)) return; // 今天已有记录（无论进行中还是已收工）
    if (isRestDay(today)) return;  // 今天标记为休息
    var dayType = Pay.inferDayType(today);
    if (dayType !== 'workday') return; // 周末/节假日不自动记
    var s = state.settings;
    var now = new Date();
    var nowMin = now.getHours() * 60 + now.getMinutes();
    var shiftInMin = hmToMin(s.shiftAMIn);
    if (shiftInMin === null) return;
    // 只在当天到达上班时间后自动开启（不回溯过去几天）
    if (nowMin < shiftInMin) return;
    state.records.push({
      id: uid(), date: today, in: s.shiftAMIn, out: '',
      breakMin: s.breakMin, otStartMin: s.otStartMin, dayType: 'auto', note: '', auto: true
    });
    save();
    renderHome(); renderRecords(); renderStats();
  }

  /* 下班打卡：点按钮后弹出确认弹窗，确认才收工 */
  function punch() {
    // 防手滑连点：400ms 内的重复点击忽略
    if (Date.now() - lastPunch < 400) return;
    lastPunch = Date.now();
    haptic(18);

    var today = Pay.dateKey();
    var rec = findRecord(today);

    // 没有记录（可能还没到上班时间）→ 提示或手动补记
    if (!rec) {
      toast('今天还没有上班记录，点「补记」手动填写');
      return;
    }

    // 进行中 → 弹确认弹窗
    if (!rec.out) {
      openClockOutConfirm(rec);
      return;
    }

    // 已收工 → 打开修改
    openSheet(rec);
    toast('今天已收工，改一下时间就好');
  }

  /* 下班确认弹层 */
  function openClockOutConfirm(rec) {
    var now = new Date();
    var hm = hhmm(now);
    // 预览：假设现在收工
    var tmp = {};
    for (var k in rec) if (Object.prototype.hasOwnProperty.call(rec, k)) tmp[k] = rec[k];
    tmp.out = hm;
    var c = Pay.calcRecord(tmp, state.settings);

    el('coTime').textContent = hm;
    el('coHours').textContent = Pay.durationText(c.minutes);
    el('coOt').textContent = c.otMinutes > 0 ? '加班 ' + Pay.durationText(c.otMinutes) : '无加班';
    el('coPay').textContent = Pay.money(c.pay);
    el('coBackdrop').hidden = false;
    document.body.classList.add('sheet-open');
    document.body.style.overflow = 'hidden';
  }

  function closeClockOutConfirm() {
    el('coBackdrop').hidden = true;
    document.body.classList.remove('sheet-open');
    document.body.style.overflow = '';
  }

  function confirmClockOut() {
    var today = Pay.dateKey();
    var rec = findRecord(today);
    if (!rec || rec.out) { closeClockOutConfirm(); return; }
    var now = new Date();
    rec.out = hhmm(now);
    if (typeof rec.breakMin !== 'number') rec.breakMin = state.settings.breakMin;
    if (typeof rec.otStartMin !== 'number') rec.otStartMin = state.settings.otStartMin;
    save();
    closeClockOutConfirm();
    var c = Pay.calcRecord(rec, state.settings);
    renderHome(); renderRecords(); renderStats();
    haptic(30);
    toast(c.otMinutes > 0
      ? '收工啦 · 加班 ' + Pay.durationText(c.otMinutes) + ' · 加班费 ' + Pay.money(c.pay)
      : '收工啦 · ' + Pay.durationText(c.minutes));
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
    el('btnRest').addEventListener('click', function () {
      var today = Pay.dateKey();
      var on = !isRestDay(today);
      setRestDay(today, on);
      if (on) {
        // 标记休息时，撤销今天自动生成的进行中记录（手动补记的不动）
        var autoRec = findRecord(today);
        if (autoRec && autoRec.auto && !autoRec.out) {
          state.records = state.records.filter(function (r) { return r !== autoRec; });
          save();
        }
        renderAll();
        toast('今天标记为休息，不自动记上班');
      } else {
        renderHome();
        toast('已取消休息，恢复自动上班');
      }
    });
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

    // 下班确认弹层
    el('coClose').addEventListener('click', closeClockOutConfirm);
    el('coCancel').addEventListener('click', closeClockOutConfirm);
    el('coConfirm').addEventListener('click', confirmClockOut);
    el('coBackdrop').addEventListener('click', function (e) {
      if (e.target === el('coBackdrop')) closeClockOutConfirm();
    });

    ['fDate', 'fIn', 'fOut', 'fBreak', 'fOtStart', 'fType'].forEach(function (id) {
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

    SHIFT_FIELDS.forEach(function (pair) {
      el(pair[0]).addEventListener('change', readSettingsForm);
    });

    // 套用班次：一键填入标准班次的上下班时间 + 中午休息
    el('btnApplyShift').addEventListener('click', function () {
      var s = state.settings;
      el('fIn').value = s.shiftAMIn;
      el('fOut').value = s.shiftPMOut;
      el('fBreak').value = Pay.shiftBreakMinutes(s);
      updatePreview();
      toast('已套用班次 ' + s.shiftAMIn + ' – ' + s.shiftPMOut);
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

    // 天气卡：点击切换城市
    el('weatherBox').addEventListener('click', function () {
      var cur = null;
      try { cur = localStorage.getItem('hourcat.city'); } catch (e) {}
      var idx = -1;
      for (var i = 0; i < WEATHER_CITIES.length; i++) {
        if (WEATHER_CITIES[i].name === cur) { idx = i; break; }
      }
      var next = WEATHER_CITIES[(idx + 1) % WEATHER_CITIES.length].name;
      try { localStorage.setItem('hourcat.city', next); } catch (e) {}
      toast('天气切换到 ' + next);
      fetchWeather();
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
    // 自动上班：到点后每秒检测一次，未记录则自动开启
    autoStartWork();

    var today = Pay.dateKey();
    var rec = findRecord(today);
    if (rec && rec.in && !rec.out) {
      // 上班中：只更新「已工作时长」等轻量字段，避免每秒整页重绘
      updateLiveClock(rec);
    } else {
      // 跨天时刷新一次首页
      var label = el('todayLabel');
      if (label && label.textContent !== dateLabel(today)) renderHome();
    }
  }

  /* 上班中：轻量更新已工作时长，不触发全量 renderHome */
  function updateLiveClock(rec) {
    var s = state.settings;
    var calc = calcLive(rec, s);
    var now = new Date();
    var clockSub = el('clockSub');
    if (clockSub) clockSub.textContent = rec.in + ' 自动上班 · 已 ' + Pay.durationText(calc.minutes);

    var stdMin = Pay.shiftDuration(s);
    var scale = Math.max(stdMin, calc.minutes, 1);
    var barNormal = el('barNormal');
    var barOt = el('barOt');
    if (barNormal) barNormal.style.width = (Math.min(calc.minutes, stdMin) / scale * 100) + '%';
    if (barOt) barOt.style.width = (Math.max(0, calc.minutes - stdMin) / scale * 100) + '%';
    var note = el('todayBarNote');
    if (note) note.textContent = Pay.durationText(calc.minutes) + ' / ' + Pay.durationText(stdMin);
    var right = el('todayBarRight');
    if (right) right.textContent = '今日 ' + Pay.money(calc.pay);
    var sh = el('statHours');
    if (sh) sh.textContent = Pay.durationText(calc.minutes);
    var shn = el('statHoursNote');
    if (shn) shn.textContent = calc.otMinutes > 0
      ? '加班 ' + Pay.durationText(calc.otMinutes) + ' · ×' + s.weekdayRate
      : '班次 ' + Pay.durationText(stdMin) + ' · ' + minToHM(s.otStartMin) + ' 起算加班';
    var sp = el('statPay');
    if (sp) sp.textContent = Pay.money(calc.pay);
  }

  function init() {
    load();
    paintIcons();
    setCat(el('brandMark'), 'girl-happy');
    setQuotes();
    bind();
    renderAll();
    var hash = (location.hash || '').replace('#', '');
    go(['home', 'records', 'stats', 'settings'].indexOf(hash) >= 0 ? hash : 'home');
    window.addEventListener('hashchange', function () {
      var h = (location.hash || '').replace('#', '');
      if (['home', 'records', 'stats', 'settings'].indexOf(h) >= 0) go(h);
    });
    setInterval(tick, 1000);

    // 天气：进入统计页/首次加载时获取
    fetchWeather();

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
