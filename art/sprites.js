/* ============================================================
   工时娘 · 像素素材源文件
   角色：夏日祭少女（草帽 + 吊带裙 + 冰棒）
   大图用程序化绘制（保证左右对称），小图标用 ASCII 手绘。
   1 个字符 = 1 像素，'.' = 透明，其余查 PALETTE。
   ============================================================ */
(function (global) {
  var PALETTE = {
    o: '#28304C', // 墨线（海军蓝）
    k: '#F49AC1', // 头发（粉）
    K: '#FFC6DE', // 头发高光
    s: '#FFE0C8', // 皮肤
    S: '#F2BF9F', // 皮肤暗部
    e: '#28304C', // 眼睛
    w: '#FFF8F0', // 白（衬衫 / 眼高光）
    b: '#FF5C9E', // 荧光粉（主色）
    a: '#2B3358', // 海军蓝（外套 / 帽子）
    n: '#6F7BC4', // 蓝紫（暗部 / 裙）
    p: '#FF9EB8', // 腮红
    m: '#C9527A', // 嘴
    h: '#FFC94A', // 暖黄（帽檐 / 纽扣）
    H: '#E0A82F', // 暖黄暗部
    i: '#FF8FB0', // 浅粉
    I: '#E8B77E', // 牛皮纸
    y: '#FFD166', // 阳光黄
    u: '#7FC8F8'  // 天蓝
  };

  /* ---------------- 栅格画笔 ---------------- */
  function Grid(w, h, fill) {
    this.w = w;
    this.h = h;
    this.g = [];
    for (var y = 0; y < h; y++) {
      var row = [];
      for (var x = 0; x < w; x++) row.push(fill || '.');
      this.g.push(row);
    }
  }
  Grid.prototype.set = function (x, y, ch) {
    x = Math.round(x); y = Math.round(y);
    if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.g[y][x] = ch;
  };
  Grid.prototype.get = function (x, y) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return '.';
    return this.g[y][x];
  };
  Grid.prototype.rect = function (x0, y0, x1, y1, ch) {
    for (var y = y0; y <= y1; y++) for (var x = x0; x <= x1; x++) this.set(x, y, ch);
    return this;
  };
  Grid.prototype.row = function (y, x0, x1, ch) { return this.rect(x0, y, x1, y, ch); };
  Grid.prototype.ellipse = function (cx, cy, rx, ry, ch) {
    for (var y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) {
      for (var x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
        var dx = (x - cx) / (rx + 0.001);
        var dy = (y - cy) / (ry + 0.001);
        if (dx * dx + dy * dy <= 1) this.set(x, y, ch);
      }
    }
    return this;
  };
  Grid.prototype.rows = function () {
    return this.g.map(function (r) { return r.join(''); });
  };

  /* 只在空白格与实心相邻处描一圈墨线，得到干净的像素剪影 */
  function outline(rows, ch) {
    var h = rows.length, w = rows[0].length;
    var src = rows.map(function (r) { return r.split(''); });
    var out = rows.map(function (r) { return r.split(''); });
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (src[y][x] !== '.') continue;
        var hit = false;
        if (y > 0 && src[y - 1][x] !== '.' && src[y - 1][x] !== ch) hit = true;
        if (y < h - 1 && src[y + 1][x] !== '.' && src[y + 1][x] !== ch) hit = true;
        if (x > 0 && src[y][x - 1] !== '.' && src[y][x - 1] !== ch) hit = true;
        if (x < w - 1 && src[y][x + 1] !== '.' && src[y][x + 1] !== ch) hit = true;
        if (hit) out[y][x] = ch;
      }
    }
    return out.map(function (r) { return r.join(''); });
  }

  /* ---------------- 快递少女 ----------------
     27 x 34 半身像，左右严格对称。mood: idle | happy | sleep
     纵向：猫耳 0-2 / 帽身 3-7 / 帽檐 8-9 / 刘海 10-11 /
           脸 12-22 / 领口 23-24 / 外套 25-30 / 裙子 31-33
     ------------------------------------------- */
  var GW = 27, GH = 34, CX = 13;

  function girl(mood) {
    var g = new Grid(GW, GH);

    // 双马尾（垂到胸口）
    g.ellipse(4.6, 17, 2.6, 6.2, 'k');
    g.ellipse(21.4, 17, 2.6, 6.2, 'k');
    g.ellipse(4.6, 14, 1.5, 1.6, 'K');
    g.ellipse(21.4, 14, 1.5, 1.6, 'K');

    // 后发
    g.ellipse(CX, 18, 7, 6.4, 'k');

    // 脖子
    g.rect(CX - 2, 21, CX + 2, 24, 'S');

    // 外套（海军蓝）+ 粉裙
    g.row(24, CX - 6, CX + 6, 'a');
    for (var y = 25; y <= 30; y++) g.row(y, CX - 8, CX + 8, 'a');
    // 袖缝与下摆，避免外套糊成一整块
    g.rect(CX - 6, 26, CX - 6, 30, 'n');
    g.rect(CX + 6, 26, CX + 6, 30, 'n');
    g.row(30, CX - 8, CX + 8, 'n');
    // 领口的粉色蝴蝶结
    g.row(25, CX - 1, CX + 1, 'b');
    for (var y2 = 31; y2 <= 33; y2++) {
      g.row(y2, CX - (9 + (y2 - 31)), CX + (9 + (y2 - 31)), 'b');
    }
    // 门襟 + 白色衬衫领（V 领）
    g.rect(CX, 25, CX, 30, 'n');
    g.row(23, CX - 3, CX - 2, 'w');
    g.row(23, CX + 2, CX + 3, 'w');
    g.row(24, CX - 2, CX - 1, 'w');
    g.row(24, CX + 1, CX + 2, 'w');

    // 脸
    g.ellipse(CX, 17, 6, 5.4, 's');
    // 刘海
    g.row(10, CX - 6, CX + 6, 'k');
    g.row(11, CX - 6, CX + 6, 'k');
    g.rect(CX - 6, 12, CX - 6, 20, 'k');
    g.rect(CX + 6, 12, CX + 6, 20, 'k');
    g.row(12, CX - 5, CX - 4, 'k');
    g.row(12, CX + 4, CX + 5, 'k');

    // 五官
    if (mood === 'sleep') {
      g.row(17, CX - 4, CX - 3, 'e');
      g.row(17, CX + 3, CX + 4, 'e');
      g.row(20, CX - 1, CX + 1, 'm');
    } else if (mood === 'happy') {
      g.set(CX - 5, 17, 'e'); g.set(CX - 3, 17, 'e'); g.row(18, CX - 4, CX - 4, 'e');
      g.set(CX + 5, 17, 'e'); g.set(CX + 3, 17, 'e'); g.row(18, CX + 4, CX + 4, 'e');
      g.row(19, CX - 2, CX + 2, 'm');
      g.row(20, CX - 1, CX + 1, 'm');
    } else {
      g.rect(CX - 4, 16, CX - 4, 18, 'e');
      g.rect(CX + 4, 16, CX + 4, 18, 'e');
      g.set(CX - 3, 16, 'w');
      g.set(CX + 3, 16, 'w');
      g.row(20, CX - 1, CX + 1, 'm');
    }
    // 腮红
    g.row(19, CX - 5, CX - 4, 'p');
    g.row(20, CX - 5, CX - 4, 'p');
    g.row(19, CX + 4, CX + 5, 'p');
    g.row(20, CX + 4, CX + 5, 'p');

    // 猫耳帽：耳朵 → 帽身 → 帽檐 → 帽徽
    g.set(CX - 6, 0, 'a');
    g.row(1, CX - 7, CX - 5, 'a');
    g.row(2, CX - 8, CX - 4, 'a');
    g.set(CX - 6, 1, 'i');
    g.row(2, CX - 7, CX - 5, 'i');
    g.set(CX + 6, 0, 'a');
    g.row(1, CX + 5, CX + 7, 'a');
    g.row(2, CX + 4, CX + 8, 'a');
    g.set(CX + 6, 1, 'i');
    g.row(2, CX + 5, CX + 7, 'i');
    g.row(3, CX - 4, CX + 4, 'a');
    g.row(4, CX - 5, CX + 5, 'a');
    g.rect(CX - 6, 5, CX + 6, 7, 'a');
    g.row(7, CX - 6, CX + 6, 'h');
    g.row(8, CX - 9, CX + 9, 'a');
    g.row(9, CX - 10, CX + 10, 'a');
    g.row(9, CX - 10, CX - 10, 'h');
    g.row(9, CX + 10, CX + 10, 'h');
    // 帽徽
    g.rect(CX - 1, 5, CX + 1, 6, 'h');
    // 发圈（扎住双马尾）
    g.row(11, 2, 6, 'h');
    g.row(11, 20, 24, 'h');

    return outline(g.rows(), 'o');
  }

  /* 小头像：用于顶栏 logo / 空状态 */
  function girlHead(mood) {
    return girl(mood).slice(0, 25);
  }

  /* ---------------- 小图标（ASCII 手绘） ---------------- */

  /* 冰棒：金钱单位 */
  var POPSICLE = [
    '................',
    '................',
    '....oooooooo....',
    '...oiiiiiiiio...',
    '...oiwwiiiWi o..',
    '...oiiiiiiiio...',
    '...oiiiiiwwiio..',
    '...oiiiiiiiio...',
    '...oiiiiiiiio...',
    '....oooooooo....',
    '......oIIo......',
    '......oIIo......',
    '.......oo.......',
    '................',
    '................',
    '................'
  ];

  /* 太阳：夏日装饰 */
  var SUN = [
    '................',
    '.......yy.......',
    '.......yy.......',
    '..y....yy....y..',
    '...y..yyyy..y...',
    '....yyyyyyyy....',
    '.y..yyyyyyyy..y.',
    '..yyyyyyyyyyyy..',
    '..yyyyyyyyyyyy..',
    '.y..yyyyyyyy..y.',
    '....yyyyyyyy....',
    '...y..yyyy..y...',
    '..y....yy....y..',
    '.......yy.......',
    '.......yy.......',
    '................'
  ];

  /* 浪花：装饰 */
  var WAVE = [
    '................',
    '................',
    '..n...n...n...n.',
    '.n..n...n...n...',
    'n..n..n...n..n..',
    '.nn..nn...nn.n..',
    '................',
    '................'
  ];

  /* 闪光 */
  var SPARK = [
    '............',
    '.....yy.....',
    '.....yy.....',
    '...y.yy.y...',
    '....yyyy....',
    '..yyyyyyyy..',
    '....yyyy....',
    '...y.yy.y...',
    '.....yy.....',
    '.....yy.....',
    '............',
    '............'
  ];

  var SPRITES = {
    girl: girl('idle'),
    'girl-happy': girl('happy'),
    'girl-sleep': girl('sleep'),
    'girl-head': girlHead('idle'),
    'girl-head-happy': girlHead('happy'),
    'girl-head-sleep': girlHead('sleep'),
    popsicle: POPSICLE,
    sun: SUN,
    wave: WAVE,
    spark: SPARK
  };

  function px(rows, palette, extra) {
    palette = palette || PALETTE;
    var h = rows.length;
    var w = 0;
    for (var i = 0; i < h; i++) w = Math.max(w, rows[i].length);
    var rects = '';
    for (var y = 0; y < h; y++) {
      var row = rows[y];
      var x = 0;
      while (x < row.length) {
        var ch = row.charAt(x);
        if (ch === '.' || ch === ' ') { x++; continue; }
        var run = 1;
        while (x + run < row.length && row.charAt(x + run) === ch) run++;
        var color = palette[ch];
        if (color) {
          rects += '<rect x="' + x + '" y="' + y + '" width="' + run + '" height="1" fill="' + color + '"/>';
        }
        x += run;
      }
    }
    return '<svg class="pixel" viewBox="0 0 ' + w + ' ' + h + '" shape-rendering="crispEdges" aria-hidden="true" focusable="false"' +
      (extra ? ' ' + extra : '') + '>' + rects + '</svg>';
  }

  /* 校验：所有行等宽，方便以后改图时自查 */
  function audit() {
    var problems = [];
    Object.keys(SPRITES).forEach(function (name) {
      var rows = SPRITES[name];
      var w = rows[0].length;
      rows.forEach(function (row, i) {
        if (row.length !== w) problems.push(name + ' 第 ' + i + ' 行宽度 ' + row.length + '，应为 ' + w);
      });
    });
    return problems;
  }

  global.Pixel = {
    PALETTE: PALETTE,
    SPRITES: SPRITES,
    render: function (name, extra) {
      var rows = SPRITES[name];
      if (!rows) return '';
      return px(rows, PALETTE, extra);
    },
    raw: px,
    audit: audit
  };
})(typeof window !== 'undefined' ? window : globalThis);
