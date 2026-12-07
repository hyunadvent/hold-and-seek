// 이중 격자 타일 그리기와 작은 무늬(풀 포기, 돌멩이 등). ground.js, blocked.js, river.js가 함께 쓴다.
'use strict';
const L = require('./lib');
const { T, PAL, hash, rng, makeShape, Img } = L;

// 한 줄(16종 + 가득 찬 변형 extra장)을 만든다. spec:
//   rough, seed, octaves: 경계 거칠기 (lib.makeShape)
//   pixel(ctx) → 색|null. ctx = { x, y, u, v, d, f, shape, index, variant, top }  (u, v = 세상 좌표 무늬용)
//   raise: 높이(px)가 있으면 ctx.top(윗면까지 거리, 남쪽으로 raise만큼 올린 모양)을 준다
//   details(img, shape, index, variant): 다 그린 뒤 위에 얹는 것
function dualRow(spec, extra = 4) {
  const tiles = [];
  for (let k = 0; k < 16 + extra; k++) {
    const index = k < 16 ? k : 15, variant = k < 16 ? 0 : k - 15;
    const shape = makeShape(index, { rough: spec.rough || 0, seed: spec.seed || 7, octaves: spec.octaves });
    const img = new Img(T, T);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const cx = x + 0.5, cy = y + 0.5;
      const ctx = { x, y, u: (x + 16) % T, v: (y + 16) % T, d: shape.dist(cx, cy), f: shape.f(cx, cy), shape, index, variant };
      if (spec.raise) ctx.top = shape.dist(cx, cy + spec.raise);
      if (spec.shadow) ctx.sh = shape.dist(cx - spec.shadow[0], cy - spec.shadow[1] + (spec.raise || 0) * 0);
      const c = spec.pixel(ctx);
      if (c) img.set(x, y, c);
    }
    if (spec.details) spec.details(img, shape, index, variant, k);
    tiles.push(img);
  }
  return tiles;
}

// 모양 안쪽(경계에서 margin 이상)에 들어가는 자리만 골라 무늬를 흩는다.
function scatter(img, shape, count, seed, margin, w, h, draw) {
  const r = rng(seed);
  for (let i = 0, tries = 0; i < count && tries < count * 12; tries++) {
    const x = 1 + Math.floor(r() * (T - w - 2)), y = 1 + Math.floor(r() * (T - h - 2));
    let ok = true;
    for (let j = -1; j <= h && ok; j++) for (let k = -1; k <= w && ok; k++) if (shape.dist(x + k + 0.5, y + j + 0.5) < margin) ok = false;
    if (!ok) continue;
    draw(img, x, y, r);
    i++;
  }
}

// ---------- 작은 무늬 (빛은 왼쪽 위) ----------
// 풀 포기: 가운데 3px, 양옆 2px. colors = [뿌리 그늘, 몸, 끝]
function tuft(img, x, y, colors, r) {
  const [shade, body, tip] = colors;
  img.set(x + 1, y + 2, body); img.set(x + 1, y + 1, body); img.set(x + 1, y, tip);
  if (r() < 0.8) { img.set(x, y + 2, body); img.set(x, y + 1, tip); }
  if (r() < 0.8) { img.set(x + 2, y + 2, shade); img.set(x + 2, y + 1, body); }
  img.set(x + 2, y + 3, shade); img.set(x + 1, y + 3, shade);
}
// 돌멩이: colors = [그늘, 몸, 빛]
function pebble(img, x, y, colors, big) {
  const [dark, mid, light] = colors;
  if (big) {
    img.set(x, y, light); img.set(x + 1, y, mid); img.set(x, y + 1, mid); img.set(x + 1, y + 1, mid); img.set(x + 2, y + 1, dark);
    img.set(x, y + 2, dark); img.set(x + 1, y + 2, dark);
  } else { img.set(x, y, light); img.set(x + 1, y, mid); img.set(x + 1, y + 1, dark); }
}
// 금 (갈라짐): 짧은 꺾인 줄, 위·왼쪽에 밝은 가장자리
function crack(img, x, y, len, dark, light, r) {
  let cx = x, cy = y;
  for (let i = 0; i < len; i++) {
    img.set(cx, cy, dark); if (light && r() < 0.5) img.set(cx, cy - 1, light);
    if (r() < 0.55) cx += 1; else cy += r() < 0.5 ? 1 : -1;
  }
}

module.exports = { dualRow, scatter, tuft, pebble, crack };
