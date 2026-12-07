// 배경 겹: 하늘, 먼 겹, 땅 띠, 가운데 겹, 앞 겹. 모두 가로 640px로 이어 붙일 수 있다. [임시]
'use strict';
const C = require('./common');
const { W, Cv, mix, alpha, dark, hash, rng, pick, haze, fbm1, fbm2, noise1 } = C;
const P = require('./painters');
const { REGIONS, SHARED } = require('./regions');

// 겹 자리 (화면 640x304 기준, 지평선 y 96, 싸우는 땅 y 118~296)
const LAYOUT = {
  sky: { y: 0, h: 112 },
  far: { y: 16, h: 88 },
  ground: { y: 96, h: 208 },
  mid: { y: 0, h: 126 },
  front: { y: 274, h: 30 },
};
const MID_BASE = 120; // 가운데 겹 물체가 서는 줄 (가운데 겹 좌표 = 화면 좌표)
const dist = (a, b) => { const d = Math.abs(a - b) % W; return Math.min(d, W - d); };

// ---------- 하늘 ----------
function sky(R, seed) {
  const cv = new Cv(LAYOUT.sky.h), H = LAYOUT.sky.h;
  const cloud = fbm2(seed, [[160, 14, 0.55], [80, 8, 0.3], [40, 5, 0.15]]);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = Math.pow(y / (H - 1), 0.8);
    let c = pick(R.sky, t, x, y);
    // 왼쪽 위 해 빛 (흐린 해 질 녘)
    const g = Math.max(0, 1 - Math.hypot(dist(x, 120) / 220, (y - 18) / 90));
    if (g > 0) c = mix(c, R.glow, Math.min(0.35, g * g * 0.45) * (0.75 + 0.5 * C.dither(x, y)));
    // 구름 띠: 위는 밝고(빛) 아래는 어둡다
    const n = cloud(x, y) - (0.5 + 0.18 * (1 - y / H)), m = cloud(x, y + 2) - (0.5 + 0.18 * (1 - (y + 2) / H));
    if (n > 0.02 && y < H - 14) {
      const lit = m < 0.02 ? 0.25 : n - m > 0.01 ? -0.12 : 0.1;
      c = mix(c, lit > 0 ? R.glow : dark(R.sky[1], 0.1), Math.abs(lit) * (0.6 + 0.4 * C.dither(x, y)));
    }
    cv.set(x, y, c);
  }
  return cv;
}

// ---------- 먼 겹 (실루엣 두 줄) ----------
function far(R, kind, seed) {
  const cv = new Cv(LAYOUT.far.h), H = LAYOUT.far.h, y0 = LAYOUT.far.y;
  const fillCol = (x, top, col, edge) => { for (let y = Math.max(0, Math.round(top)); y < H; y++) cv.set(x, y, y === Math.round(top) && edge ? edge : col); };
  const back = fbm1(seed, [[160, 0.6], [64, 0.3], [32, 0.1]]), front = fbm1(seed + 9, [[128, 0.5], [40, 0.3], [16, 0.2]]);
  const lightBack = mix(R.farBack, R.horizon, 0.35), lightFront = mix(R.farFront, R.horizon, 0.25);
  if (kind === 'forest') {
    for (let x = 0; x < W; x++) fillCol(x, 54 + (back(x) - 0.5) * 22 - 8 * Math.max(0, Math.sin(x * 0.29) * hash(x >> 3, 1, seed)), R.farBack, lightBack);
    // 앞 줄: 전나무 꼭대기가 톱니처럼
    for (let x = 0; x < W; x++) {
      const base = 70 + (front(x) - 0.5) * 12, cell = Math.floor(x / 7), cx = cell * 7 + 3 + Math.floor(hash(cell, 2, seed) * 2);
      const peak = 7 + hash(cell, 3, seed) * 10, top = base - Math.max(0, peak - Math.abs(x - cx) * 2.4);
      fillCol(x, top, R.farFront, x < cx ? lightFront : null);
    }
  } else if (kind === 'capital') {
    for (let x = 0; x < W; x++) fillCol(x, 62 + (back(x) - 0.5) * 16, R.farBack, lightBack);
    // 무너진 도시: 성벽 줄 + 탑과 집 (윗면이 부서짐)
    const tops = new Float32Array(W).fill(76 + 0);
    for (let x = 0; x < W; x++) tops[x] = 74 + (front(x) - 0.5) * 6 - (hash(x >> 2, 9, seed) < 0.5 ? 1 : 0);
    const r = rng(seed);
    for (let k = 0; k < 11; k++) {
      const cx = Math.floor(k * W / 11 + r() * 30), tw = 8 + Math.floor(r() * 12), th = 12 + r() * 30, broken = r();
      for (let i = 0; i < tw; i++) { let t = 74 - th; if (broken > 0.5 && i > tw * 0.5) t += (i - tw * 0.5) * 2.2 * broken; if (i % 4 < 2 && broken < 0.5) t -= 2; tops[(cx + i) % W] = Math.min(tops[(cx + i) % W], t + (hash(cx + i, 4, seed) < 0.25 ? 1 : 0)); }
    }
    for (let x = 0; x < W; x++) fillCol(x, tops[x], R.farFront, tops[(x + W - 1) % W] > tops[x] ? lightFront : null);
  } else {
    // 헬그림: 날카로운 검은 바위산 (뾰족한 능선)
    const ridge = (x, s, cell) => { const f = x / cell, i = Math.floor(f), t = f - i, a = hash(((i % (W / cell)) + W / cell) % (W / cell), 0, s), b = hash((((i + 1) % (W / cell)) + W / cell) % (W / cell), 0, s); return 1 - Math.abs(t - 0.5) * 2 * (0.5 + 0.5 * Math.min(a, b)) - 0.3 * (a + b) * 0.5 + 0.3 * Math.max(a, b); };
    for (let x = 0; x < W; x++) fillCol(x, 60 - ridge(x, seed, 80) * 26 - ridge(x, seed + 3, 32) * 6, R.farBack, lightBack);
    for (let x = 0; x < W; x++) { const t = 80 - ridge(x, seed + 7, 64) * 34 - ridge(x, seed + 8, 20) * 8; fillCol(x, t, R.farFront, ridge(x + 1, seed + 7, 64) < ridge(x, seed + 7, 64) ? null : lightFront); }
    // 바위산 발치의 붉은 빛 (옅게)
    for (let y = H - 16; y < H; y++) for (let x = 0; x < W; x++) cv.set(x, y, R.glow, 0.12 * ((y - (H - 16)) / 16) * (0.5 + 0.5 * C.dither(x, y)));
  }
  // 지평선 쪽 옅은 안개
  for (let y = H - 22; y < H; y++) for (let x = 0; x < W; x++) if (cv.get(x, y)) cv.set(x, y, R.horizon, 0.28 * (y - (H - 22)) / 22);
  return cv;
}

// ---------- 땅 띠 ----------
// 위(먼 곳)는 무늬가 납작하고 흐리며, 아래(가까운 곳)는 크고 또렷하다. 대비는 낮게 (영웅과 몬스터가 먼저 보이게).
function groundTex(R, base, seed, { contrast = 0.5, mid = 0.55, path = null, patch = null } = {}) {
  const cv = new Cv(LAYOUT.ground.h), H = LAYOUT.ground.h;
  const n = fbm2(seed, [[128, 40, 0.5], [64, 18, 0.3], [20, 7, 0.2]]), pn = fbm1(seed + 5, [[160, 0.6], [40, 0.4]]);
  const pe = fbm2(seed + 11, [[32, 10, 0.6], [8, 4, 0.4]]);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const t = y / H, ys = y * (0.45 + 0.55 * t) * 1.6;
    let c = pick(base, mid + (n(x, ys) - 0.5) * contrast * 2, x, y);
    if (path) { // 흙길 띠 (싸우는 곳 가운데)
      const cy = path.y + (pn(x) - 0.5) * path.wave, hw = path.w * (0.6 + 0.4 * t) + (pe(x, ys) - 0.5) * 10;
      const d = Math.abs(y - cy) - hw;
      const keepGrass = d > -5 && pe(x + 90, ys * 1.3) > 0.5 + (-d / 5) * 0.3;
      if (d < 0 && !keepGrass) c = mix(c, pick(path.ramp, path.mid + (n(x + 300, ys) - 0.5) * 0.5, x, y), d < -3 ? 0.85 : 0.55);
      else if (d < 2) c = dark(c, 0.08);
    }
    if (patch) { const v = pe(x + 200, ys * 0.7); if (v > patch.at) c = pick(patch.ramp, 0.4 + (v - patch.at) * 2, x, y); }
    c = haze(c, R.horizon, Math.pow(1 - t, 2.4) * 0.42);
    cv.set(x, y, c);
  }
  return cv;
}
// 흩뿌린 풀포기와 돌 (가까울수록 크고 많다, 대비 낮게)
function sprinkle(cv, R, seed, { tufts = 260, stones = 70, tuft = R.ground, stone = R.stone } = {}) {
  const r = rng(seed), H = cv.h;
  for (let i = 0; i < tufts; i++) {
    const t = Math.sqrt(r()), y = Math.floor(8 + t * (H - 10)), x = Math.floor(r() * W), hgt = 1 + Math.round(t * 2.5 * r());
    const hz = Math.pow(1 - y / H, 2.4) * 0.42;
    for (let k = 0; k < hgt; k++) { cv.set(x, y - k, haze(tuft[Math.min(tuft.length - 1, 3 + (k === hgt - 1 ? 1 : 0))] || tuft[tuft.length - 1], R.horizon, hz)); if (t > 0.5 && k === 0) cv.set(x + 1, y, haze(tuft[1], R.horizon, hz)); }
  }
  for (let i = 0; i < stones; i++) {
    const t = Math.sqrt(r()), y = Math.floor(6 + t * (H - 8)), x = Math.floor(r() * W), sw = 1 + Math.round(t * 3 * r()), hz = Math.pow(1 - y / H, 2.4) * 0.42;
    for (let k = 0; k < sw; k++) { cv.set(x + k, y, haze(stone[k === 0 ? 3 : 2] || stone[2], R.horizon, hz)); if (sw > 2) cv.set(x + k, y + 1, haze(stone[1], R.horizon, hz)); }
    cv.set(x + sw, y + 1, haze(dark(stone[1], 0.3), R.horizon, hz), 0.6);
  }
}
// 판석 (깨진 돌길). 줄 높이가 가까울수록 커진다. missing = 빠진 돌 비율
function paving(cv, S, R, seed, missing = 0.2, cover = 1) {
  // 비스듬히 내려다본 판석: 가까울수록 줄이 높고 돌이 넓다. 이음줄은 옅게 (대비 낮게).
  // cover: 덮인 정도 (1 이상이면 거의 다 덮임). missing: 낱돌이 빠진 비율
  const H = cv.h, keep = fbm2(seed + 3, [[160, 40, 0.6], [40, 14, 0.4]]);
  let y = 2, row = 0;
  while (y < H) {
    const rh = Math.max(2, Math.round(2 + (y / H) * 7)), sw = Math.round(rh * 4.2 + 4), off = Math.round(hash(row, 0, seed) * sw);
    for (let x = 0; x < W; x++) {
      const col = Math.floor((x + off) / sw), lx = (x + off) % sw;
      if (keep(x, y * 1.4) > 0.35 + cover * 0.45 || hash(col, row, seed) < missing) continue;
      const shade = hash(col, row, seed + 1), base = shade < 0.35 ? S[2] : S[3];
      for (let j = 0; j < rh; j++) {
        const yy = y + j; if (yy >= H) break;
        let c = base;
        if (j === rh - 1 || lx === 0) c = mix(base, S[1], 0.6);            // 이음줄 (아래·왼쪽)
        else if (j === 0) c = mix(base, S[4], 0.5);                        // 돌 윗가장자리 빛
        else if (hash(x, yy, seed + 2) < 0.04) c = mix(base, S[1], 0.4);   // 거친 면
        cv.set(x, yy, haze(c, R.horizon, Math.pow(1 - yy / H, 2.4) * 0.42));
      }
    }
    y += rh; row++;
  }
}

// ---------- 가운데 겹 ----------
// 물 띠 (호수·강·붉은 강): 건너편 기슭 + 물 + 이쪽 물가 돌. 물 띠는 화면 y 98~118
function waterBand(cv, R, Wt, seed, { red = false } = {}) {
  const r = rng(seed), top = 99, bot = 117, shoreN = fbm1(seed + 2, [[80, 0.6], [20, 0.4]]);
  for (let x = 0; x < W; x++) {
    const b = bot + Math.round((shoreN(x) - 0.5) * 4);
    for (let y = top - 2; y < b + 5; y++) {
      let c;
      if (y < top) c = haze(red ? SHARED.black[2] : R.ground[1], R.horizon, 0.4);       // 건너편 기슭
      else if (y < b) {
        const t = (y - top) / (b - top);
        c = pick(Wt.slice(0, 3), 0.25 + t * 0.6, x, y);
        const streak = Math.sin(x * 0.11 + y * 1.7 + hash(y, 0, seed) * 6) > 0.93 - (red ? 0.06 : 0);
        if (streak) c = Wt[red ? 5 : 3];
        if (y === top) c = Wt[red ? 4 : 3];
      } else if (y < b + 3) c = (x + y) % 5 === 0 ? (red ? SHARED.black[1] : R.stone[1]) : (red ? SHARED.black[3] : R.stone[2]); // 이쪽 물가 돌
      else c = dark(red ? SHARED.black[2] : R.stone[1], 0.2);
      cv.set(x, y, c);
    }
  }
  if (red) for (let y = top - 14; y < top + 4; y++) for (let x = 0; x < W; x++) cv.set(x, y, Wt[5], 0.1 * (1 - Math.abs(y - top + 4) / 14) * (0.6 + 0.6 * C.dither(x, y))); // 붉은 강 빛 번짐
  for (let i = 0; i < 10; i++) { const x = Math.floor(r() * W); for (let k = 0; k < 4; k++) cv.set(x + k, 108 + Math.floor(r() * 6), Wt[red ? 6 : 4], 0.7); }
}
// 안개 띠 (숲 바닥)
function mist(cv, R, y0, y1, a) { for (let y = y0; y < y1; y++) for (let x = 0; x < W; x++) { const t = 1 - Math.abs((y - (y0 + y1) / 2) / ((y1 - y0) / 2)); cv.set(x, y, R.horizon, a * t * (0.6 + 0.7 * C.dither(x, y))); } }
// 가로로 고르게 퍼진 자리 (k개, 이어 붙여도 간격이 맞다)
const spots = (k, seed, jitter = 0.6) => { const r = rng(seed); return Array.from({ length: k }, (_, i) => Math.round((i + 0.5 + (r() - 0.5) * jitter) * W / k)); };

function midLayer(region, variant) {
  const R = REGIONS[region], cv = new Cv(LAYOUT.mid.h), sky = R.horizon, seed = { forest: 300, capital: 400, hell: 500 }[region] + variant.length * 17;
  const r = rng(seed);
  const fogFar = { fog: 0.42, sky }, fogMid = { fog: 0.2, sky };
  const B = MID_BASE;
  if (region === 'forest') {
    if (variant === 'water') {
      for (const x of spots(26, seed, 0.9)) P.fir(cv, x, 100, 14 + Math.floor(r() * 10), R, fogFar);
      waterBand(cv, R, R.water, seed);
      for (const x of spots(4, seed + 1)) P.bush(cv, x, B + 2, 18, 8, R.leaf, fogMid);
    } else if (variant === 'rock') {
      for (const x of spots(7, seed, 0.9)) P.fir(cv, x, B - 8, 40 + Math.floor(r() * 30), R, fogFar);
      for (const x of spots(6, seed + 2)) P.boulder(cv, x, B + 2, 26 + Math.floor(r() * 22), 14 + Math.floor(r() * 14), R.stone, fogMid, R.moss);
      for (const x of spots(5, seed + 3)) P.boulder(cv, x + 30, B + 4, 10 + Math.floor(r() * 8), 6 + Math.floor(r() * 4), R.stone, {}, R.moss);
    } else if (variant === 'dense') {
      for (const x of spots(18, seed, 0.9)) P.fir(cv, x, B - 10, 56 + Math.floor(r() * 30), R, { fog: 0.5, sky });
      mist(cv, R, 70, 110, 0.35);
      for (const x of spots(12, seed + 1, 0.9)) P.fir(cv, x, B, 80 + Math.floor(r() * 36), R, { fog: 0.12, sky });
      for (const x of spots(9, seed + 2)) P.bush(cv, x + 20, B + 4, 24, 12, R.leaf, {});
    } else {
      for (const x of spots(12, seed, 0.9)) P.fir(cv, x, B - 10, 34 + Math.floor(r() * 24), R, fogFar);
      mist(cv, R, 82, 112, 0.25);
      for (const x of spots(6, seed + 1, 0.8)) P.fir(cv, x, B + 1, 60 + Math.floor(r() * 30), R, fogMid);
      for (const x of spots(7, seed + 2)) P.bush(cv, x + 35, B + 3, 28 + Math.floor(r() * 12), 13 + Math.floor(r() * 5), R.leaf, {});
    }
  } else if (region === 'capital') {
    const S = R.stone;
    if (variant === 'ruins') {
      for (const x of spots(5, seed, 0.6)) { const w = 40 + Math.floor(r() * 30), h = 40 + Math.floor(r() * 26); P.stoneWall(cv, x, B, w, h, S, fogMid, Math.floor(r() * 99), [[8, 12, 6, 10], [w - 16, 14, 6, 10]]); }
      for (const x of spots(6, seed + 1)) P.column(cv, x + 22, B + 2, 26 + Math.floor(r() * 26), S, {}, Math.floor(r() * 99));
      for (const x of spots(7, seed + 2)) P.boulder(cv, x + 10, B + 4, 10 + Math.floor(r() * 10), 5 + Math.floor(r() * 4), S, {});
    } else if (variant === 'scorched') {
      for (const x of spots(4, seed)) P.stoneWall(cv, x, B, 26 + Math.floor(r() * 20), 14 + Math.floor(r() * 12), S.map((c) => dark(c, 0.35)), fogMid, Math.floor(r() * 99));
      for (const x of spots(7, seed + 1)) P.deadTree(cv, x + 30, B + 2, 26 + Math.floor(r() * 16), SHARED.ash, null, {}, Math.floor(r() * 99));
      // 연기 기둥 (옅게, 바람에 오른쪽으로)
      for (const x0 of spots(3, seed + 5)) for (let y = 20; y < B; y++) { const cx = x0 + (B - y) * 0.35 + Math.sin(y * 0.15) * 3, w = 4 + (B - y) * 0.12; for (let dx = -w; dx <= w; dx++) cv.set(cx + dx, y, SHARED.ash[2], 0.22 * (1 - Math.abs(dx) / w) * ((y - 20) / (B - 20)) * (0.5 + C.dither(cx + dx, y))); }
    } else if (variant === 'water' || variant === 'red_river') {
      for (const x of spots(9, seed, 0.9)) P.deadTree(cv, x, 100, 14 + Math.floor(r() * 10), R.trunk, R.leaf, fogFar, Math.floor(r() * 99));
      waterBand(cv, R, variant === 'red_river' ? SHARED.river : R.water, seed, { red: variant === 'red_river' });
    } else if (variant === 'bridge') {
      bridgeBack(cv, R, SHARED.black, seed, true);
    } else if (variant === 'rock') {
      for (const x of spots(6, seed + 2)) P.boulder(cv, x, B + 2, 26 + Math.floor(r() * 22), 14 + Math.floor(r() * 14), S, fogMid, R.moss);
      for (const x of spots(4, seed + 3)) P.deadTree(cv, x + 40, B, 30 + Math.floor(r() * 14), R.trunk, R.leaf, fogMid, Math.floor(r() * 99));
    } else if (variant === 'dense') {
      for (const x of spots(14, seed, 0.9)) P.deadTree(cv, x, B - 6, 34 + Math.floor(r() * 18), R.trunk, R.leaf, { fog: 0.35, sky }, Math.floor(r() * 99));
      for (const x of spots(10, seed + 1, 0.9)) P.deadTree(cv, x + 20, B + 2, 48 + Math.floor(r() * 22), R.trunk, R.leaf, {}, Math.floor(r() * 99));
    } else {
      for (const x of spots(3, seed)) P.stoneWall(cv, x, B - 2, 30 + Math.floor(r() * 26), 14 + Math.floor(r() * 12), S, fogFar, Math.floor(r() * 99));
      for (const x of spots(5, seed + 1)) P.deadTree(cv, x + 50, B + 1, 34 + Math.floor(r() * 16), R.trunk, R.leaf, fogMid, Math.floor(r() * 99));
      P.cart(cv, spots(1, seed + 4)[0] + 90, B + 3, SHARED.wood, {});
      for (const x of spots(6, seed + 2)) P.boulder(cv, x + 15, B + 4, 8 + Math.floor(r() * 8), 4 + Math.floor(r() * 3), S, {});
    }
  } else {
    const S = R.stone;
    if (variant === 'dunes') {
      // 모래 언덕 두 줄 (뒤 줄은 흐리게). 왼쪽을 보는 비탈이 밝고, 능선에 빛줄
      for (const [base, amp, cells, fogT] of [[80, 22, [[128, 0.6], [64, 0.4]], 0.45], [100, 18, [[213.3333, 0.55], [80, 0.3], [32, 0.15]], 0.12]]) {
        const d = fbm1(seed + base, cells), top = (x) => base + (d(x) - 0.5) * amp * 2;
        for (let x = 0; x < W; x++) {
          const ty = top(x), sl = top(x + 2) - top(x - 2); // 오른쪽으로 갈수록 높아지면(-) 왼쪽 빛을 받는다
          for (let y = Math.round(ty); y < B + 4; y++) {
            const t = Math.min(1, (y - ty) / 18);
            let v = 0.6 - Math.max(-0.38, Math.min(0.38, sl * 0.2)) - t * 0.2;
            let c = pick(SHARED.sand.slice(1, 6), v, x, y);
            if (y === Math.round(ty)) c = sl < 0 ? SHARED.sand[5] : SHARED.sand[3];
            cv.set(x, y, haze(c, R.horizon, fogT * (1 - t * 0.5)));
          }
        }
      }
      for (const x of spots(4, seed + 3)) P.rockSpire(cv, x, 92, 10, 12, S, fogFar, Math.floor(r() * 99), true);
    } else if (variant === 'magic') {
      for (const x of spots(5, seed, 0.7)) P.magicTower(cv, x, B - 4, 44 + Math.floor(r() * 34), SHARED.magic, SHARED.crystal, fogMid, Math.floor(r() * 99));
      for (const x of spots(6, seed + 1)) P.crystal(cv, x + 30, B + 3, 8 + Math.floor(r() * 8), SHARED.crystal, {});
      for (const x of spots(4, seed + 2)) P.rockSpire(cv, x + 60, B, 14, 20, SHARED.black, {}, Math.floor(r() * 99));
    } else if (variant === 'red_river') {
      for (const x of spots(8, seed, 0.9)) P.rockSpire(cv, x, 99, 8 + Math.floor(r() * 6), 10 + Math.floor(r() * 12), SHARED.black, fogFar, Math.floor(r() * 99), true);
      waterBand(cv, R, SHARED.river, seed, { red: true });
    } else if (variant === 'bridge') {
      bridgeBack(cv, R, SHARED.black, seed, false);
    } else if (variant === 'rock') {
      for (const x of spots(5, seed)) P.rockSpire(cv, x, B, 30 + Math.floor(r() * 20), 40 + Math.floor(r() * 30), S, fogMid, Math.floor(r() * 99));
      for (const x of spots(7, seed + 2)) P.boulder(cv, x + 30, B + 3, 12 + Math.floor(r() * 12), 7 + Math.floor(r() * 6), S, {});
    } else {
      for (const x of spots(4, seed)) { for (let k = 0; k < 3; k++) P.rockSpire(cv, x + (k - 1) * 9, B - 2 + (k % 2) * 2, 12 + Math.floor(r() * 8), 22 + Math.floor(r() * 30) - k * 6, S, fogFar, Math.floor(r() * 99), true); }
      for (const x of spots(4, seed + 7)) P.boulder(cv, x + 60, B + 3, 30 + Math.floor(r() * 16), 12 + Math.floor(r() * 8), S, fogMid);
      for (const x of spots(5, seed + 1)) P.deadTree(cv, x + 40, B + 2, 28 + Math.floor(r() * 14), R.trunk, null, fogMid, Math.floor(r() * 99));
      for (const x of spots(6, seed + 2)) P.boulder(cv, x + 15, B + 4, 8 + Math.floor(r() * 8), 4 + Math.floor(r() * 3), SHARED.black.slice(1), {});
    }
  }
  return cv;
}
// 다리 위: 뒤쪽 난간 (낮은 돌 벽 + 기둥). 난간 너머로 강 건너편이 보인다
function bridgeBack(cv, R, S, seed, capital) {
  const top = 104, bot = 120;
  for (let x = 0; x < W; x++) for (let y = top; y < bot; y++) {
    const post = x % 64 < 8;
    if (!post && y < top + 4) continue;
    const yy = y - top, rowJ = yy % 5 === 4, j = (x + (Math.floor(yy / 5) % 2) * 6) % 12 === 0;
    let c = rowJ || j ? S[1] : S[3];
    if (y === top + 4 || (post && y === top)) c = S[4];
    if (post && x % 64 === 0) c = S[4]; if (post && x % 64 === 7) c = S[1];
    if (y === bot - 1) c = S[1];
    cv.set(x, y, c);
  }
  for (let x = 0; x < W; x++) { const post = x % 64 < 8; cv.set(x, post ? top - 1 : top + 3, S[0]); cv.set(x, bot, dark(S[0], 0.2), 0.6); }
  for (let x = 0; x < W; x += 64) { cv.set(x + 3, top - 3, S[4]); cv.set(x + 4, top - 3, S[3]); cv.rect(x + 2, top - 2, 4, 1, S[3]); } // 기둥 머리
}

// ---------- 앞 겹 (대비 낮게, 그늘진 색) ----------
function front(region, variant) {
  const R = REGIONS[region], cv = new Cv(LAYOUT.front.h), H = LAYOUT.front.h, r = rng(700 + region.length * 7 + variant.length);
  const sh = (c) => dark(c, 0.38);
  if (variant === 'bridge') {
    // 앞쪽 난간 윗면 (낮게, 아래 6px만)
    const S = SHARED.black;
    for (let x = 0; x < W; x++) for (let y = H - 6; y < H; y++) cv.set(x, y, sh(y === H - 6 ? S[4] : (x + (y % 2) * 6) % 12 === 0 ? S[1] : S[3]));
    return cv;
  }
  const blade = region === 'forest' ? R.ground : region === 'capital' ? R.ground : R.ground;
  const nBlades = variant === 'dense' ? 260 : region === 'hell' ? 40 : 170;
  for (let i = 0; i < nBlades; i++) {
    const x = Math.floor(r() * W), hgt = 3 + Math.floor(r() * (variant === 'dense' ? 14 : 8)), lean = (r() - 0.5) * 0.5;
    for (let k = 0; k < hgt; k++) cv.set(x + lean * k, H - 1 - k, sh(blade[k > hgt * 0.6 ? 3 : 2] || blade[2]));
  }
  const stones = region === 'hell' ? SHARED.black : R.stone;
  for (let i = 0; i < (region === 'hell' ? 16 : 8); i++) {
    const x = Math.floor(r() * W), w = 4 + Math.floor(r() * 8), h = 2 + Math.floor(r() * 3);
    for (let y = 0; y < h; y++) for (let k = 0; k < w; k++) { if ((y === 0 && (k === 0 || k === w - 1))) continue; cv.set(x + k, H - h + y, sh(y === 0 || k < 2 ? stones[3] : stones[2])); }
  }
  return cv;
}

// ---------- 땅 (지역 + 지형 변형) ----------
function groundLayer(region, variant) {
  const R = REGIONS[region], seed = { forest: 30, capital: 40, hell: 50 }[region];
  let cv;
  if (variant === 'dunes') { cv = groundTex(R, SHARED.sand.slice(1, 6), seed + 7, { contrast: 0.35, mid: 0.6 }); ripples(cv, R, seed); sprinkle(cv, R, seed + 1, { tufts: 0, stones: 20, stone: SHARED.bone }); return cv; }
  if (variant === 'scorched') { cv = groundTex(R, SHARED.ash.slice(0, 5), seed + 8, { contrast: 0.4, mid: 0.45, patch: { at: 0.66, ramp: R.ground.slice(0, 3).map((c) => dark(c, 0.25)) } }); embers(cv, R, seed); sprinkle(cv, R, seed + 2, { tufts: 60, stones: 50, tuft: SHARED.ash, stone: SHARED.ash }); return cv; }
  if (variant === 'bridge') { cv = new Cv(LAYOUT.ground.h); cv.rect(0, 0, W, cv.h, SHARED.black[2]); paving(cv, SHARED.black.slice(1), R, seed + 9, 0, 2); return cv; }
  if (region === 'forest') {
    cv = groundTex(R, R.ground.slice(0, 4), seed, { contrast: 0.3, mid: 0.6, path: variant === 'dense' ? null : { y: 104, w: 15, wave: 34, ramp: [R.dirt[0], R.dirt[1], R.dirt[2]], mid: 0.5 } });
    if (variant === 'dense') cv.map((c, x, y) => dark(c, 0.18 * (1 - y / cv.h) + 0.06));
    sprinkle(cv, R, seed + 1, { tufts: 320, stones: variant === 'rock' ? 160 : 50 });
  } else if (region === 'capital') {
    cv = groundTex(R, R.ground, seed, { contrast: 0.32, mid: 0.58, path: { y: 106, w: 16, wave: 32, ramp: R.dirt.slice(1, 5), mid: 0.45 } });
    if (variant === 'ruins') paving(cv, R.stone.slice(0, 5).map((c) => mix(c, R.ground[1], 0.25)), R, seed + 3, 0.12, 0.55);
    sprinkle(cv, R, seed + 1, { tufts: 240, stones: variant === 'rock' || variant === 'ruins' ? 170 : 70, tuft: R.ground.slice(1) });
  } else {
    cv = groundTex(R, R.ground.slice(1), seed, { contrast: 0.32, mid: 0.55, patch: { at: 0.7, ramp: REGIONS.hell.stone.slice(1, 4) } });
    if (variant === 'magic') paving(cv, SHARED.black.slice(1), R, seed + 3, 0.08, 0.8);
    sprinkle(cv, R, seed + 1, { tufts: 0, stones: variant === 'rock' ? 200 : 90, stone: variant === 'magic' ? SHARED.magic.slice(1) : SHARED.black.slice(1) });
    if (variant === 'magic') { const r = rng(seed + 9); for (let i = 0; i < 40; i++) cv.set(Math.floor(r() * W), 10 + Math.floor(r() * 190), SHARED.crystal[2], 0.7); }
  }
  return cv;
}
function ripples(cv, R, seed) {
  const r = rng(seed + 4), H = cv.h;
  for (let i = 0; i < 70; i++) {
    const t = Math.sqrt(r()), y = Math.floor(6 + t * (H - 8)), x0 = Math.floor(r() * W), len = 6 + Math.floor(t * 18);
    for (let k = 0; k < len; k++) cv.set(x0 + k, y + Math.round(Math.sin(k * 0.5) * 0.7), haze(SHARED.sand[k % 4 === 0 ? 5 : 2], R.horizon, Math.pow(1 - y / H, 2.4) * 0.42), 0.8);
  }
}
function embers(cv, R, seed) {
  const r = rng(seed + 6);
  for (let i = 0; i < 90; i++) { const x = Math.floor(r() * W), y = Math.floor(10 + Math.sqrt(r()) * 190); cv.set(x, y, SHARED.ember[1 + Math.floor(r() * 2)], 0.8); }
}

module.exports = { LAYOUT, MID_BASE, sky, far, midLayer, groundLayer, front };
