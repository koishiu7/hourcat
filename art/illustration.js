/* ============================================================
   工时娘 · 用户提供的原图角色
   直接使用 Steam 夏日活动参考图的裁切版本，不重绘、不改造。
   保留 render(mood) 接口以兼容现有页面；所有状态均显示同一张原图。
   ============================================================ */
(function (global) {
  function hero() {
    return '<img class="hero hero-photo" src="assets/steam-girl.png" alt="" draggable="false">';
  }

  global.Hero = { render: hero };
})(typeof window !== 'undefined' ? window : globalThis);
