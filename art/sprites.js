/* ============================================================
   工时喵 · 像素素材源文件
   每个 sprite 都是纯 ASCII 像素图，1 个字符 = 1 像素。
   '.' = 透明，其余字符查 PALETTE。
   修改这里，app 与 art/preview.html 会同步生效。
   ============================================================ */
(function (global) {
  var PALETTE = {
    o: '#3B3350', // 墨线
    w: '#FFF3DF', // 猫毛
    p: '#FFB6C8', // 耳朵内侧
    e: '#2F2A3F', // 眼睛
    b: '#FFA8BC', // 腮红
    m: '#3B3350', // 嘴
    y: '#FFD98E', // 小鱼干黄
    r: '#FF8FA3', // 桃粉
    c: '#8FDCC0', // 薄荷
    s: '#F0DFC4'  // 阴影
  };

  /* 20 x 18 的猫头，左右严格对称 */
  var CAT = [
    '....................',
    '....oo........oo....',
    '...oppo......oppo...',
    '..oppppo....oppppo..',
    '..oppppo....oppppo..',
    '..oooooooooooooooo..',
    '.owwwwwwwwwwwwwwwwo.',
    '.owwwwwwwwwwwwwwwwo.',
    '.owwwwwwwwwwwwwwwwo.',
    '.owwweewwwwwweewwwo.',
    '.owwweewwwwwweewwwo.',
    '.owwwwwwwwwwwwwwwwo.',
    '.owbbwwwwmmwwwwbbwo.',
    '.owwwwwwwwwwwwwwwwo.',
    '.owwwwwwwwwwwwwwwwo.',
    '..oooooooooooooooo..',
    '....................',
    '....................'
  ];

  /* 把某一行替换掉，保持其余行不变 */
  function withRows(base, patch) {
    var out = base.slice();
    for (var i = 0; i < out.length; i++) {
      if (patch[i] !== undefined) out[i] = patch[i];
    }
    return out;
  }

  var SPRITES = {
    /* 发呆猫：默认状态 */
    cat: CAT,

    /* 开心猫：眯眼 + 大笑，用于打卡成功 / 空状态 */
    'cat-happy': withRows(CAT, {
      9: '.owweeewwwwwweeewwo.',
      10: '.owwwwwwwwwwwwwwwwo.',
      11: '.owwwwwwwwwwwwwwwwo.',
      12: '.owbbwwwmmmmwwwbbwo.'
    }),

    /* 睡猫：闭眼，用于「还没打卡」的安静状态 */
    'cat-sleep': withRows(CAT, {
      9: '.owwwwwwwwwwwwwwwwo.',
      10: '.owweeewwwwwweeewwo.',
      11: '.owwwwwwwwwwwwwwwwo.',
      12: '.owbbwwwwmmwwwwbbwo.'
    }),

    /* 小鱼干：货币单位 */
    fish: [
      '................',
      '................',
      '.....oooo.......',
      '..oooyyyyooo....',
      '.oyyyyyyyyyo.o..',
      'oyyyeyyyyyyyooo.',
      'oyyyyyyyyyyyooo.',
      '.oyyyyyyyyyo.o..',
      '..oooyyyyooo....',
      '.....oooo.......',
      '................',
      '................'
    ],

    /* 闪光：装饰 */
    spark: [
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
    ]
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
