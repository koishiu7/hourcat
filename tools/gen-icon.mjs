/* 生成 assets/icon.svg（应用图标）：
   把 art/sprites.js 里的猫咪放大 6 倍放进 128×128 画布。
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

const inner = Pixel.render('cat').replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '');
const scale = 6;
const w = 20 * scale;
const h = 18 * scale;
const ox = (128 - w) / 2;
const oy = (128 - h) / 2;

const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" shape-rendering="crispEdges">
  <rect width="128" height="128" fill="#FFF7EC"/>
  <rect x="6" y="6" width="116" height="116" fill="#FFFDF7" stroke="#3B3350" stroke-width="6"/>
  <g transform="translate(${ox} ${oy}) scale(${scale})">${inner}</g>
</svg>
`;

writeFileSync(resolve(root, 'assets/icon.svg'), svg);
console.log('icon.svg written:', svg.length, 'bytes');
