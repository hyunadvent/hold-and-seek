// 탐색 맵 타일 도구의 공용 부품: 색, 씨앗 난수, 칸 크기로 되풀이되는 노이즈, 이중 격자 모양, 시트.
// 모든 수치와 색은 [임시]다 (docs/art/explore_map.md 3장, assets/tiles/explore/README.md).
'use strict';
const path = require('path');
const { writePng } = require('./png');

const T = 32; // 한 칸
const OUT_DIR = path.join(__dirname, '..', '..', 'assets', 'tiles', 'explore');

// ---------- 색 ----------
const hex = (h, a = 255) => { h = h.replace('#', ''); return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16), a]; };
const ramp = (...hs) => hs.map((h) => hex(h));
const withAlpha = (c, a) => [c[0], c[1], c[2], Math.round(a)];
const mix = (a, b, t) => [0, 1, 2, 3].map((i) => Math.round(a[i] + (b[i] - a[i]) * t));
const CLEAR = [0, 0, 0, 0];

// 숲 타일 그림에서 잰 색 (assets/tiles/mercana_forest/sheet.png, scripts/forest_tiles.gd)
const FOREST = {
  grass: ramp('7fae35', '9cc43a', 'b8e03d', 'd6eb3d'),
  dirt: ramp('8a6a24', 'b88f29', 'e0a352', 'efc072'),
  stone: ramp('4f5248', '7a7a66', 'b8ada3', 'ebebd6'),
  outline: hex('293d47'),
  leaf: ramp('305868', '407878', '50a088', '70c880', '90e070'),
  shadowLilac: hex('807090'),
};

// 지역 색 (docs/art/explore_map.md 3장의 색을 숲 그림의 밝기·채도에 맞춰 늘린 경사. [임시])
const PAL = {
  // 잃어버린 수도: 마른 풀 (누런 올리브)
  dry: ramp('5a5a34', '74703f', '8f8a45', 'aaa257', 'c2b96a', 'd6cc84'),
  dryDirt: ramp('4a3a2b', '64503a', '86683f', 'a8844e', 'c4a066', 'd8ba82'),
  stone: ramp('2b2d33', '4a4750', '6a655f', '8a8478', 'a8a092', 'c4bcac', 'ddd6c4'),
  // 헬그림: 메마른 붉은 땅
  red: ramp('3a1f1a', '5a2e24', '7a4232', '965540', 'ad6a4e', 'c48462'),
  sand: ramp('8a7048', 'b0905a', 'c8a86a', 'd8ba7c', 'e8d096', 'f4e2b0'),
  black: ramp('16131b', '221d29', '2e2836', '3e3648', '524860', '6a5e78'),
  redRock: ramp('2a1418', '4a201e', '6e3026', '914434', 'b05c42', 'cc7a58'),
  river: ramp('2a0a10', '4a0e14', '6e1418', '961c1c', 'c0301e', 'e8582a', 'ffa050'),
  magic: ramp('140f1c', '241a33', '38284c', '4e3868', '6a4a8a', '8a64ae', 'b08ad0'),
  crystal: ramp('5a2a90', '8a40d0', 'c070f0', 'e8a8ff', 'fff0ff'),
  // 함께 쓰는 것 (docs/art/defense_battlefield.md 3장)
  wood: ramp('2a1d15', '43301f', '5e452c', '7a5c3b', '987650'),
  soot: hex('141216'),
  ash: ramp('2a2628', '3a3532', '524a44', '6e665c', '8c847a'),
  ember: ramp('5c1a0c', 'a8381a', 'e2672a', 'f5a547', 'ffe08a'),
  blood: ramp('3a0d10', '5c1517', '80221f'),
  metal: ramp('3a3c44', '5c606a', '8a909a', 'b8bcc4', 'e0e4ea'),
  banner: ramp('3a1214', '5c1a1c', '8a2a2a', 'b04038'),
  bone: ramp('6a6250', '9a9280', 'c8c0aa', 'e8e2d0'),
  shadow: hex('0c0a14', 107), // 알파 0.42
  outline: { capital: hex('2b2a2e'), hell: hex('24141c'), forest: FOREST.outline },
};

// ---------- 난수와 노이즈 ----------
function rng(seed) { let s = (seed >>> 0) || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
function hash(x, y, seed = 0) {
  let h = (Math.imul(x | 0, 374761393) + Math.imul(y | 0, 668265263) + Math.imul(seed | 0, 2246822519)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177); h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}
const smooth = (t) => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); };
// 칸(32px)마다 되풀이되는 값 노이즈: (u, v)는 아무 실수, 결과 0~1. cells = 한 칸에 격자 몇 개.
function periodicNoise(seed, cells) {
  const at = (i, j) => hash(((i % cells) + cells) % cells, ((j % cells) + cells) % cells, seed);
  return (u, v) => {
    const fx = u / T * cells, fy = v / T * cells, x0 = Math.floor(fx), y0 = Math.floor(fy);
    const tx = smooth(fx - x0), ty = smooth(fy - y0);
    const a = at(x0, y0), b = at(x0 + 1, y0), c = at(x0, y0 + 1), d = at(x0 + 1, y0 + 1);
    return a + (b - a) * tx + (c - a) * ty + (a - b - c + d) * tx * ty;
  };
}
// 여러 겹 (모두 칸마다 되풀이)
function fbm(seed, octaves = [[2, 0.5], [4, 0.3], [8, 0.2]]) {
  const ns = octaves.map(([c], i) => periodicNoise(seed + i * 101, c));
  return (u, v) => ns.reduce((s, n, i) => s + n(u, v) * octaves[i][1], 0);
}
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
const dither = (x, y) => (BAYER[((y % 4) + 4) % 4][((x % 4) + 4) % 4] + 0.5) / 16;
// 경사에서 값 v(0~1)로 고르기 (lo~hi 칸, 디더로 섞음)
const pick = (r, v, x, y, lo = 0, hi = r.length - 1) => r[Math.max(lo, Math.min(hi, Math.floor(lo + v * (hi - lo + 1) + dither(x, y) - 0.5)))];

// ---------- 이중 격자 ----------
// 타일 하나는 칸 네 개의 가운데에 놓인다. 번호 = 왼쪽 위 1 + 오른쪽 위 2 + 왼쪽 아래 4 + 오른쪽 아래 8 (lake_tiles.js와 같다).
// 타일 안 (x, y)는 0~32, 모서리 값을 부드럽게 이은 값 f가 0.5인 곳이 경계다 (= 칸 경계 둘레의 곡선).
// 타일은 맵에서 반 칸 비켜 놓이므로, 세상 좌표로 되풀이되는 무늬는 (x + 16, y + 16)으로 본다.
const corners = (index) => [index & 1, (index >> 1) & 1, (index >> 2) & 1, (index >> 3) & 1];
function cornerField(c, x, y) {
  x = Math.min(T, Math.max(0, x)); y = Math.min(T, Math.max(0, y)); // 타일 밖은 가장자리 값이 이어진다고 본다
  const u = smooth(x / T), v = smooth(y / T);
  return (c[0] * (1 - u) + c[1] * u) * (1 - v) + (c[2] * (1 - u) + c[3] * u) * v;
}
// 경계까지의 거리(px, 안쪽 +)를 기울기로 어림한다. rough: 세상 좌표 노이즈로 경계를 거칠게 하는 폭 (px 안팎, 0이면 매끈).
function makeShape(index, opts = {}) {
  const c = corners(index), rough = opts.rough || 0, noise = rough ? fbm(opts.seed || 7, opts.octaves || [[4, 0.5], [8, 0.33], [16, 0.17]]) : null;
  const f = (x, y) => {
    let v = cornerField(c, x, y);
    if (noise && v > 0.001 && v < 0.999) v += (noise(x + 16, y + 16) - 0.5) * 2 * rough * (1.5 / T) * Math.min(1, 4 * Math.min(v, 1 - v));
    return v;
  };
  const dist = (x, y) => {
    const v = f(x, y), e = 0.5;
    const gx = (f(x + e, y) - f(x - e, y)) / (2 * e), gy = (f(x, y + e) - f(x, y - e)) / (2 * e);
    const g = Math.hypot(gx, gy);
    if (g < 1e-4) return v >= 0.5 ? 99 : -99;
    return Math.max(-99, Math.min(99, (v - 0.5) / g));
  };
  return { c, f, dist, full: index === 15, empty: index === 0 };
}

// ---------- 시트 ----------
class Sheet {
  constructor(cols, rows, tw = T, th = T) { this.tw = tw; this.th = th; this.w = cols * tw; this.h = rows * th; this.data = new Uint8Array(this.w * this.h * 4); }
  // 타일 (col, row)에 px 배열(tw*th, 색 또는 null)을 쓴다
  put(col, row, px, tw = this.tw, th = this.th) {
    for (let y = 0; y < th; y++) for (let x = 0; x < tw; x++) {
      const c = px[y * tw + x]; if (!c) continue;
      const o = ((row * this.th + y) * this.w + col * this.tw + x) * 4;
      this.data[o] = c[0]; this.data[o + 1] = c[1]; this.data[o + 2] = c[2]; this.data[o + 3] = c[3];
    }
  }
  // 아무 자리 (px 단위)에 그림 쓰기
  blit(px0, py0, img) {
    for (let y = 0; y < img.h; y++) for (let x = 0; x < img.w; x++) {
      const c = img.get(x, y); if (!c || !c[3]) continue;
      const o = ((py0 + y) * this.w + px0 + x) * 4;
      this.data[o] = c[0]; this.data[o + 1] = c[1]; this.data[o + 2] = c[2]; this.data[o + 3] = c[3];
    }
  }
  save(name) { const file = path.join(OUT_DIR, name); writePng(file, this); console.log(name, this.w + 'x' + this.h); }
}

// 투명 바탕 그림 (물체·장식). 알파 섞기를 한다.
class Img {
  constructor(w, h) { this.w = w; this.h = h; this.px = new Array(w * h).fill(null); }
  get(x, y) { return x >= 0 && y >= 0 && x < this.w && y < this.h ? this.px[y * this.w + x] : null; }
  set(x, y, c) {
    x = Math.round(x); y = Math.round(y);
    if (!c || x < 0 || y < 0 || x >= this.w || y >= this.h) return;
    const i = y * this.w + x, d = this.px[i];
    if (c[3] >= 255 || !d) { this.px[i] = c[3] >= 255 || !d ? c.slice() : c; return; }
    const a = c[3] / 255, da = d[3] / 255, oa = a + da * (1 - a);
    this.px[i] = [0, 1, 2].map((k) => Math.round((c[k] * a + d[k] * da * (1 - a)) / oa)).concat(Math.round(oa * 255));
  }
  rect(x, y, w, h, c) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(x + i, y + j, c); }
  line(x0, y0, x1, y1, c) { const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1); for (let i = 0; i <= n; i++) this.set(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c); }
  ellipse(cx, cy, rx, ry, c) { for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) { const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; if (dx * dx + dy * dy <= 1) this.set(x, y, c); } }
  // 불투명한 곳 둘레에 1px 테두리 (sides: 네 방향만)
  outline(c) {
    const add = [];
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
      if (this.get(x, y)) continue;
      if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => { const p = this.get(x + dx, y + dy); return p && p[3] > 160 && p !== c; })) add.push([x, y]);
    }
    for (const [x, y] of add) this.px[y * this.w + x] = c.slice();
  }
  toPx() { return this.px; }
}

module.exports = { T, OUT_DIR, hex, ramp, withAlpha, mix, CLEAR, FOREST, PAL, rng, hash, smooth, periodicNoise, fbm, dither, pick, corners, cornerField, makeShape, Sheet, Img };
