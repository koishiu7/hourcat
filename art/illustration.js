/* ============================================================
   工时娘 · 角色插画
   参考：猫耳帽 + 粉双马尾 + 海军蓝制服的少女
   矢量绘制，任意尺寸下线条都干净。
   mood: idle | happy | sleep
   ============================================================ */
(function (global) {
  var C = {
    hair: '#FFA9C6',
    hairDk: '#E8829F',
    hairHi: '#FFD8E6',
    skin: '#FFE8D8',
    skinDk: '#F3C6AD',
    navy: '#2A3358',
    navyDk: '#1C2340',
    yellow: '#FFC94A',
    white: '#FFFDF8',
    blush: '#FF8FA8',
    mouth: '#C9556E',
    eye: '#22304F',
    iris: '#4A7FB5'
  };

  /* 单只眼睛：眼白 + 虹膜 + 瞳孔 + 高光 + 上睫毛 */
  function eye(cx, mood) {
    if (mood === 'happy') {
      return '<path d="M' + (cx - 6) + ' 76 Q' + cx + ' 67 ' + (cx + 6) + ' 76" stroke="' + C.eye +
        '" stroke-width="4.4" fill="none" stroke-linecap="round"/>';
    }
    if (mood === 'sleep') {
      return '<path d="M' + (cx - 7) + ' 72 Q' + cx + ' 81 ' + (cx + 7) + ' 72" stroke="' + C.eye +
        '" stroke-width="3.8" fill="none" stroke-linecap="round"/>';
    }
    return '' +
      '<ellipse cx="' + cx + '" cy="73" rx="7.6" ry="9.2" fill="#FFFFFF"/>' +
      '<ellipse cx="' + cx + '" cy="74" rx="6" ry="7.6" fill="' + C.iris + '"/>' +
      '<ellipse cx="' + cx + '" cy="74.5" rx="3.2" ry="4.6" fill="' + C.eye + '"/>' +
      '<circle cx="' + (cx - 2.6) + '" cy="70" r="2.4" fill="#FFFFFF"/>' +
      '<circle cx="' + (cx + 2.4) + '" cy="78" r="1.2" fill="#FFFFFF" opacity=".75"/>' +
      '<path d="M' + (cx - 7.4) + ' 70.5 Q' + cx + ' 62.5 ' + (cx + 7.4) + ' 70.5" stroke="' + C.eye +
      '" stroke-width="2.6" fill="none" stroke-linecap="round"/>';
  }

  function mouth(mood) {
    if (mood === 'happy') {
      return '<path d="M53 85 Q60 96 67 85 Q60 89 53 85Z" fill="' + C.mouth + '"/>';
    }
    if (mood === 'sleep') {
      return '<ellipse cx="60" cy="88" rx="3.4" ry="2.8" fill="' + C.mouth + '"/>';
    }
    return '<path d="M56 86 Q60 90 64 86" stroke="' + C.mouth +
      '" stroke-width="2.6" fill="none" stroke-linecap="round"/>';
  }

  function hero(mood) {
    mood = mood || 'idle';
    return '<svg class="hero" viewBox="16 2 88 127" xmlns="http://www.w3.org/2000/svg" aria-hidden="true" focusable="false">' +
      /* 后发 */
      '<ellipse cx="60" cy="58" rx="37" ry="33" fill="' + C.hair + '"/>' +
      /* 双马尾：从耳侧垂下，末端收窄 */
      '<path d="M39 58 C28 66 22 84 23 100 C24 107 30 108 32 102 C36 92 34 80 43 70 Z" fill="' + C.hair + '"/>' +
      '<path d="M81 58 C92 66 98 84 97 100 C96 107 90 108 88 102 C84 92 86 80 77 70 Z" fill="' + C.hair + '"/>' +
      '<path d="M31 74 C27 82 26 91 27 98" stroke="' + C.hairDk + '" stroke-width="3.2" fill="none" stroke-linecap="round" opacity=".45"/>' +
      '<path d="M89 74 C93 82 94 91 93 98" stroke="' + C.hairDk + '" stroke-width="3.2" fill="none" stroke-linecap="round" opacity=".45"/>' +
      /* 发圈 */
      '<circle cx="33" cy="60" r="5" fill="' + C.yellow + '"/>' +
      '<circle cx="87" cy="60" r="5" fill="' + C.yellow + '"/>' +
      /* 脖子 */
      '<rect x="53" y="90" width="14" height="18" rx="6" fill="' + C.skinDk + '"/>' +
      /* 制服：圆肩，下摆收进画布 */
      '<path d="M52 94 C52 99 46 103 40 107 C33 112 30 119 30 128 L90 128 C90 119 87 112 80 107 C74 103 68 99 68 94 Z" fill="' + C.navy + '"/>' +
      /* 肩线，避免制服糊成一块 */
      '<path d="M44 106 C42 114 38 121 33 128 L30 128 C30 119 33 112 40 107 C41 107 42 106 44 106 Z" fill="' + C.navyDk + '" opacity=".45"/>' +
      '<path d="M76 106 C78 114 82 121 87 128 L90 128 C90 119 87 112 80 107 C79 107 78 106 76 106 Z" fill="' + C.navyDk + '" opacity=".45"/>' +
      /* 白衬衫 V 领 */
      '<path d="M53 92 L60 108 L67 92 L63 90 L60 99 L57 90 Z" fill="' + C.white + '"/>' +
      /* 黄领结 */
      '<path d="M54 96 L60 102 L66 96 L63 93 L57 93 Z" fill="' + C.yellow + '"/>' +
      /* 胸前口袋 + 纽扣 */
      '<rect x="65" y="114" width="8" height="6.5" rx="1.5" fill="' + C.navyDk + '" opacity=".5"/>' +
      '<circle cx="60" cy="120" r="2.2" fill="' + C.yellow + '"/>' +
      '<path d="M42 107 C40 115 37 122 33 128" stroke="' + C.navyDk + '" stroke-width="1.6" fill="none" opacity=".55"/>' +
      '<path d="M78 107 C80 115 83 122 87 128" stroke="' + C.navyDk + '" stroke-width="1.6" fill="none" opacity=".55"/>' +
      /* 脸 */
      '<ellipse cx="60" cy="70" rx="26" ry="27" fill="' + C.skin + '"/>' +
      /* 腮红 */
      '<ellipse cx="36" cy="82" rx="7" ry="4.4" fill="' + C.blush + '" opacity=".42"/>' +
      '<ellipse cx="84" cy="82" rx="7" ry="4.4" fill="' + C.blush + '" opacity=".42"/>' +
      /* 五官 */
      eye(47, mood) + eye(73, mood) + mouth(mood) +
      /* 刘海 */
      '<path d="M60 42 C38 42 33 56 35 70 C39 60 46 55 60 55 C74 55 81 60 85 70 C87 56 82 42 60 42 Z" fill="' + C.hair + '"/>' +
      '<path d="M43 49 C48 45 53 43 59 43" stroke="' + C.hairHi + '" stroke-width="3.6" fill="none" stroke-linecap="round" opacity=".85"/>' +
      /* 猫耳 */
      '<path d="M40 24 L33 4 L56 17 Z" fill="' + C.navy + '"/>' +
      '<path d="M80 24 L87 4 L64 17 Z" fill="' + C.navy + '"/>' +
      '<path d="M41 21 L38 10 L50 17 Z" fill="' + C.hair + '"/>' +
      '<path d="M79 21 L82 10 L70 17 Z" fill="' + C.hair + '"/>' +
      /* 帽身 */
      '<path d="M30 44 C30 22 43 10 60 10 C77 10 90 22 90 44 Z" fill="' + C.navy + '"/>' +
      /* 帽檐 */
      '<path d="M26 42 C26 38 30 38 34 38 L86 38 C90 38 94 38 94 42 C94 49 80 54 60 54 C40 54 26 49 26 42 Z" fill="' + C.navyDk + '"/>' +
      /* 帽徽 */
      '<circle cx="60" cy="29" r="6.4" fill="' + C.yellow + '"/>' +
      '<path d="M60 25.4 L61.5 28.4 L64.8 28.8 L62.4 31.1 L63 34.4 L60 32.8 L57 34.4 L57.6 31.1 L55.2 28.8 L58.5 28.4 Z" fill="' + C.navyDk + '"/>' +
      '</svg>';
  }

  global.Hero = {
    COLORS: C,
    render: hero
  };
})(typeof window !== 'undefined' ? window : globalThis);
