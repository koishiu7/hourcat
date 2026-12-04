import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
// 先加载日历数据，供 pay.js 的 inferDayType 使用
globalThis.Calendar = require('../assets/calendar.js');
const Pay = require('../assets/pay.js');

const S = { baseSalary: 5000, otBase: 2300, monthDays: 21.75, stdHours: 8, weekdayRate: 1.5, weekendRate: 2, holidayRate: 3, breakMin: 60, otStartMin: 18 * 60, otUnitMin: 30, shiftAMIn: '09:00', shiftAMOut: '12:00', shiftPMIn: '13:00', shiftPMOut: '18:00' };
const RATE = 2300 / 21.75 / 8; // 13.2183908...

const rec = (date, tin, tout, extra = {}) => Object.assign({ date, in: tin, out: tout, breakMin: 60, dayType: 'auto' }, extra);

test('时薪 = 2300 ÷ 21.75 ÷ 8', () => {
  assert.ok(Math.abs(Pay.hourlyRate(S) - RATE) < 1e-9);
  assert.equal(Pay.hourlyRate(S).toFixed(2), '13.22');
});

test('底薪与倍数可被设置覆盖', () => {
  const s = Pay.normalizeSettings({ baseSalary: '6000', otBase: '2500', weekdayRate: '1.5' });
  assert.equal(s.baseSalary, 6000);
  assert.equal(s.otBase, 2500);
  assert.equal(s.monthDays, 21.75); // 未填 -> 默认
  assert.equal(Pay.hourlyRate(s).toFixed(4), (2500 / 174).toFixed(4));
});

test('坏数据回落到默认值', () => {
  const s = Pay.normalizeSettings({ monthDays: 0, stdHours: -1, breakMin: 'abc', otBase: null });
  assert.equal(s.monthDays, 21.75);
  assert.equal(s.stdHours, 8);
  assert.equal(s.breakMin, 60);
  assert.equal(s.otBase, 2300);
});

test('工作日满 8 小时：不计加班费', () => {
  const c = Pay.calcRecord(rec('2026-12-01', '09:00', '18:00'), S);
  assert.equal(c.type, 'workday');
  assert.equal(c.minutes, 480);
  assert.equal(c.otMinutes, 0);
  assert.equal(c.pay, 0);
});

test('工作日 18:00 后加班：18:00→20:30 = 2.5h ×1.5', () => {
  const c = Pay.calcRecord(rec('2026-12-01', '09:00', '20:30'), S);
  assert.equal(c.minutes, 630);
  assert.equal(c.otMinutes, 150);
  assert.equal(c.pay, 49.57);
});

test('加班不足 30 分钟不计：18:00→18:20 = 0 加班', () => {
  // 09:00 上班，18:20 下班，加班 20 分钟不足 30 分钟单位，不计
  const c = Pay.calcRecord(rec('2026-12-01', '09:00', '18:20'), S);
  assert.equal(c.otMinutes, 0);
  assert.equal(c.pay, 0);
});

test('加班按 30 分钟取整：18:00→18:50 = 50 分钟 → 30 分钟', () => {
  // 50 分钟向下取整到 30 分钟
  const c = Pay.calcRecord(rec('2026-12-01', '09:00', '18:50'), S);
  assert.equal(c.otMinutes, 30);
  assert.equal(c.pay, 9.91); // 0.5h × 1.5 × 13.22
});

test('18:30 才打卡：加班起点 18:30 → 21:00 = 2.5h', () => {
  // 用户手动把加班起点设为 18:30，下班 21:00
  const c = Pay.calcRecord(rec('2026-12-01', '07:50', '21:00', { breakMin: 90, otStartMin: 18 * 60 + 30 }), Pay.normalizeSettings({}));
  assert.equal(c.otMinutes, 150);
});

test('周六 7 小时：全额 ×2', () => {
  const c = Pay.calcRecord(rec('2026-12-05', '10:00', '18:00'), S);
  assert.equal(c.type, 'weekend');
  assert.equal(c.hours, 7);
  assert.equal(c.pay, 185.06);
});

test('法定节假日 8 小时：×3', () => {
  const c = Pay.calcRecord(rec('2026-12-01', '09:00', '18:00', { dayType: 'holiday' }), S);
  assert.equal(c.pay, 317.24);
});

test('跨夜班 22:00 → 06:00 计 8 小时', () => {
  const c = Pay.calcRecord(rec('2026-12-02', '22:00', '06:00', { breakMin: 0 }), S);
  assert.equal(c.overnight, true);
  assert.equal(c.minutes, 480);
});

test('休息时长从工时里扣掉，且不会扣成负数', () => {
  assert.equal(Pay.calcRecord(rec('2026-12-01', '09:00', '12:00'), S).minutes, 120); // 3h - 1h
  assert.equal(Pay.calcRecord(rec('2026-12-01', '09:00', '09:30'), S).minutes, 0);
  assert.equal(Pay.calcRecord(rec('2026-12-01', '09:00', '09:00'), S).minutes, 0);
});

test('没有下班时间 -> 0 小时（进行中）', () => {
  const c = Pay.calcRecord({ date: '2026-12-01', in: '09:00', out: '', breakMin: 60 }, S);
  assert.equal(c.minutes, 0);
  assert.equal(c.pay, 0);
});

test('月度汇总：底薪 + 各类加班费', () => {
  const records = [
    rec('2026-12-01', '09:00', '20:30'),                    // 平日 10.5h，加班 2.5h
    rec('2026-12-05', '10:00', '18:00'),                    // 周六 7h
    rec('2026-12-06', '12:00', '16:00', { breakMin: 0 }),   // 周日 4h
    rec('2026-11-30', '09:00', '18:00')                     // 上个月，不应计入
  ];
  const sum = Pay.summarize(records, '2026-12', S);
  assert.equal(sum.totals.days, 3);
  assert.equal(sum.totals.minutes, 1290);       // 21.5h
  assert.equal(sum.totals.workdayOtMinutes, 150);
  assert.equal(sum.totals.weekendMinutes, 660); // 7h + 4h
  assert.equal(sum.totals.pay, 340.38);
  assert.equal(sum.gross, 5340.38);
  assert.equal(sum.list[0].rec.date, '2026-12-06'); // 按日期倒序
});

test('金额格式', () => {
  assert.equal(Pay.money(0), '¥0.00');
  assert.equal(Pay.money(13.5), '¥13.50');
  assert.equal(Pay.money(5347.78), '¥5,347.78');
  assert.equal(Pay.money(1234567.891), '¥1,234,567.89');
  assert.equal(Pay.money(-5), '-¥5.00');
});

test('时长格式', () => {
  assert.equal(Pay.durationText(0), '0h00');
  assert.equal(Pay.durationText(59), '0h59');
  assert.equal(Pay.durationText(630), '10h30');
  assert.equal(Pay.durationText(1440), '24h00');
});

test('时间解析', () => {
  assert.equal(Pay.toMinutes('9:05'), 545);
  assert.equal(Pay.toMinutes('24:00'), 1440);
  assert.equal(Pay.toMinutes('24:30'), null);
  assert.equal(Pay.toMinutes('9:5'), null);
  assert.equal(Pay.toMinutes('abc'), null);
  assert.equal(Pay.toMinutes(''), null);
});

test('日期推断：周六日算周末', () => {
  assert.equal(Pay.inferDayType('2026-12-03'), 'workday'); // 周四
  assert.equal(Pay.inferDayType('2026-12-05'), 'weekend'); // 周六
  assert.equal(Pay.inferDayType('2026-12-06'), 'weekend'); // 周日
});

test('法定节假日自动识别为 ×3', () => {
  // 2026-10-01 国庆（周四），应判为节假日而非工作日
  assert.equal(Pay.inferDayType('2026-10-01'), 'holiday');
  // 春节 2026-02-17 是周二，应判为节假日
  assert.equal(Pay.inferDayType('2026-02-17'), 'holiday');
  // 节假日全天 8h ×3
  const c = Pay.calcRecord(rec('2026-10-01', '09:00', '17:00', { breakMin: 0 }), S);
  assert.equal(c.type, 'holiday');
  assert.equal(c.otMinutes, 480);
  assert.equal(c.pay, 317.24);
});

test('调休补班日按正常工作日计', () => {
  // 2026-02-14 是春节调休补班（周六），应判为工作日，8 小时内不加倍
  assert.equal(Pay.inferDayType('2026-02-14'), 'workday');
  const c = Pay.calcRecord(rec('2026-02-14', '09:00', '17:00', { breakMin: 0 }), S);
  assert.equal(c.type, 'workday');
  assert.equal(c.otMinutes, 0);
  assert.equal(c.pay, 0);
});

test('班次时长：默认 07:50-11:50 + 13:20-17:20 = 8h', () => {
  const s = Pay.normalizeSettings({});
  assert.equal(s.shiftAMIn, '07:50');
  assert.equal(s.shiftPMIn, '13:20');
  assert.equal(s.shiftPMOut, '17:20');
  assert.equal(Pay.shiftDuration(s), 480);
  // 中午休息 = 13:20 - 11:50 = 90 分钟
  assert.equal(Pay.shiftBreakMinutes(s), 90);
});

test('班次内 8 小时整：不计加班', () => {
  const s = Pay.normalizeSettings({});
  // 07:50-17:20 共 9.5h，扣午休 90 分钟 = 480 分钟 = 8h，正好班次，无加班
  const c = Pay.calcRecord(rec('2026-12-01', '07:50', '17:20', { breakMin: 90 }), s);
  assert.equal(c.minutes, 480);
  assert.equal(c.otMinutes, 0);
  assert.equal(c.pay, 0);
});

test('加班起点 18:00：18:20 下班加班 20 分钟，不足 30 分钟不计', () => {
  const s = Pay.normalizeSettings({});
  // 07:50-18:20，扣午休 90 分钟 = 540 分钟；加班 = 18:20 - 18:00 = 20 分钟，不足 30 分钟，不计
  const c = Pay.calcRecord(rec('2026-12-01', '07:50', '18:20', { breakMin: 90 }), s);
  assert.equal(c.minutes, 540);
  assert.equal(c.otMinutes, 0);
  assert.equal(c.pay, 0);
});

test('加班起点 18:00：20:00 下班加班 2 小时', () => {
  const s = Pay.normalizeSettings({});
  // 07:50-20:00，扣午休 90 分钟 = 640 分钟；加班 = 20:00 - 18:00 = 120 分钟 = 2h
  const c = Pay.calcRecord(rec('2026-12-01', '07:50', '20:00', { breakMin: 90 }), s);
  assert.equal(c.otMinutes, 120);
  assert.equal(c.pay, 39.66); // 2h × 1.5 × 13.22
});

test('请假扣款：工作日只上 6 小时，缺 2 小时按时数扣底薪', () => {
  const s = Pay.normalizeSettings({});
  // 07:50-15:20（含午休 90），实际 6.5h？用简洁数字：09:00-16:00 扣午休 60 = 6h
  const rec6h = rec('2026-12-01', '09:00', '16:00', { breakMin: 60 });
  const c = Pay.calcRecord(rec6h, s);
  assert.equal(c.minutes, 360);       // 6h
  assert.equal(c.normalMinutes, 360); // 不足 8h
  const sum = Pay.summarize([rec6h], '2026-12', s);
  assert.equal(sum.totals.leaveMinutes, 120);          // 缺 2h
  // 请假扣款 = 2h × 5000 ÷ 21.75 ÷ 8
  assert.equal(sum.totals.leaveDeduction, 57.47);
  assert.equal(sum.gross, 5000 - 57.47);
});

test('坏班次数据回落默认班次', () => {
  const s = Pay.normalizeSettings({ shiftAMIn: 'xx', shiftPMOut: '' });
  assert.equal(s.shiftAMIn, '07:50');
  assert.equal(s.shiftPMOut, '17:20');
});
