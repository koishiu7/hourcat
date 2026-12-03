/* 生成 assets/icon.svg（应用图标）：
   取 art/illustration.js 里的角色头部，缩放进 128×128 画布。
   用法：node tools/gen-icon.mjs
*/
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import vm from 'node:vm';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const code = readFileSync(resolve(root, 'art/illustration.js'), 'utf8');
const sandbox = { window: {} };
vm.createContext(sandbox);
vm.runInContext(code, sandbox);
const Hero = sandbox.window.Hero;

const full = Hero.render('happy');
const inner = full.replace(/^<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');

const svg = [
  '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">',
  '  <rect width="128" height="128" rx="28" fill="#FFE9F3"/>',
  '  <svg x="0" y="0" width="128" height="128" viewBox="12 2 96 96" preserveAspectRatio="xMidYMid meet">',
  inner,
  '  </svg>',
  '</svg>',
  ''
].join('\n');

writeFileSync(resolve(root, 'assets/icon.svg'), svg);
console.log('icon.svg written:', svg.length, 'bytes');
