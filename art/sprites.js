/* ============================================================
   工时娘 · 像素素材源文件
   角色：海边少女（草帽 + 浅蓝长发 + 白色吊带裙）
   主题：夏日 / 海边 / 蓝色
   大图用程序化绘制（保证左右对称），小图标用 ASCII 手绘。
   1 个字符 = 1 像素，'.' = 透明，其余查 PALETTE。
   ============================================================ */
(function (global) {
  var PALETTE = {
    o: '#1B3A57', // 墨线（深海蓝）
    k: '#4A9FC8', // 头发（海水蓝）
    K: '#8AD3EC', // 头发高光（浅海）
    j: '#31748F', // 头发暗部
    s: '#FFE7D1', // 皮肤
    S: '#F1C3A2', // 皮肤暗部
    e: '#1B3A57', // 眼线
    u: '#2A7FA8', // 虹膜 / 主色海水蓝
    w: '#FFFFFF', // 白（眼高光 / 领口）
    a: '#FCFEFF', // 白裙
    n: '#B6E3F4', // 浅海水（裙摆 / 花边）
    h: '#FFE9B5', // 草帽麦秆
    H: '#E2BE7C', // 草帽暗部
    b: '#FF9A6B', // 珊瑚橙（点缀）
    y: '#FFD166', // 阳光黄
    p: '#FFB3BB', // 腮红
    m: '#D96A6A', // 嘴
    c: '#7FD8C4'  // 海玻璃绿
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

  /* ---------------- 海边少女 ----------------
     31 x 42 半身像，左右严格对称。mood: idle | happy | sleep
     纵向：帽冠 0-5 / 帽檐 6-7 / 刘海 8-13 / 脸 11-25 /
           眼睛 15-18 / 嘴 21 / 颈 25-27 / 身 27-38 / 裙摆 39-41
     绘制顺序：后发 → 脸 → 刘海 → 五官 → 裙子 → 帽子
     ------------------------------------------- */
  var GW = 31, GH = 42, CX = 15;

  function girl(mood) {
    var g = new Grid(GW, GH);

    /* --- 头发：整顶圆发 + 两侧垂发（窄，只框住脸） --- */
    g.row(8, CX - 9, CX + 9, 'k');        // 平顶，正好顶住帽檐
    g.row(9, CX - 8, CX + 8, 'k');
    g.ellipse(CX, 17.5, 9, 10, 'k');
    // 两侧垂发，末端斜切出尖
    g.rect(CX - 9, 16, CX - 8, 25, 'k');
    g.rect(CX + 8, 16, CX + 9, 25, 'k');
    g.set(CX - 9, 26, 'k'); g.set(CX - 8, 27, 'k');
    g.set(CX + 9, 26, 'k'); g.set(CX + 8, 27, 'k');
    // 顶部高光 + 发丝暗部
    g.row(9, CX - 5, CX - 3, 'K');
    g.row(10, CX - 7, CX - 7, 'K');
    g.row(16, CX - 9, CX - 9, 'j');
    g.row(17, CX - 9, CX - 9, 'j');
    g.row(16, CX + 9, CX + 9, 'j');
    g.row(17, CX + 9, CX + 9, 'j');

    /* --- 脖子 --- */
    g.rect(CX - 2, 24, CX + 2, 27, 'S');

    /* --- 身体：白色吊带裙，肩线从下巴下方开始 --- */
    var PROFILE = [6, 6, 7, 7, 8, 8, 9, 9, 9, 10, 10, 10]; // y=25..36
    for (var i = 0; i < PROFILE.length; i++) {
      g.row(25 + i, CX - PROFILE[i], CX + PROFILE[i], 'a');
    }
    g.row(37, CX - 10, CX + 10, 'a');
    g.row(38, CX - 10, CX + 10, 'a');
    // 裙摆荷叶边
    g.row(39, CX - 11, CX + 11, 'n');
    g.row(40, CX - 12, CX + 12, 'n');
    g.row(41, CX - 11, CX + 11, 'a');
    for (var x = CX - 10; x <= CX + 10; x += 5) g.set(x, 41, 'n');
    // 裙褶
    g.rect(CX - 5, 34, CX - 5, 38, 'n');
    g.rect(CX + 5, 34, CX + 5, 38, 'n');
    // 领口：脖子下的小三角
    g.row(28, CX - 2, CX + 2, 'S');
    g.row(29, CX - 1, CX + 1, 'S');
    // 领口一圈浅蓝滚边
    g.row(27, CX - 4, CX - 3, 'u');
    g.row(27, CX + 3, CX + 4, 'u');
    g.row(28, CX - 3, CX - 3, 'u');
    g.row(28, CX + 3, CX + 3, 'u');

    /* --- 脸 --- */
    g.ellipse(CX, 18, 6.2, 7.4, 's');

    /* --- 刘海：只在额前，头顶交给圆发 --- */
    g.row(11, CX - 6, CX + 6, 'k');
    g.row(12, CX - 7, CX + 7, 'k');
    g.row(13, CX - 7, CX - 4, 'k');
    g.row(13, CX + 4, CX + 7, 'k');
    g.row(13, CX - 1, CX + 1, 'k');
    g.row(14, CX - 7, CX - 6, 'k');
    g.row(14, CX + 6, CX + 7, 'k');

    /* --- 五官 --- */
    function eye(x0) {
      g.row(15, x0 + 1, x0 + 2, 'e');
      g.row(16, x0, x0, 'e'); g.set(x0 + 1, 16, 'w'); g.set(x0 + 2, 16, 'u'); g.set(x0 + 3, 16, 'e');
      g.row(17, x0, x0, 'e'); g.row(17, x0 + 1, x0 + 2, 'u'); g.row(17, x0 + 3, x0 + 3, 'e');
      g.row(18, x0 + 1, x0 + 2, 'e');
    }
    if (mood === 'sleep') {
      g.row(17, CX - 5, CX - 2, 'e');
      g.row(17, CX + 2, CX + 5, 'e');
      g.set(CX - 6, 16, 'e'); g.set(CX + 6, 16, 'e');
      g.row(21, CX - 1, CX + 1, 'm');
    } else if (mood === 'happy') {
      g.row(18, CX - 5, CX - 2, 'e');
      g.set(CX - 6, 17, 'e'); g.set(CX - 1, 17, 'e');
      g.row(18, CX + 2, CX + 5, 'e');
      g.set(CX + 6, 17, 'e'); g.set(CX + 1, 17, 'e');
      g.row(20, CX - 2, CX + 2, 'm');
      g.row(21, CX - 1, CX + 1, 'm');
      g.set(CX - 3, 20, 'm'); g.set(CX + 3, 20, 'm');
    } else {
      eye(CX - 5);   // 左眼 10..13
      eye(CX + 2);   // 右眼 17..20
      g.set(CX - 1, 21, 'm');
      g.set(CX + 1, 21, 'm');
      g.set(CX, 22, 'm');
    }

    // 腮红
    g.row(20, CX - 5, CX - 4, 'p');
    g.row(21, CX - 5, CX - 4, 'p');
    g.row(20, CX + 4, CX + 5, 'p');
    g.row(21, CX + 4, CX + 5, 'p');

    /* --- 草帽：小檐，只比头略宽 --- */
    g.row(0, CX - 4, CX + 4, 'h');
    g.row(1, CX - 6, CX + 6, 'h');
    for (var hy = 2; hy <= 4; hy++) g.row(hy, CX - 7, CX + 7, 'h');
    g.row(5, CX - 7, CX + 7, 'u');        // 帽带
    g.row(6, CX - 9, CX + 9, 'h');        // 帽檐
    g.row(7, CX - 10, CX + 10, 'h');
    g.row(7, CX - 10, CX - 9, 'H');
    g.row(7, CX + 9, CX + 10, 'H');

    return outline(g.rows(), 'o');
  }

  /* 小头像：用于顶栏 logo / 空状态 */
  function girlHead(mood) {
    return girl(mood).slice(0, 26);
  }

  /* ---------------- 小图标（ASCII 手绘） ---------------- */

  /* 冰棒：金钱单位 */
  var POPSICLE = [
    '................',
    '....oooooooo....',
    '...oNNNNNNNNo...',
    '...oNNNNNNNNo...',
    '...oNwwNNNwNo...',
    '...oNNNNNNNNo...',
    '...oNNNNwwwNo...',
    '...oNNNNNNNNo...',
    '....oooooooo....',
    '......oIIo......',
    '......oIIo......',
    '......oIIo......',
    '.......oo.......',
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

  /* 海浪（更宽的一条） */
  var SEA = [
    '..............................',
    '..............................',
    '...nnn...nnn...nnn...nnn...nn.',
    '..n...n.n...n.n...n.n...n.n...',
    '.n.....n.....n.....n.....n....',
    '..............................'
  ];

  /* 贝壳 */
  var SHELL = [
    '..............',
    '....oooooo....',
    '...oNNNNNNo...',
    '..oNNwNNwNNo..',
    '..oNNwNNwNNo..',
    '.oNNNwNNwNNNo.',
    '.oNNNwNNwNNNo.',
    '.oNNNNNNNNNNo.',
    '..oNNNNNNNNo..',
    '...oNNNNNNo...',
    '....oooooo....',
    '..............'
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
    sea: SEA,
    shell: SHELL,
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
