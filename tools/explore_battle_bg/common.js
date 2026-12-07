// 탐색 전투 배경 공용 도구: 가로로 이어지는 캔버스, 가로로 되풀이되는 노이즈, 색 섞기.
// 그림은 모두 [임시] (docs/art/explore_battle.md 3장). 빛은 왼쪽 위에서 온다.
'use strict';
const path = require('path');
const { writePng } = require('../explore_map_tiles/png');
const L = require('../explore_map_tiles/lib');

const W = 640;                 // 배경 한 장 너비 (화면 너비, 가로로 이어 붙인다)
const OUT_DIR = path.join(__dirname, '..', '..', 'assets', 'tiles', 'explore_battle');

const hex = (h, a = 255) => L.hex(h, a);
const ramp = (...hs) => hs.map((h) => hex(h));
const mix = (a, b, t) => [0, 1, 2].map((i) => Math.round(a[i] + (b[i] - a[i]) * t)).concat([a[3] ?? 255]);
const alpha = (c, a) => [c[0], c[1], c[2], Math.round(a)];
const dark = (c, t) => mix(c, [12, 10, 20, 255], t);
const { hash, rng, dither, smooth } = L;

// 경사에서 v(0~1)로 고르기 (4x4 디더)
function pick(r, v, x, y) {
  const f = Math.max(0, Math.min(0.9999, v)) * r.length + dither(x, y) - 0.5;
  return r[Math.max(0, Math.min(r.length - 1, Math.floor(f)))];
}

// 가로로 W마다 되풀이되는 값 노이즈 (1차원). cell = 격자 간격(px, W를 나누어야 한다)
function noise1(seed, cell) {
  const n = Math.round(W / cell);
  const at = (i) => hash(((i % n) + n) % n, 0, seed);
  return (x) => { const f = x / cell, i = Math.floor(f), t = smooth(f - i); return at(i) + (at(i + 1) - at(i)) * t; };
}
function fbm1(seed, oct) { const ns = oct.map(([c], i) => noise1(seed + i * 31, c)); return (x) => ns.reduce((s, n, i) => s + n(x) * oct[i][1], 0) / oct.reduce((s, o) => s + o[1], 0); }
// 가로만 되풀이되는 2차원 노이즈. cx, cy = 격자 간격
function noise2(seed, cx, cy) {
  const n = Math.round(W / cx);
  const at = (i, j) => hash(((i % n) + n) % n, j, seed);
  return (x, y) => {
    const fx = x / cx, fy = y / cy, i = Math.floor(fx), j = Math.floor(fy), tx = smooth(fx - i), ty = smooth(fy - j);
    const a = at(i, j), b = at(i + 1, j), c = at(i, j + 1), d = at(i + 1, j + 1);
    return a + (b - a) * tx + (c - a) * ty + (a - b - c + d) * tx * ty;
  };
}
function fbm2(seed, oct) { const ns = oct.map(([cx, cy], i) => noise2(seed + i * 57, cx, cy)); return (x, y) => ns.reduce((s, n, i) => s + n(x, y) * oct[i][2], 0) / oct.reduce((s, o) => s + o[2], 0); }

// 가로가 이어지는 캔버스 (x는 늘 W로 감싼다)
class Cv {
  constructor(h, w = W) { this.w = w; this.h = h; this.d = new Uint8Array(w * h * 4); this.wrap = w === W; }
  set(x, y, c, a = 1) {
    x = Math.round(x); y = Math.round(y);
    if (this.wrap) x = ((x % this.w) + this.w) % this.w; else if (x < 0 || x >= this.w) return;
    if (y < 0 || y >= this.h || !c) return;
    const o = (y * this.w + x) * 4, sa = ((c[3] ?? 255) / 255) * a;
    if (sa <= 0) return;
    const da = this.d[o + 3] / 255, oa = sa + da * (1 - sa);
    for (let i = 0; i < 3; i++) this.d[o + i] = Math.round((c[i] * sa + this.d[o + i] * da * (1 - sa)) / oa);
    this.d[o + 3] = Math.round(oa * 255);
  }
  get(x, y) {
    x = Math.round(x); y = Math.round(y);
    if (this.wrap) x = ((x % this.w) + this.w) % this.w;
    if (x < 0 || x >= this.w || y < 0 || y >= this.h) return null;
    const o = (y * this.w + x) * 4; return this.d[o + 3] ? [this.d[o], this.d[o + 1], this.d[o + 2], this.d[o + 3]] : null;
  }
  rect(x, y, w, h, c, a) { for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(x + i, y + j, c, a); }
  line(x0, y0, x1, y1, c) {
    const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
    for (let i = 0; i <= n; i++) this.set(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c);
  }
  // 채워진 타원. shade(dx, dy) -> 색 (dx, dy는 -1~1, 왼쪽 위가 밝게)
  ellipse(cx, cy, rx, ry, shade) {
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
      const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
      if (dx * dx + dy * dy <= 1) this.set(x, y, shade(dx, dy, x, y));
    }
  }
  // 그린 부분 둘레에 1px 테두리 (안쪽 픽셀 중 바깥과 닿은 것)
  outline(c, x0 = 0, x1 = this.w, y0 = 0, y1 = this.h) {
    const mark = [];
    for (let y = y0; y < y1; y++) for (let x = x0; x < x1; x++) {
      if (!this.get(x, y)) continue;
      if (!this.get(x - 1, y) || !this.get(x + 1, y) || !this.get(x, y - 1) || !this.get(x, y + 1)) mark.push([x, y]);
    }
    for (const [x, y] of mark) { const o = ((y * this.w) + (this.wrap ? ((x % this.w) + this.w) % this.w : x)) * 4; this.d[o] = c[0]; this.d[o + 1] = c[1]; this.d[o + 2] = c[2]; this.d[o + 3] = 255; }
  }
  // 다른 캔버스를 (x, y)에 얹는다
  draw(src, x, y, a = 1) { for (let j = 0; j < src.h; j++) for (let i = 0; i < src.w; i++) { const c = src.get(i, j); if (c) this.set(x + i, y + j, c, a); } }
  // 모든 픽셀 색을 바꾼다 (대기 원근 등)
  map(fn) { for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) { const o = (y * this.w + x) * 4; if (!this.d[o + 3]) continue; const c = fn([this.d[o], this.d[o + 1], this.d[o + 2], this.d[o + 3]], x, y); this.d[o] = c[0]; this.d[o + 1] = c[1]; this.d[o + 2] = c[2]; this.d[o + 3] = c[3] ?? this.d[o + 3]; } }
  save(name) { writePng(path.join(OUT_DIR, name), { w: this.w, h: this.h, data: this.d }); }
}

// 대기 원근: 하늘 지평선 색 쪽으로 t만큼 흐리게 하고 채도를 낮춘다
function haze(c, sky, t) {
  const g = (c[0] * 0.3 + c[1] * 0.55 + c[2] * 0.15);
  const de = [g, g, g].map((v, i) => c[i] + (v - c[i]) * t * 0.6);
  return mix(de.concat([c[3]]), sky, t);
}

module.exports = { W, OUT_DIR, hex, ramp, mix, alpha, dark, hash, rng, dither, smooth, pick, noise1, fbm1, noise2, fbm2, Cv, haze };
