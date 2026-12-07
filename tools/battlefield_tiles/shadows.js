// 발밑 그림자 세 크기 (docs/art/defense_battlefield.md 4-1의 6): node tools/battlefield_tiles/shadows.js
// 만드는 것: assets/tiles/battlefield/shadows.png (82x13). 가로로 작은 것 14x5, 중간 것 24x8, 큰 것 44x13.
//   칸 자리와 기준점은 실행하면 출력한다 (기준점 = 칸 가운데, 발 자리).
// 색 #0c0a14. 안쪽은 알파 0.50, 바깥 고리는 0.40 (도트 계단 두 단, 흐림 없음).
const path = require('path');
const { writePng } = require('../chris_sprite/png');
const OUT = path.join(__dirname, '..', '..', 'assets', 'tiles', 'battlefield', 'shadows.png');
const SIZES = [['small', 14, 5], ['medium', 24, 8], ['large', 44, 13]];
const W = SIZES.reduce((s, [, w]) => s + w, 0), H = Math.max(...SIZES.map(([, , h]) => h));
const o = new Uint8Array(W * H * 4);
let x0 = 0; const rects = {};
for (const [name, w, h] of SIZES) {
  const rx = w / 2, ry = h / 2;
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const dx = (x + 0.5 - rx) / rx, dy = (y + 0.5 - ry) / ry, d = dx * dx + dy * dy;
    if (d > 1) continue;
    const a = d < 0.45 ? 128 : 102; // 0.50 / 0.40
    o.set([0x0c, 0x0a, 0x14, a], (y * W + x0 + x) * 4);
  }
  rects[name] = { rect: [x0, 0, w, h], origin: [w / 2, h / 2] };
  x0 += w;
}
writePng(OUT, W, H, o);
console.log('shadows.png', W + 'x' + H, JSON.stringify(rects));
