// 시트를 배율로 키워 바둑판 바탕 위에 그린 확인용 그림: node tools/explore_map_tiles/view.js <시트.png> <출력.png> [배율=3] [칸=32]
'use strict';
const { readPng, writePng } = require('./png');
const [, , src, out, k0, t0] = process.argv;
const s = readPng(src), k = Number(k0 || 3), t = Number(t0 || 32);
const o = { w: s.w * k, h: s.h * k, data: new Uint8Array(s.w * k * s.h * k * 4) };
for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) {
  const sx = (x / k) | 0, sy = (y / k) | 0, i = (sy * s.w + sx) * 4, j = (y * o.w + x) * 4, a = s.data[i + 3] / 255;
  const grid = (sx % t === 0 && x % k === 0) || (sy % t === 0 && y % k === 0);
  const bg = grid ? 255 : (((sx >> 2) + (sy >> 2)) & 1 ? 120 : 90);
  for (let c = 0; c < 3; c++) o.data[j + c] = Math.round(s.data[i + c] * a + (c === 1 && grid ? 0 : bg) * (1 - a));
  o.data[j + 3] = 255;
}
writePng(out, o);
