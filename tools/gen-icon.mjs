/* 从用户提供的原始 JPG 直接裁切角色与应用图标，不做任何重绘。
   前置：python -m http.server 8765 + Chrome --remote-debugging-port=9222
   用法：node tools/gen-icon.mjs */
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { connect } from './cdp.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const cdp = await connect();

try {
  await cdp.send('Page.navigate', { url: 'http://127.0.0.1:8765/index.html' });
  await new Promise((resolveWait) => setTimeout(resolveWait, 400));

  const images = await cdp.evaluate(`(async () => {
    const source = new Image();
    source.src = 'http://127.0.0.1:8765/assets/steam-summer-original.jpg';
    await source.decode();

    function crop(x, y, w, h, outputWidth, outputHeight) {
      const canvas = document.createElement('canvas');
      canvas.width = outputWidth || w;
      canvas.height = outputHeight || h;
      const ctx = canvas.getContext('2d');
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(source, x, y, w, h, 0, 0, canvas.width, canvas.height);
      return canvas.toDataURL('image/png');
    }

    return {
      'steam-girl.png': crop(168, 0, 169, 244),
      'icon-512.png': crop(177, 20, 152, 152, 512, 512),
      'icon-192.png': crop(177, 20, 152, 152, 192, 192)
    };
  })()`);

  Object.entries(images).forEach(([name, dataUrl]) => {
    const data = Buffer.from(dataUrl.split(',')[1], 'base64');
    writeFileSync(resolve(root, 'assets', name), data);
    console.log(name + ' written: ' + data.length + ' bytes');
  });
} finally {
  cdp.close();
}
