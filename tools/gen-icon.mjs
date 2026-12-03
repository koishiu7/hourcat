/* 生成 assets/icon.svg（应用图标）：
   把 art/sprites.js 里的少女头像放大 5 倍放进 128×128 画布。
   用法：node tools/gen-icon.mjs
*/
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import vm from 'node:vm';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const code = readFileSync(resolve(root, 'art/sprites.js'), 'utf8');
const sandbox = { window: {} };
vm.createContext(sandbox);
vm.runInContext(code, sandbox);
const Pixel = sandbox.window.Pixel;

const inner = Pixel.render('girl-head-happy').replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '');
const rows = Pixel.SPRITES['girl-head-happy'];
const scale = 4;
const w = rows[0].length * scale;
const h = rows.length * scale;
const ox = (128 - w) / 2;
const oy = (128 - h) / 2;

const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" shape-rendering="crispEdges">
  <rect width="128" height="128" fill="#FF5C9E"/>
  <rect x="5" y="5" width="118" height="118" fill="#FFF2F7" stroke="#28304C" stroke-width="6"/>
  <g transform="translate(${ox} ${oy}) scale(${scale})">${inner}</g>
</svg>
`;

writeFileSync(resolve(root, 'assets/icon.svg'), svg);
console.log('icon.svg written:', svg.length, 'bytes');
