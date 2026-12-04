/* 端到端交互测试：驱动真实 Chrome 跑一遍打卡 / 补记 / 统计 / 设置流程。
   前置：python -m http.server 8765 + Chrome --remote-debugging-port=9222
   用法：node tools/e2e.mjs [baseUrl] */
import { writeFileSync, mkdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { connect } from './cdp.mjs';

const Pay = createRequire(import.meta.url)('../assets/pay.js');
const BASE = process.argv[2] || 'http://127.0.0.1:8765';
const S = { baseSalary: 5000, otBase: 2350, monthDays: 21.75, stdHours: 8, weekdayRate: 1.5, weekendRate: 2, holidayRate: 3, breakMin: 60 };

/* 动态取日期，避免测试写死某一天 */
const now = new Date();
const pad = (n) => String(n).padStart(2, '0');
const todayKey = `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`;
const monthKey = todayKey.slice(0, 7);

function findDay(dow, exclude) {
  const [y, m] = monthKey.split('-').map(Number);
  for (let d = 1; d <= 31; d++) {
    const dt = new Date(y, m - 1, d);
    if (dt.getMonth() !== m - 1) break;
    const key = `${y}-${pad(m)}-${pad(d)}`;
    if (dt.getDay() === dow && key !== exclude) return key;
  }
  return null;
}

const satKey = findDay(6, todayKey);
const payToday = Pay.calcRecord({ date: todayKey, in: '09:00', out: '20:30', breakMin: 60, dayType: 'auto' }, S).pay;
const paySat = Pay.calcRecord({ date: satKey, in: '10:00', out: '18:00', breakMin: 60, dayType: 'auto' }, S).pay;

const shots = [];
let pass = 0;
let fail = 0;

function assert(name, cond, detail = '') {
  if (cond) { pass++; console.log('  ✓ ' + name); }
  else { fail++; console.log('  ✗ ' + name + (detail ? ' → ' + detail : '')); }
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const cdp = await connect();

await cdp.send('Page.enable');
await cdp.send('Runtime.enable');
await cdp.send('Page.addScriptToEvaluateOnNewDocument', {
  source: `window.__errs = []; addEventListener('error', (e) => __errs.push(e.message));
           addEventListener('unhandledrejection', (e) => __errs.push(String(e.reason)));`
});

async function shot(name) {
  const { data } = await cdp.send('Page.captureScreenshot', { format: 'png' });
  mkdirSync('.shots', { recursive: true });
  const path = `.shots/${name}.png`;
  writeFileSync(path, Buffer.from(data, 'base64'));
  shots.push(path);
}

const ev = (expr) => cdp.evaluate(expr);
const click = (sel) => ev(`document.querySelector(${JSON.stringify(sel)}).click()`);
const text = (sel) => ev(`document.querySelector(${JSON.stringify(sel)}).textContent.trim()`);
const setVal = (sel, v) => ev(`(() => {
  const el = document.querySelector(${JSON.stringify(sel)});
  el.value = ${JSON.stringify(String(v))};
  el.dispatchEvent(new Event('input', { bubbles: true }));
  el.dispatchEvent(new Event('change', { bubbles: true }));
  return el.value;
})()`);

async function boot(clear) {
  await cdp.send('Page.navigate', { url: BASE + '/index.html#home' });
  await sleep(700);
  if (clear) {
    // 清掉旧 Service Worker 与缓存，避免测到上一次的旧脚本
    await ev(`(async () => {
      localStorage.clear();
      if (navigator.serviceWorker) {
        const rs = await navigator.serviceWorker.getRegistrations();
        await Promise.all(rs.map((r) => r.unregister()));
      }
      if (window.caches) {
        const ks = await caches.keys();
        await Promise.all(ks.map((k) => caches.delete(k)));
      }
      return true;
    })()`);
    await cdp.send('Page.reload', { ignoreCache: true });
    await sleep(900);
  }
}

console.log('\n[1] 空状态');
await boot(true);
assert('按钮显示「上班打卡」', (await text('#btnPunch')) === '上班打卡', await text('#btnPunch'));
assert('状态显示「未打卡」', (await text('#todayPill')) === '未打卡');
assert('首页角色使用用户原图裁切', (await ev(`(() => {
  const img = document.querySelector('#catFloat img.hero');
  return !!img && img.getAttribute('src') === 'assets/steam-girl.png' && img.complete && img.naturalWidth === 169;
})()`)) === true);
await shot('e2e-home-empty');

await click('.tab[data-go="records"]');
await sleep(200);
assert('空列表有引导文案', (await ev(`document.querySelector('#recList .empty') !== null`)));
await click('.tab[data-go="home"]');
await sleep(150);

console.log('\n[2] 打卡');
await click('#btnPunch');
await sleep(300);
assert('打卡后变为「上班中」', (await text('#todayPill')) === '上班中', await text('#todayPill'));
assert('按钮变为「下班打卡」', (await text('#btnPunch')) === '下班打卡');
assert('副标题显示上班时间', (await text('#clockSub')).includes('上班'), await text('#clockSub'));
await sleep(300);
await click('#btnPunch');
await sleep(350);
assert('下班后变为「已收工」', (await text('#todayPill')) === '已收工', await text('#todayPill'));
assert('按钮变为「今天已收工」', (await text('#btnPunch')) === '今天已收工');
await shot('e2e-home-done');

console.log('\n[3] 修改今日时间 → 加班费');
await click('#btnEditToday');
await sleep(200);
assert('弹层打开', (await ev(`document.querySelector('#sheetBackdrop').hidden`)) === false);
await setVal('#fIn', '09:00');
await setVal('#fOut', '20:30');
await setVal('#fBreak', '60');
await sleep(150);
const preview = await text('#fPreview');
assert('预览显示时长 ' + Pay.durationText(630), preview.includes(Pay.durationText(630)), preview);
assert('预览显示金额 ' + Pay.money(payToday), preview.includes(Pay.money(payToday)), preview);
await shot('e2e-sheet');
await ev(`document.querySelector('#sheetForm').requestSubmit()`);
await sleep(350);
assert('弹层关闭', (await ev(`document.querySelector('#sheetBackdrop').hidden`)) === true);
assert('今日加班费 ' + Pay.money(payToday), (await text('#statPay')) === Pay.money(payToday), await text('#statPay'));
assert('进度条出现加班段', (await ev(`parseFloat(document.querySelector('#barOt').style.width) > 0`)) === true);

console.log('\n[4] 记录列表');
await click('.tab[data-go="records"]');
await sleep(200);
assert('列表有 1 条', (await ev(`document.querySelectorAll('#recList .rec').length`)) === 1);
assert('行内显示时段', (await text('#recList .rec-time')) === '09:00 → 20:30', await text('#recList .rec-time'));
assert('节假日触发卡已渲染', (await ev(`(() => {
  const card = document.querySelector('#holidayCard');
  return card && (card.querySelector('.holiday-row') !== null || card.querySelector('.holiday-empty') !== null);
})()`)) === true);
await shot('e2e-records');

console.log('\n[5] 补记周末');
await click('#btnAdd');
await sleep(200);
await setVal('#fDate', satKey);
await setVal('#fIn', '10:00');
await setVal('#fOut', '18:00');
await setVal('#fBreak', '60');
await sleep(150);
const p2 = await text('#fPreview');
assert('周末预览 ' + Pay.money(paySat), p2.includes(Pay.money(paySat)), p2);
assert('周末标签正确', p2.includes('周末'), p2);
await ev(`document.querySelector('#sheetForm').requestSubmit()`);
await sleep(350);
await click('.tab[data-go="records"]');
await sleep(150);
assert('列表有 2 条', (await ev(`document.querySelectorAll('#recList .rec').length`)) === 2);
await click('.tab[data-go="stats"]');
await sleep(200);
const gross = Pay.money(5000 + payToday + paySat);
assert('统计应发 ' + gross, (await text('#payBig')) === gross, await text('#payBig'));
assert('图表画出 2 根柱', (await ev(`document.querySelectorAll('#chart .col:not(.empty)').length`)) === 2);
await shot('e2e-stats');

console.log('\n[6] 设置改加班基数');
await click('.tab[data-go="settings"]');
await sleep(200);
await setVal('#inOtBase', '2500');
await sleep(250);
const hint = await text('#rateHint');
assert('时薪随基数更新为 ¥14.37', hint.includes('¥14.37'), hint);
await click('.tab[data-go="home"]');
await sleep(150);
assert('首页时薪同步', (await text('#rateNow')).includes('¥14.37'), await text('#rateNow'));
await sleep(2300);
await shot('e2e-home-settings');

console.log('\n[7] 控制台错误');
const errs = await ev('window.__errs || []');
assert('无 JS 报错', errs.length === 0, JSON.stringify(errs));

console.log(`\n结果：${pass} 通过 / ${fail} 失败`);
console.log('截图：' + shots.join(', '));
cdp.close();
process.exit(fail ? 1 : 0);
