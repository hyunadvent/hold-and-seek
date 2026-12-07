// 디펜스 전장 바닥 그림 (docs/art/defense_battlefield.md 4-1): node tools/battlefield_tiles/build.js
// 만드는 것 (assets/tiles/battlefield/):
//   ground.png  16x16 바닥 타일. 가로 4칸(같은 종류의 변형 4가지) x 세로 8줄(종류). 칸마다 가장자리가 이어진다(이음매 없음).
//     줄 0 풀 (짓밟힌 올리브)       줄 1 많이 짓밟힌 풀 (눕혀진 풀, 흙이 비친다)
//     줄 2 흙                       줄 3 진흙 (젖은 웅덩이)
//     줄 4 풀 → 흙 경계 (풀 바탕에 흙 덩이)   줄 5 흙 → 풀 경계 (흙 바탕에 풀 포기)
//     줄 6 바퀴 자국 (0·1 세로, 2·3 가로)     줄 7 탄 땅 (재와 숯)
// 색은 문서 3절의 경사만 쓴다. 빛은 왼쪽 위에서 온다: 솟은 것은 왼쪽 위가 밝고 오른쪽 아래가 어둡다. 파인 것은 그 반대.
// 모양은 씨앗값으로 정해진다 (다시 돌려도 같다). 모든 수치는 [임시].
const fs = require('fs'), path = require('path');
const { writePng } = require('../chris_sprite/png');
const OUT = path.join(__dirname, '..', '..', 'assets', 'tiles', 'battlefield');
const T = 16;

const hex = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16), 255];
const GRASS = ['#232a1c', '#323d24', '#45512c', '#5a6535', '#727a45'].map(hex);
const DIRT = ['#211a16', '#33271f', '#4a3a2b', '#64503a', '#7e6a4e'].map(hex);
const SOOT = hex('#141216');
const ASH = ['#33313a', '#4a4750', '#625e63'].map(hex); // 성벽 돌 경사에서 빌린 잿빛

// ---------- 씨앗 난수와 이어지는 노이즈 ----------
function rng(seed) { let s = seed >>> 0 || 1; return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
// period 칸마다 되풀이되는 값 노이즈 (타일 가장자리가 이어지게)
function tileNoise(seed, period) {
  const r = rng(seed), v = Array.from({ length: period * period }, () => r());
  const at = (x, y) => v[((y % period) + period) % period * period + ((x % period) + period) % period];
  const sm = (t) => t * t * (3 - 2 * t);
  return (x, y) => { // x, y: 0~16 타일 좌표
    const fx = x / T * period, fy = y / T * period, x0 = Math.floor(fx), y0 = Math.floor(fy), tx = sm(fx - x0), ty = sm(fy - y0);
    const a = at(x0, y0), b = at(x0 + 1, y0), c = at(x0, y0 + 1), d = at(x0 + 1, y0 + 1);
    return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty;
  };
}
const fbm = (seed) => { const n1 = tileNoise(seed, 2), n2 = tileNoise(seed + 7, 4), n3 = tileNoise(seed + 13, 8); return (x, y) => n1(x, y) * 0.5 + n2(x, y) * 0.32 + n3(x, y) * 0.18; };
// 4x4 순서 디더 (경사 사이를 부드럽게)
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
const dither = (x, y) => (BAYER[y & 3][x & 3] + 0.5) / 16;

// ---------- 타일 ----------
const blankTile = () => Array.from({ length: T * T }, () => null);
const wrap = (v) => ((v % T) + T) % T;
const set = (t, x, y, c) => { t[wrap(y) * T + wrap(x)] = c; };
const get = (t, x, y) => t[wrap(y) * T + wrap(x)];
// 경사 ramp를 노이즈 값 v(0~1)로 고른다. lo~hi 칸만 쓴다.
const pick = (ramp, v, x, y, lo, hi) => ramp[Math.max(lo, Math.min(hi, Math.floor(lo + (v * (hi - lo + 1)) + dither(x, y) - 0.5)))];

// 바탕: 넓은 두 색 덩어리 (lo 색 바탕에 hi 색 얼룩). 경계만 디더로 섞는다. cut이 클수록 hi 얼룩이 적다.
function base(seed, ramp, lo, hi, cut = 0.5) {
  const t = blankTile(), n = fbm(seed);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) { const v = n(x, y) - cut + (dither(x, y) - 0.5) * 0.08; set(t, x, y, ramp[v > 0 ? hi : lo]); }
  return t;
}
// 풀 포기: 아래 뿌리는 어둡고 위 끝은 밝다. 빛이 왼쪽 위라 왼쪽 잎이 더 밝다.
function tuft(t, x, y, r, tall) {
  const h = tall ? 3 : 2;
  for (let i = 0; i < h; i++) set(t, x, y - i, i === h - 1 ? GRASS[4] : GRASS[3]);
  if (r() < 0.7) { set(t, x - 1, y - 1, GRASS[3]); set(t, x - 1, y, GRASS[2]); }
  if (r() < 0.7) { set(t, x + 1, y - 1, GRASS[2]); }
  set(t, x + 1, y + 1, GRASS[0]); set(t, x, y + 1, GRASS[1]); // 포기 아래 그늘
}
// 돌멩이: 왼쪽 위 밝음, 오른쪽 아래 그늘
function pebble(t, x, y, r, big) {
  if (big) {
    set(t, x, y, DIRT[4]); set(t, x + 1, y, DIRT[3]); set(t, x, y + 1, DIRT[3]); set(t, x + 1, y + 1, DIRT[2]);
    set(t, x + 2, y + 1, DIRT[0]); set(t, x + 1, y + 2, DIRT[0]); set(t, x + 2, y + 2, DIRT[0]);
  } else { set(t, x, y, DIRT[3]); set(t, x + 1, y + 1, DIRT[0]); }
}

function grassTile(v, heavy) {
  const seed = (heavy ? 200 : 100) + v * 17, r = rng(seed);
  const t = base(seed, GRASS, heavy ? 1 : 2, heavy ? 2 : 1, heavy ? 0.45 : 0.6);
  if (heavy) {
    // 눕혀진 풀: 왼쪽 위 → 오른쪽 아래로 짓눌린 줄. 사이로 흙이 비친다.
    for (let k = 0; k < 3; k++) {
      const x0 = Math.floor(r() * T), y0 = Math.floor(r() * T), len = 3 + Math.floor(r() * 4);
      for (let i = 0; i < len; i++) { set(t, x0 + i, y0 + (i >> 1), GRASS[3]); set(t, x0 + i, y0 + (i >> 1) + 1, GRASS[1]); }
    }
    const n = fbm(seed + 50);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) if (n(x, y) > 0.64) set(t, x, y, DIRT[2]);
    for (let k = 0; k < 3; k++) tuft(t, Math.floor(r() * T), Math.floor(r() * T), r, false);
  } else {
    const n = fbm(seed + 50);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) if (n(x, y) > 0.76) set(t, x, y, DIRT[2]); // 드문 흙
    for (let k = 0; k < 5; k++) tuft(t, Math.floor(r() * T), Math.floor(r() * T), r, r() < 0.4);
  }
  return t;
}
function dirtTile(v) {
  const seed = 300 + v * 17, r = rng(seed);
  const t = base(seed, DIRT, 2, 1, 0.58);
  // 마른 금: 어두운 가는 줄
  for (let k = 0; k < 1; k++) {
    let x = Math.floor(r() * T), y = Math.floor(r() * T);
    for (let i = 0; i < 5; i++) { set(t, x, y, DIRT[0]); set(t, x + 1, y, DIRT[3]); x += r() < 0.5 ? 1 : 0; y += 1; }
  }
  for (let k = 0; k < 3; k++) pebble(t, Math.floor(r() * T), Math.floor(r() * T), r, k === 0);
  // 발자국: 작은 파인 자리 (위 왼쪽이 어둡고 아래 오른쪽 가장자리가 밝다)
  if (v % 2 === 0) { const x = Math.floor(r() * 12), y = Math.floor(r() * 12); for (const [a, b, c] of [[0, 0, 0], [1, 0, 1], [0, 1, 1], [1, 1, 1], [2, 1, 3], [1, 2, 3], [0, 2, 1]]) set(t, x + a, y + b, DIRT[c]); }
  return t;
}
function mudTile(v) {
  const seed = 400 + v * 17, r = rng(seed);
  const t = base(seed, DIRT, 1, 2, 0.6);
  // 웅덩이: 가장 어두운 물. 오른쪽 아래 가장자리에 빛 반사(파인 곳이라 오른쪽 아래 벽이 빛을 받는다)
  const n = fbm(seed + 9);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) if (n(x, y) > 0.6) set(t, x, y, DIRT[0]);
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    if (n(x, y) > 0.6 && n(x + 1, y + 1) <= 0.6) set(t, x + 1, y + 1, DIRT[3]);
    if (n(x, y) > 0.68 && dither(x, y) < 0.12) set(t, x, y, DIRT[2]); // 물에 비친 하늘빛 점
  }
  // 진흙에 찍힌 자국 (말굽·발)
  for (let k = 0; k < 2; k++) { const x = Math.floor(r() * T), y = Math.floor(r() * T); set(t, x, y, DIRT[0]); set(t, x + 1, y, DIRT[0]); set(t, x, y + 1, DIRT[1]); set(t, x + 2, y + 1, DIRT[3]); set(t, x + 1, y + 2, DIRT[3]); }
  return t;
}
// 섞인 땅: grassOnTop이면 풀 바탕에 흙 덩이, 아니면 흙 바탕에 풀 포기
function blendTile(v, grassOnTop) {
  const seed = (grassOnTop ? 500 : 600) + v * 17, r = rng(seed);
  const g = grassTile(v + 8, false), d = dirtTile(v + 8);
  const n = fbm(seed);
  const cut = grassOnTop ? 0.6 : 0.42; // 흙이 되는 노이즈 높이
  const t = blankTile();
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) set(t, x, y, n(x, y) > cut ? get(d, x, y) : get(g, x, y));
  // 경계: 풀 쪽에서 흙으로 그늘이 진다 (오른쪽 아래로)
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
    const isDirt = n(x, y) > cut;
    if (!isDirt && n(x + 1, y + 1) > cut) set(t, x + 1, y + 1, DIRT[1]);
    if (!isDirt && n(x, y - 1) > cut && dither(x, y) < 0.5) set(t, x, y - 1, GRASS[3]); // 흙 위로 삐져나온 풀끝
  }
  if (!grassOnTop) for (let k = 0; k < 4; k++) tuft(t, Math.floor(r() * T), Math.floor(r() * T), r, false);
  return t;
}
// 바퀴 자국: 두 줄 홈. vertical이면 세로로, 아니면 가로로 지난다.
function rutTile(v, vertical) {
  const seed = 700 + v * 17;
  const t = v % 2 ? mudTile(v + 4) : dirtTile(v + 4);
  const groove = (a) => { // a: 홈의 가로(또는 세로) 자리, 너비 2
    for (let s = 0; s < T; s++) {
      const wob = Math.round(Math.sin((s + seed) * 0.7) * 0.4);
      const p = (o, c) => (vertical ? set(t, a + wob + o, s, c) : set(t, s, a + wob + o, c));
      p(-1, DIRT[0]); p(0, DIRT[1]); p(1, DIRT[1]); p(2, DIRT[3]); // 왼쪽(위) 벽은 그늘, 오른쪽(아래) 벽은 빛
      if ((s + v) % 5 === 0) p(0, DIRT[0]);
    }
  };
  groove(3); groove(11);
  return t;
}
function burntTile(v) {
  const seed = 800 + v * 17, r = rng(seed);
  const n = fbm(seed), t = blankTile();
  // 탄 땅: 어두운 흙 바탕에 숯 얼룩 (너무 검으면 구멍처럼 보여서 숯은 얼룩으로만)
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) { const v = n(x, y) + (dither(x, y) - 0.5) * 0.08; set(t, x, y, v > 0.6 ? SOOT : v > 0.4 ? DIRT[0] : DIRT[1]); }
  // 숯 조각과 재 점
  for (let k = 0; k < 4; k++) { const x = Math.floor(r() * T), y = Math.floor(r() * T); set(t, x, y, SOOT); set(t, x + 1, y, SOOT); set(t, x, y - 1, ASH[1]); }
  for (let k = 0; k < 6; k++) set(t, Math.floor(r() * T), Math.floor(r() * T), r() < 0.5 ? ASH[1] : ASH[2]);
  // 타다 남은 풀 몇 포기
  for (let k = 0; k < 2; k++) { const x = Math.floor(r() * T), y = Math.floor(r() * T); set(t, x, y, GRASS[1]); set(t, x, y - 1, GRASS[0]); }
  return t;
}

const ROWS = [
  (v) => grassTile(v, false), (v) => grassTile(v, true), dirtTile, mudTile,
  (v) => blendTile(v, true), (v) => blendTile(v, false), (v) => rutTile(v, v < 2), burntTile,
];
function buildGround() {
  const W = T * 4, H = T * ROWS.length, o = new Uint8Array(W * H * 4);
  ROWS.forEach((make, row) => { for (let v = 0; v < 4; v++) { const t = make(v); for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) o.set(t[y * T + x], ((row * T + y) * W + v * T + x) * 4); } });
  return { w: W, h: H, rgba: o };
}

// ---------- 덩이 (patches.png) ----------
// 풀 바탕 위에 겹쳐 그리는, 가장자리가 들쭉날쭉한 흙·진흙·짓밟힌 풀 덩이. 바깥은 투명하다.
// 타일만 쓰면 종류가 16칸마다 바뀌어 바둑판처럼 보이므로, 바탕은 풀 타일로 깔고 이 덩이를 겹쳐 흙길과 진흙을 만든다.
// 칸: 64x40 한 칸씩 가로로. 줄 0 흙 덩이 4개, 줄 1 진흙 덩이 4개, 줄 2 짓밟힌 풀 덩이 4개, 줄 3 불탄 땅 덩이 4개. 덩이 크기는 칸마다 다르다 (칸 안 가운데).
// 불탄 땅 덩이는 가운데만 숯과 재이고, 바깥으로 갈수록 그을린 풀이 점점 성기게 빠져(디더) 풀 바탕으로 흐려진다 (2026-12-07 디펜스 세션 요청).
const PW = 64, PH = 40;
const PATCH_SIZES = [[60, 36], [46, 30], [36, 24], [26, 18]];
// 불탄 땅 덩이: d < CORE 는 탄 땅, 그 바깥 ~ 1 은 그을린 풀(디더로 성기게, 바깥일수록 반투명).
function burntPatch(v) {
  const seed = 1300 + v * 31, r = rng(seed);
  const [w, h] = PATCH_SIZES[v];
  const cx = PW / 2, cy = PH / 2, CORE = 0.3;
  const n = tileNoise(seed, 4), n2 = tileNoise(seed + 3, 8);
  const n3 = tileNoise(seed + 5, 8), n4 = tileNoise(seed + 9, 16); // 가운데 무늬 (덩이 크기로 펴서 타일 되풀이가 보이지 않게)
  const o = Array.from({ length: PW * PH }, () => null);
  for (let y = 0; y < PH; y++) for (let x = 0; x < PW; x++) {
    const dx = (x + 0.5 - cx) / (w / 2), dy = (y + 0.5 - cy) / (h / 2);
    const d = dx * dx + dy * dy + (n(x * T / PW, y * T / PH) - 0.5) * 0.5 + (n2(x * T / PW, y * T / PH) - 0.5) * 0.3;
    if (d >= 1) continue;
    if (d < CORE) {
      const m = n3(x * T / PW, y * T / PH) * 0.6 + n4(x * T / PW, y * T / PH) * 0.4 + (CORE - d) * 0.5 + (dither(x, y) - 0.5) * 0.1;
      o[y * PW + x] = m > 0.68 ? SOOT : m > 0.5 ? DIRT[0] : DIRT[1];
      continue;
    }
    const t = (d - CORE) / (1 - CORE); // 0 안쪽 ~ 1 바깥
    if (dither(x, y) < t) continue; // 바깥일수록 빠진다
    const c = t < 0.3 ? DIRT[0] : t < 0.6 ? DIRT[1] : GRASS[0];
    o[y * PW + x] = [c[0], c[1], c[2], Math.round(255 * (1 - t * 0.6))];
  }
  // 바깥 그을린 풀 위 재 점
  for (let k = 0; k < 8; k++) { const x = Math.floor(cx + (r() - 0.5) * w * 0.9), y = Math.floor(cy + (r() - 0.5) * h * 0.9); if (o[y * PW + x]) o[y * PW + x] = r() < 0.5 ? ASH[1] : ASH[2]; }
  return o;
}
function patch(kind, v) {
  if (kind === 3) return burntPatch(v);
  const seed = 900 + kind * 100 + v * 31, r = rng(seed);
  const [w, h] = PATCH_SIZES[v];
  const cx = PW / 2, cy = PH / 2;
  const n = tileNoise(seed, 4), n2 = tileNoise(seed + 3, 8);
  const inside = (x, y) => { const dx = (x + 0.5 - cx) / (w / 2), dy = (y + 0.5 - cy) / (h / 2); return dx * dx + dy * dy + (n(x * T / PW, y * T / PH) - 0.5) * 0.9 + (n2(x * T / PW, y * T / PH) - 0.5) * 0.35 < 1; };
  const fill = kind === 0 ? dirtTile(v + 12) : kind === 1 ? mudTile(v + 12) : grassTile(v + 12, true);
  const o = Array.from({ length: PW * PH }, () => null);
  for (let y = 0; y < PH; y++) for (let x = 0; x < PW; x++) if (inside(x, y)) o[y * PW + x] = get(fill, x, y);
  const at = (x, y) => (x >= 0 && y >= 0 && x < PW && y < PH ? o[y * PW + x] : null);
  if (kind !== 2) {
    // 파인 땅: 위·왼쪽 가장자리 안쪽은 풀 턱에 가려 그늘 (빛이 왼쪽 위), 아래·오른쪽 가장자리 안쪽은 밝다
    const rim = [];
    for (let y = 0; y < PH; y++) for (let x = 0; x < PW; x++) {
      if (!at(x, y)) continue;
      if (!at(x, y - 1) || !at(x - 1, y)) rim.push([x, y, DIRT[kind === 1 ? 0 : 1]]);
      else if (!at(x, y + 1) || !at(x + 1, y)) rim.push([x, y, DIRT[kind === 1 ? 2 : 3]]);
    }
    for (const [x, y, c] of rim) o[y * PW + x] = c;
    // 가장자리 위로 삐져나온 풀끝
    for (let y = 1; y < PH; y++) for (let x = 0; x < PW; x++) if (at(x, y) && !at(x, y - 1) && r() < 0.25) { o[y * PW + x] = GRASS[3]; if (y + 1 < PH && at(x, y + 1)) o[(y + 1) * PW + x] = GRASS[1]; }
  }
  return o;
}
function buildPatches() {
  const W = PW * 4, H = PH * 4, o = new Uint8Array(W * H * 4);
  for (let k = 0; k < 4; k++) for (let v = 0; v < 4; v++) { const p = patch(k, v); for (let y = 0; y < PH; y++) for (let x = 0; x < PW; x++) { const c = p[y * PW + x]; if (c) o.set(c, ((k * PH + y) * W + v * PW + x) * 4); } }
  return { w: W, h: H, rgba: o };
}

if (require.main === module) {
  fs.mkdirSync(OUT, { recursive: true });
  const g = buildGround();
  writePng(path.join(OUT, 'ground.png'), g.w, g.h, g.rgba);
  console.log('ground.png', g.w + 'x' + g.h);
  const p = buildPatches();
  writePng(path.join(OUT, 'patches.png'), p.w, p.h, p.rgba);
  console.log('patches.png', p.w + 'x' + p.h);
}
module.exports = { buildGround, buildPatches, PW, PH, GRASS, DIRT, SOOT, ASH, hex, rng, fbm, dither, T };
