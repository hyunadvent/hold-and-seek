// 디펜스 전장 바닥 장식 (데칼, docs/art/defense_battlefield.md 4-1의 2): node tools/battlefield_tiles/decals.js
// 만드는 것: assets/tiles/battlefield/decals.png 와 decals.json (이름 → 칸 자리 [x, y, w, h], 기준점 [ox, oy]).
// 기준점은 칸 왼쪽 위에서 잰 땅에 닿는 점이다: 눕힌 것·자국은 가운데, 세운 것(박힌 화살)은 땅에 박힌 끝.
// 모두 바닥에 깔리므로 대비를 낮게 둔다 (몬스터·영웅이 먼저 보여야 한다). 빛은 왼쪽 위에서 온다.
// 외곽선은 검정 대신 그 물체 경사의 가장 어두운 색. 바닥에 지는 그림자는 #0c0a14 알파 0.45. 모양은 [임시].
const fs = require('fs'), path = require('path');
const { writePng } = require('../chris_sprite/png');
const { hex, rng, DIRT, SOOT, ASH } = require('./build');
const OUT = path.join(__dirname, '..', '..', 'assets', 'tiles', 'battlefield');

const WOOD = ['#2a1d15', '#43301f', '#5e452c', '#7a5c3b'].map(hex);
const STONE = ['#1f1e22', '#33313a', '#4a4750', '#625e63', '#7d776f', '#9a9284'].map(hex);
const BLOOD = ['#3a0d10', '#5c1517', '#80221f'].map(hex);
const MOSS = ['#2c3320', '#3f4a29', '#56603a'].map(hex);
const SHADOW = [0x0c, 0x0a, 0x14, 115]; // 알파 0.45
const alpha = (c, a) => [c[0], c[1], c[2], Math.round(a * 255)];

// ---------- 그리기 도구 ----------
function canvas(w, h) {
  const px = Array.from({ length: w * h }, () => null);
  const g = {
    w, h, px,
    set: (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < w && y < h && c) px[y * w + x] = c; },
    get: (x, y) => (x >= 0 && y >= 0 && x < w && y < h ? px[y * w + x] : null),
    line: (x0, y0, x1, y1, c) => { const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1); for (let i = 0; i <= n; i++) g.set(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c); },
    // 그림자: 이미 그린 칸의 오른쪽 아래로 한 칸 비켜 깐다 (그림 밑에)
    shadow: (dx = 1, dy = 1) => { const s = []; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (px[y * w + x] && px[y * w + x] !== SHADOW && !g.get(x + dx, y + dy)) s.push([x + dx, y + dy]); for (const [x, y] of s) g.set(x, y, SHADOW); },
    // 외곽선: 비어 있고 물체와 닿은 칸을 c로 (그림자 칸은 건너뛴다)
    outline: (c) => { const s = []; for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (!px[y * w + x] && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => { const q = g.get(x + a, y + b); return q && q !== SHADOW && q[3] === 255; })) s.push([x, y]); for (const [x, y] of s) g.set(x, y, c); },
  };
  return g;
}

// ---------- 장식 ----------
// 화살: 대 (x0,y0) → 촉 (x1,y1). 깃은 흙빛, 촉은 돌빛.
function arrowOn(g, x0, y0, x1, y1, head = true, fletch = true) {
  g.line(x0, y0 + 1, x1, y1 + 1, WOOD[1]); g.line(x0, y0, x1, y1, WOOD[3]);
  if (head) { g.set(x1 + 1, y1, STONE[4]); g.set(x1 + 2, y1, STONE[3]); g.set(x1 + 1, y1 + 1, STONE[2]); g.set(x1 + 1, y1 - 1, STONE[3]); }
  if (fletch) { g.set(x0 - 1, y0 - 1, DIRT[4]); g.set(x0, y0 - 1, DIRT[3]); g.set(x0 - 1, y0 + 1, DIRT[3]); g.set(x0, y0 + 1, DIRT[2]); }
}
const DECALS = {
  arrow_broken_a: [14, 6, 'center', (g) => { arrowOn(g, 2, 3, 10, 1); g.shadow(); }],
  arrow_broken_b: [10, 5, 'center', (g) => { arrowOn(g, 2, 2, 7, 1, false); g.set(8, 1, WOOD[2]); g.set(8, 2, WOOD[1]); g.set(9, 0, WOOD[3]); g.shadow(); }], // 부러진 뒷도막 (끝이 쪼개짐)
  arrow_stuck: [7, 9, [2, 8], (g) => { // 땅에 박힌 화살: 깃이 위, 박힌 끝(아래)에 흙이 솟음
    g.line(4, 1, 2, 7, WOOD[3]); g.line(5, 2, 3, 7, WOOD[1]);
    g.set(3, 0, DIRT[4]); g.set(5, 0, DIRT[3]); g.set(4, 0, DIRT[3]); g.set(6, 1, DIRT[2]);
    g.set(1, 8, DIRT[3]); g.set(2, 8, DIRT[2]); g.set(3, 8, DIRT[1]); g.set(4, 8, SHADOW); g.set(5, 7, SHADOW);
  }],
  spear_broken: [24, 8, 'center', (g) => { // 두 도막 난 창
    g.line(1, 5, 10, 3, WOOD[3]); g.line(1, 6, 10, 4, WOOD[1]);
    g.line(13, 3, 19, 2, WOOD[3]); g.line(13, 4, 19, 3, WOOD[1]); g.set(12, 3, WOOD[2]);
    for (const [x, y, c] of [[20, 1, STONE[5]], [21, 1, STONE[4]], [22, 2, STONE[3]], [20, 2, STONE[4]], [21, 2, STONE[3]], [20, 3, STONE[2]], [23, 2, STONE[2]]]) g.set(x, y, c);
    g.outline(WOOD[0]); g.shadow();
  }],
  shield_fallen: [15, 11, 'center', (g) => { // 눕혀진 둥근 나무 방패: 쇠 테, 가운데 쇠못, 위가 밝다
    for (let y = 0; y < 11; y++) for (let x = 0; x < 15; x++) {
      const dx = (x - 7) / 6.5, dy = (y - 5) / 4.6, d = dx * dx + dy * dy;
      if (d > 1) continue;
      g.set(x, y, d > 0.72 ? (dx + dy < -0.3 ? STONE[4] : STONE[2]) : ((x + (y > 5 ? 1 : 0)) % 4 === 0 ? WOOD[1] : dy < -0.2 ? WOOD[3] : WOOD[2]));
    }
    g.set(7, 5, STONE[4]); g.set(8, 5, STONE[2]); g.set(7, 6, STONE[2]); g.set(6, 4, STONE[5]);
    g.set(11, 3, WOOD[1]); g.set(10, 4, WOOD[1]); // 칼자국
    g.outline(WOOD[0]); g.shadow();
  }],
  banner_scrap: [14, 9, 'center', (g) => { // 찢어진 깃발 조각: 접힌 천, 해진 가장자리
    const r = rng(41);
    for (let y = 1; y < 8; y++) for (let x = 1; x < 13; x++) {
      if ((x > 9 && y > 5) || (x < 3 && y < 3) || (x === 12 && r() < 0.5) || (y === 7 && r() < 0.45)) continue;
      const fold = Math.sin((x + y * 0.5) * 1.1);
      g.set(x, y, fold > 0.4 ? BLOOD[2] : fold > -0.4 ? BLOOD[1] : BLOOD[0]);
    }
    for (let x = 2; x < 11; x += 4) g.set(x, 3, DIRT[3]); // 바랜 무늬
    g.shadow();
  }],
  rock_big: [12, 9, [6, 7], (g) => rock(g, 6, 4.5, 5, 3.6, 11)],
  rock_mid: [9, 7, [4, 5], (g) => rock(g, 4.5, 3.5, 3.6, 2.6, 12)],
  rock_small: [6, 5, [3, 3], (g) => rock(g, 3, 2.5, 2.2, 1.7, 13)],
  rock_mossy: [12, 9, [6, 7], (g) => { rock(g, 6, 4.5, 5, 3.6, 14); for (const [x, y, c] of [[3, 2, MOSS[2]], [4, 2, MOSS[1]], [2, 3, MOSS[1]], [5, 1, MOSS[2]], [3, 3, MOSS[0]]]) g.set(x, y, c); }],
  pebbles: [12, 7, 'center', (g) => { const r = rng(15); for (let i = 0; i < 7; i++) { const x = 1 + Math.floor(r() * 9), y = 1 + Math.floor(r() * 4); g.set(x, y, STONE[4]); g.set(x + 1, y, STONE[3]); g.set(x + 1, y + 1, STONE[1]); } }],
  skull: [10, 9, 'center', (g) => { // 해골 (앞을 보고 누움): 두 눈구멍, 코, 이. 뼈는 바랜 돌빛으로 낮춘다
    const rows = ['..dddd..', '.deeeed.', 'deeeeeec', 'ebbeebbc', 'ebbeebbc', 'ceeaeecc', '.cbcbcc.', '..cccc..'];
    const map = { c: STONE[2], d: STONE[4], e: STONE[3], b: STONE[0], a: STONE[1] };
    rows.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.') g.set(x + 1, y, map[ch]); }));
    g.shadow();
  }],
  bones: [12, 6, 'center', (g) => { // 흩어진 뼈 두 개
    g.line(1, 3, 7, 1, STONE[4]); g.line(1, 4, 7, 2, STONE[2]); g.set(0, 3, STONE[4]); g.set(8, 1, STONE[3]);
    g.line(6, 4, 10, 4, STONE[3]); g.set(5, 4, STONE[4]); g.set(11, 4, STONE[3]); g.set(11, 3, STONE[2]);
    g.shadow();
  }],
  blood_splat: [14, 9, 'center', (g) => blood(g, 7, 4.5, 5.5, 3.2, 21, true)],
  blood_drops: [11, 7, 'center', (g) => { const r = rng(22); for (let i = 0; i < 6; i++) { const x = 1 + Math.floor(r() * 8), y = 1 + Math.floor(r() * 5); g.set(x, y, BLOOD[1]); if (i % 2) g.set(x + 1, y, BLOOD[0]); } g.set(5, 3, BLOOD[2]); }],
  blood_smear: [18, 7, 'center', (g) => { // 끌린 자국: 오른쪽으로 갈수록 엷다
    for (let x = 1; x < 17; x++) { const th = x < 6 ? 3 : x < 12 ? 2 : 1; for (let k = 0; k < th; k++) if ((x * 7 + k * 3) % 5) g.set(x, 2 + k + (x > 9 ? 1 : 0), x < 5 ? BLOOD[1] : BLOOD[0]); }
    g.set(2, 2, BLOOD[2]); g.set(3, 3, BLOOD[2]);
  }],
  scorch: [26, 15, 'center', (g) => { // 탄 자국: 그을음(반투명)이 가운데 짙고 가장자리 엷다
    const r = rng(31);
    for (let y = 0; y < 15; y++) for (let x = 0; x < 26; x++) {
      const dx = (x - 12.5) / 12, dy = (y - 7) / 6.5, d = dx * dx + dy * dy + (r() - 0.5) * 0.35;
      if (d < 0.35) g.set(x, y, alpha(SOOT, 0.6)); else if (d < 0.7) g.set(x, y, alpha(SOOT, 0.45)); else if (d < 1) g.set(x, y, alpha(SOOT, 0.35));
    }
    for (let i = 0; i < 6; i++) g.set(6 + Math.floor(r() * 14), 4 + Math.floor(r() * 7), ASH[1]); // 재
  }],
  crater: [22, 13, 'center', (g) => { // 구덩이: 안은 어둡고, 위·왼쪽 안벽은 그늘, 아래·오른쪽 안벽은 빛. 둘레에 흙이 솟음
    for (let y = 0; y < 13; y++) for (let x = 0; x < 22; x++) {
      const dx = (x - 10.5) / 10, dy = (y - 6) / 5.5, d = dx * dx + dy * dy;
      if (d > 1) continue;
      if (d > 0.62) g.set(x, y, dx + dy < -0.2 ? DIRT[3] : DIRT[2]); // 솟은 둘레 (왼쪽 위가 빛)
      else if (d > 0.42) g.set(x, y, dx + dy < 0 ? DIRT[0] : DIRT[3]); // 안벽
      else g.set(x, y, DIRT[1]);
    }
    const r = rng(33); for (let i = 0; i < 4; i++) g.set(7 + Math.floor(r() * 8), 4 + Math.floor(r() * 4), alpha(SOOT, 0.5));
    for (const [x, y] of [[1, 9], [20, 3], [18, 11], [3, 2]]) g.set(x, y, DIRT[2]); // 튄 흙
  }],
};
function rock(g, cx, cy, rx, ry, seed) { // 바위: 왼쪽 위 면이 밝고 오른쪽 아래가 어둡다. 외곽선은 가장 어두운 돌
  const r = rng(seed);
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) {
    const dx = (x - cx) / rx, dy = (y - cy) / ry, d = dx * dx + dy * dy + (r() - 0.5) * 0.15;
    if (d > 1) continue;
    const lit = -(dx + dy) * 0.5 + (1 - d) * 0.3;
    g.set(x, y, lit > 0.5 ? STONE[3] : lit > 0.05 ? STONE[2] : STONE[1]); // 대비를 낮게: 가장 밝은 면도 중간 돌빛
  }
  g.set(Math.round(cx + rx * 0.2), Math.round(cy - ry * 0.1), STONE[1]); // 금
  g.outline(STONE[0]); g.shadow();
}
function blood(g, cx, cy, rx, ry, seed, splash) { // 핏자국: 마른 피는 어둡고, 가운데만 조금 밝다
  const r = rng(seed);
  for (let y = 0; y < g.h; y++) for (let x = 0; x < g.w; x++) {
    const dx = (x - cx) / rx, dy = (y - cy) / ry, d = dx * dx + dy * dy + (r() - 0.5) * 0.5;
    if (d < 0.25) g.set(x, y, BLOOD[2]); else if (d < 0.6) g.set(x, y, BLOOD[1]); else if (d < 1) g.set(x, y, BLOOD[0]);
  }
  if (splash) for (let i = 0; i < 5; i++) g.set(Math.floor(r() * g.w), Math.floor(r() * g.h), BLOOD[0]);
}

// ---------- 시트로 묶기 (줄 쌓기) ----------
function build() {
  const SHEET_W = 128, items = [];
  let x = 0, y = 0, rowH = 0;
  for (const [name, [w, h, origin, draw]] of Object.entries(DECALS)) {
    const g = canvas(w, h); draw(g);
    if (x + w > SHEET_W) { x = 0; y += rowH + 1; rowH = 0; }
    items.push({ name, g, x, y, origin: origin === 'center' ? [Math.floor(w / 2), Math.floor(h / 2)] : origin });
    x += w + 1; rowH = Math.max(rowH, h);
  }
  const H = y + rowH, o = new Uint8Array(SHEET_W * H * 4), json = {};
  for (const it of items) {
    for (let yy = 0; yy < it.g.h; yy++) for (let xx = 0; xx < it.g.w; xx++) { const c = it.g.px[yy * it.g.w + xx]; if (c) o.set(c, ((it.y + yy) * SHEET_W + it.x + xx) * 4); }
    json[it.name] = { rect: [it.x, it.y, it.g.w, it.g.h], origin: it.origin };
  }
  return { w: SHEET_W, h: H, rgba: o, json };
}
if (require.main === module) {
  const s = build();
  writePng(path.join(OUT, 'decals.png'), s.w, s.h, s.rgba);
  fs.writeFileSync(path.join(OUT, 'decals.json'), JSON.stringify(s.json, null, 1) + '\n');
  console.log('decals.png', s.w + 'x' + s.h, Object.keys(s.json).length + '개');
}
module.exports = { build };
