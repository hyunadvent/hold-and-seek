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

// ---------- 높이가 있는 이중 격자 (바위, 무너진 건물·성벽, 마법 건물) ----------
// 땅의 한 점 (bx, by)에 높이 h가 있으면, 화면에서는 그 점이 h만큼 위로 올라가 보인다 (위에서 비스듬히 본 시점).
// 화면 점 (x, y)는 k = hmax..0 중 땅 점 (x, y + k)의 높이가 k 이상인 가장 큰 k를 보여 준다 (남쪽 것이 앞).
// k가 그 점의 높이와 같으면 윗면, 작으면 남쪽 앞면. 덮이지 않은 점은 floor(바닥, 예: 무너진 집 안)나 투명.
// spec:
//   variants: 번호마다 변형 수 (열 = 변형 * 16 + 번호)
//   height(b) → 높이 px (0이면 없음). b = { x, y, u, v, d, shape, variant, index } (땅 점)
//   top(p), face(p), floor(p) → 색. p = { x, y, k, h, b, slope(왼쪽 위를 보는 비탈이면 +) }
//   outline: 테두리 색, shadow: [dx, dy, 색] 오른쪽 아래 바닥 그림자
function volumeRow(spec) {
  const tiles = [], V = spec.variants || 3, HM = spec.hmax;
  for (let variant = 0; variant < V; variant++) for (let index = 0; index < 16; index++) {
    const shape = makeShape(index, { rough: spec.rough || 0, seed: spec.seed || 7, octaves: spec.octaves });
    const base = (x, y) => ({ x, y, u: (((Math.floor(x) + 16) % T) + T) % T, v: (((Math.floor(y) + 16) % T) + T) % T, d: shape.dist(x, y), shape, variant, index });
    const hcache = new Map();
    const H = (x, y) => { const key = x * 1000 + y; let h = hcache.get(key); if (h === undefined) { const b = base(x, y); h = b.d < 0 ? 0 : spec.height(b); hcache.set(key, h); } return h; };
    const cover = new Map();
    const look = (x, y) => {
      const key = x * 1000 + y; if (cover.has(key)) return cover.get(key);
      let hit = null;
      for (let k = HM; k >= 0 && !hit; k--) {
        const by = y + k, h = H(x + 0.5, by + 0.5);
        if (h > 0 && h >= k - 0.01) hit = { k, h: Math.round(h), bx: x, by };
      }
      cover.set(key, hit); return hit;
    };
    const img = new Img(T, T);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const hit = look(x, y);
      if (hit) {
        const b = base(hit.bx + 0.5, hit.by + 0.5);
        const p = { x, y, k: hit.k, h: hit.h, b, isTop: hit.k >= hit.h, variant, index,
          slope: H(hit.bx + 1.5, hit.by + 1.5) - H(hit.bx - 0.5, hit.by - 0.5), // +: 왼쪽 위를 보는 비탈 (빛을 받는다)
          above: look(x, y - 1), left: look(x - 1, y) };
        img.set(x, y, p.isTop ? spec.top(p) : spec.face(p));
        continue;
      }
      // 덮이지 않음: 테두리, 바닥, 그림자
      const near = [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => look(x + dx, y + dy));
      const d = shape.dist(x + 0.5, y + 0.5);
      if (near && spec.outline && !(d >= 0 && spec.floor && spec.innerOutline === false)) { img.set(x, y, spec.outline); continue; }
      if (d >= 0 && spec.floor) { const c = spec.floor({ x, y, b: base(x + 0.5, y + 0.5), variant, index, above: look(x, y - 1), left: look(x - 1, y) }); if (c) { img.set(x, y, c); continue; } }
      if (spec.shadow) {
        const [dx, dy, col] = spec.shadow;
        if (H(x + 0.5 - dx, y + 0.5 - dy) > 0 || look(x - dx, y - dy)) img.set(x, y, col);
      }
    }
    if (spec.details) spec.details(img, { shape, index, variant, look, H, base });
    tiles.push(img);
  }
  return tiles;
}

// 타일 가장자리에서 0이 되는 언덕 (변형마다 다르게 해도 이웃 타일과 이어진다)
function bumps(seed, count, rmin, rmax) {
  const r = rng(seed), list = [];
  for (let i = 0; i < count; i++) list.push([4 + r() * 24, 4 + r() * 24, rmin + r() * (rmax - rmin), r() < 0.5 ? -1 : 1]);
  return (x, y) => {
    const w = Math.sin(Math.PI * Math.min(1, Math.max(0, x / T))) * Math.sin(Math.PI * Math.min(1, Math.max(0, y / T)));
    let s = 0; for (const [cx, cy, rr, sg] of list) { const q = ((x - cx) ** 2 + (y - cy) ** 2) / (rr * rr); if (q < 1) s += sg * (1 - q) ** 2; }
    return s * w;
  };
}

module.exports.volumeRow = volumeRow;
module.exports.bumps = bumps;
