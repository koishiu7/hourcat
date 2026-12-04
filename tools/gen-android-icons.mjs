import { writeFileSync, mkdirSync } from 'node:fs';
import { connect } from './cdp.mjs';

const cdp = await connect();
const wait = (ms) => new Promise(r => setTimeout(r, ms));
try {
  await wait(1500);

  // 在原图页面加载 steam-girl.png 并裁切到 canvas
  const densities = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };

  // 在浏览器里加载图片并生成各尺寸 base64
  const result = await cdp.evaluate(`(async () => {
    const img = new Image();
    img.src = 'assets/steam-girl.png';
    await new Promise((res, rej) => { img.onload = res; img.onerror = rej; });
    const out = {};
    const sizes = ${JSON.stringify(densities)};
    for (const [name, size] of Object.entries(sizes)) {
      const c = document.createElement('canvas');
      c.width = size; c.height = size;
      const ctx = c.getContext('2d');
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(img, 0, 0, img.width, img.height, 0, 0, size, size);
      out[name] = c.toDataURL('image/png').split(',')[1];
    }
    return out;
  })()`);

  const base = 'C:/Users/Fujikon/hourcat-apk/android/app/src/main/res/';
  for (const [name, b64] of Object.entries(result)) {
    const dir = base + 'mipmap-' + name;
    mkdirSync(dir, { recursive: true });
    const buf = Buffer.from(b64, 'base64');
    for (const f of ['ic_launcher.png', 'ic_launcher_round.png', 'ic_launcher_foreground.png']) {
      writeFileSync(dir + '/' + f, buf);
    }
    console.log('mipmap-' + name + ' (' + densities[name] + 'px) done');
  }
  console.log('All icons generated');
} finally { cdp.close(); }
