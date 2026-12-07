// fog.png: 안개 이중 격자 (512x32, 열 = 안개인 모서리 칸의 합). scripts/explore_tiles.gd의 임시 안개와 같은 자리.
// 안개 칸 쪽은 꽉 차고, 밝혀진 칸 쪽으로 구름 가장자리처럼 거칠게 번진다. 색과 번지는 폭은 [임시].
'use strict';
const { T, hex, withAlpha, periodicNoise, fbm, makeShape, Sheet } = require('./lib');

const BASE = hex('#12141c'), MIST = hex('#1d2130'), RIM = hex('#2a2f40');
const SPREAD = 16;         // 칸 경계 밖으로 번지는 폭(px)
const edgeNoise = fbm(41, [[4, 0.55], [8, 0.3], [16, 0.15]]);
const bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];

function tile(index) {
  const shape = makeShape(index, { rough: 4, seed: 43 });
  const px = new Array(T * T).fill(null);
  if (index === 0) return px;
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const u = (x + 16) % T, v = (y + 16) % T;
    // 경계에서 거리 (안개 쪽 +). 세상 좌표 노이즈로 번지는 폭을 흔든다
    const d = shape.dist(x + 0.5, y + 0.5) + SPREAD * 0.5 + (edgeNoise(u, v) - 0.5) * 8;
    let a;
    if (d >= SPREAD * 0.5) a = 1;
    else if (d <= -SPREAD * 0.5) continue;
    else a = (d + SPREAD * 0.5) / SPREAD;
    // 도트 느낌: 4단계 알파 + 바이어 점찍기
    const t = (bayer[y & 3][x & 3] + 0.5) / 16;
    const lv = a >= 1 ? 4 : Math.floor(a * 4 + t * 0.999);
    if (lv <= 0) continue;
    const alpha = [0, 0.3, 0.55, 0.8, 1][lv];
    // 가장자리 바로 안쪽은 엷은 안개 테 (구름 끝이 살짝 밝다)
    const col = lv === 3 ? MIST : lv <= 2 ? RIM : BASE;
    px[y * T + x] = withAlpha(col, Math.round(alpha * 255));
  }
  return px;
}

function build() {
  const s = new Sheet(16, 1);
  for (let i = 0; i < 16; i++) s.put(i, 0, tile(i));
  s.save('fog.png');
  return { 'fog.png': { tile: 32, columns: 16, kind: 'dual_grid', rows: [{ id: 'fog', name: '안개' }] } };
}

module.exports = { build };
if (require.main === module) build();
