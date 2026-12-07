// ② 막힌 지형: blocked.png (높이가 있는 이중 격자: 바위 셋, 무너진 집, 무너진 성벽, 마법 건물), objects.png (동굴 입구, 마법 탑·수정)
// 배치는 assets/tiles/explore/README.md와 tiles.json. 색과 모양은 모두 [임시].
'use strict';
const L = require('./lib');
const D = require('./dual');
const { T, PAL, FOREST, hash, rng, fbm, dither, withAlpha, mix, Img, Sheet, hex } = L;

const V = 3; // 번호마다 변형 수 (열 = 변형 * 16 + 번호)
const SHADOW = withAlpha(PAL.shadow, 100);
const n1 = fbm(201, [[4, 0.55], [8, 0.3], [16, 0.15]]);
const n2 = fbm(203, [[2, 0.5], [4, 0.5]]);
const nLow = fbm(205, [[2, 0.6], [4, 0.4]]); // 높이용 (넓은 면이 생기게 낮은 주파수만)

// ---------- 바위 ----------
// 경계에서 둥글게 솟아 HB px 안팎. 윗면은 기울기로 칠한다 (왼쪽 위를 보는 비탈은 밝고 오른쪽 아래를 보는 비탈은 어둡다).
// pal: { top: [어두움..밝음 4], face: [밝음..어두움 4], outline, moss? }
function rockRow(pal, seed, HB = 11) {
  return D.volumeRow({
    variants: V, hmax: HB + 6, rough: 4, seed,
    height(b) {
      const bump = D.bumps(seed * 7 + b.variant * 13 + b.index, 5, 6, 13)(b.x, b.y);
      const edge = L.smooth(Math.min(1, (b.d + 0.5) / 6));
      const h = HB * (0.3 + 0.7 * edge) + bump * 0; // 안쪽은 평평 (큰 돌 그림과 금을 얹어 변화를 준다)
      return Math.max(1, h);
    },
    top(p) {
      const s = p.slope, t = pal.top;
      let c = s > 1.4 ? t[3] : s > -0.6 ? t[2] : s > -1.6 ? t[1] : t[0];
      if (c === t[2] && hash(p.b.u, p.b.v, seed + 11) < 0.04) c = t[1]; // 드문 점
      // 이끼: 변형마다 다른 자리의 덩이 (평평하거나 빛 받는 곳)
      if (pal.moss && D.bumps(seed * 5 + p.variant * 3 + p.index, 2, 4, 7)(p.b.x, p.b.y) > 0.25 && s > -0.6) c = pal.moss[hash(p.x, p.y, 9) < 0.7 ? 0 : 1];
      if (p.above === null || !p.above) c = t[3]; // 윗면 맨 위 줄 빛
      return c;
    },
    face(p) {
      const f = pal.face, t = 1 - p.k / Math.max(1, p.h); // 0 = 바닥 쪽
      let c = t < 0.2 ? f[0] : t < 0.55 ? f[1] : t < 0.85 ? f[2] : f[3];
      if (hash(p.b.u, 0, seed + 3) < 0.12 && t > 0.15) c = f[Math.min(3, (t < 0.55 ? 2 : 3))]; // 세로 금
      return c;
    },
    outline: pal.outline,
    shadow: [3, 2, SHADOW],
    details(img, s) {
      const r = rng(seed * 3 + s.index + s.variant * 17);
      const onTop = (x, y) => { const h = s.look(x, y); return h && h.k >= h.h && s.look(x, y - 1) && s.look(x + 1, y + 1); };
      // 윗면의 금 (변형마다 한두 줄)
      for (let i = 0; i < 1 + (s.variant % 2); i++) {
        let x = 4 + Math.floor(r() * 20), y = 4 + Math.floor(r() * 20);
        for (let j = 0; j < 7 && onTop(x, y); j++) { img.set(x, y, pal.top[0]); img.set(x - 1, y - 1, pal.top[3]); if (r() < 0.6) x++; else y++; }
      }
      // 윗면의 작은 돌 부스러기
      for (let i = 0; i < 3; i++) {
        const x = 3 + Math.floor(r() * 26), y = 3 + Math.floor(r() * 26), hit = s.look(x, y);
        if (!hit || hit.k < hit.h || !s.look(x + 1, y + 1)) continue;
        img.set(x, y, pal.top[3]); img.set(x + 1, y, pal.top[2]); img.set(x + 1, y + 1, pal.top[0]);
      }
    },
  });
}

// ---------- 무너진 집 (이어진 칸은 한 채: 바깥 둘레에만 벽) ----------
// 벽 두께 4px, 높이 2~10px로 무너져 들쭉날쭉. 안은 잔해 바닥 (돌 부스러기, 부러진 들보, 그을음).
function ruinRow() {
  const W = 4, HB = 10;
  const wall = { top: ramp4(PAL.stone, [4, 5, 5, 6]), face: ramp4(PAL.stone, [4, 3, 2, 1]) };
  return D.volumeRow({
    variants: V, hmax: HB + 1, rough: 2, seed: 211,
    height(b) {
      if (b.d >= W) return 0;
      // 무너진 정도: 세상 노이즈 + 변형 언덕. 북쪽일수록 많이 무너졌다는 것은 그리기 쪽에서 변형을 고르며 정한다
      const n = n1(b.u + 3, b.v + 9) + D.bumps(400 + b.variant * 7 + b.index, 2, 6, 10)(b.x, b.y) * 0.6;
      if (n < 0.32) return 1.5; // 무너진 틈: 낮은 돌 더미
      return Math.max(2, Math.min(HB, HB * (0.35 + (n - 0.32) * 1.6)));
    },
    top(p) {
      if (p.h <= 2) return hash(p.x, p.y, 212) < 0.5 ? PAL.stone[3] : PAL.stone[4]; // 돌 더미
      const edge = !p.above || p.above.k < p.above.h - 1;
      return edge ? wall.top[3] : (hash(p.b.u >> 1, p.b.v >> 1, 213 + p.variant) < 0.25 ? wall.top[0] : wall.top[1]);
    },
    face(p) {
      // 돌 쌓은 면: 3px마다 줄눈, 엇갈린 세로 줄눈
      const t = p.k, row = Math.floor(t / 3), joint = (p.b.u + row * 3) % 6 === 0;
      if (t % 3 === 0 || joint) return PAL.stone[2];
      const c = t < 2 ? wall.face[3] : t < 5 ? wall.face[2] : wall.face[1];
      return hash(p.b.u, row, 214) < 0.08 ? PAL.stone[2] : c;
    },
    floor(p) {
      // 잔해 바닥: 벽 바로 아래(북쪽 벽 그늘)는 어둡게
      if (p.above || p.left) return PAL.dryDirt[1];
      const h = hash(p.b.u, p.b.v, 215 + p.variant);
      if (h < 0.08) return PAL.stone[3]; if (h < 0.12) return PAL.ash[1];
      // 칸마다 되풀이되는 노이즈는 줄무늬로 보여서 쓰지 않는다: 평평한 흙에 변형마다 다른 2x2 얼룩
      return hash(p.b.u >> 1, p.b.v >> 1, 217 + p.variant * 13) < 0.14 ? PAL.dryDirt[2] : PAL.dryDirt[3];
    },
    outline: PAL.outline.capital,
    shadow: [2, 2, SHADOW],
    details(img, s) {
      const r = rng(216 + s.index * 5 + s.variant * 101);
      const floorAt = (x, y) => x >= 0 && y >= 0 && x < T && y < T && !s.look(x, y) && s.shape.dist(x + 0.5, y + 0.5) >= W + 1.5;
      // 부러진 들보 (지붕이 무너져 떨어진 것)
      for (let i = 0; i < 1 + (s.variant % 2); i++) {
        const x = 3 + Math.floor(r() * 22), y = 4 + Math.floor(r() * 22), len = 5 + Math.floor(r() * 5), dy = r() < 0.5 ? 0 : 1;
        let ok = true; for (let j = 0; j < len; j++) if (!floorAt(x + j, y + Math.floor(j * dy / 2)) || !floorAt(x + j, y + 1 + Math.floor(j * dy / 2))) ok = false;
        if (!ok) continue;
        for (let j = 0; j < len; j++) { const yy = y + Math.floor(j * dy / 2); img.set(x + j, yy, PAL.wood[3]); img.set(x + j, yy + 1, PAL.wood[1]); }
        img.set(x + len - 1, y + Math.floor((len - 1) * dy / 2), PAL.wood[0]);
      }
      // 돌 무더기와 기와 조각
      for (let i = 0; i < 4; i++) {
        const x = 2 + Math.floor(r() * 27), y = 2 + Math.floor(r() * 27);
        if (!floorAt(x, y) || !floorAt(x + 1, y + 1)) continue;
        if (r() < 0.6) D.pebble(img, x, y, [PAL.stone[2], PAL.stone[4], PAL.stone[5]], r() < 0.5);
        else { img.set(x, y, PAL.banner[1]); img.set(x + 1, y, PAL.banner[0]); } // 붉은 기와 조각 [임시]
      }
    },
  });
}

// ---------- 무너진 성벽 (두 칸 두께, 이어진 칸은 한 줄) ----------
// 높이 14px. 윗면은 판석 통로, 바깥 가장자리에 흉벽 돌출부. 앞면은 큰 돌 쌓기. 군데군데 무너져 낮다.
function wallRow() {
  const HB = 12;
  return D.volumeRow({
    variants: V, hmax: HB + 1, rough: 2, seed: 221,
    height(b) {
      const n = nLow(b.u + 11, b.v + 5) - D.bumps(500 + b.variant * 11 + b.index, 1, 7, 11)(b.x, b.y) * 0.5;
      if (n < 0.33) return 3 + n * 4; // 크게 무너진 곳 (돌 더미)
      return n < 0.4 ? HB * 0.6 : HB; // 무너져 낮아진 곳과 온전한 곳
    },
    top(p) {
      if (p.h <= 5) { const q = hash(p.x, p.y, 222); return q < 0.3 ? PAL.stone[3] : q < 0.85 ? PAL.stone[4] : PAL.stone[5]; } // 무너진 돌 더미
      if (!p.above || p.above.k < p.above.h - 1) return PAL.stone[6]; // 앞쪽 끝 빛
      // 통로 판석: 4px 격자, 이끼 조금
      const u = p.b.u, v = p.b.v;
      if (p.b.d < 2.2) return PAL.stone[4]; // 바깥 가장자리 돌
      if (u % 8 === 7 || v % 8 === 7) return PAL.stone[3];
      if (hash(u, v, 223 + p.variant) < 0.03) return PAL.dry[2];
      return hash(u >> 3, v >> 3, 224) < 0.5 ? PAL.stone[5] : PAL.stone[4];
    },
    face(p) {
      const t = p.k, row = Math.floor(t / 4), joint = (p.b.u + (row % 2) * 4) % 8 === 0;
      if (t % 4 === 0 || joint) return PAL.stone[1];
      if (hash(p.b.u >> 1, row, 225 + p.variant) < 0.06) return PAL.dry[2]; // 이끼
      return t < 3 ? PAL.stone[4] : t < 8 ? PAL.stone[3] : PAL.stone[2];
    },
    outline: PAL.outline.capital,
    shadow: [3, 2, SHADOW],
    details(img, s) {
      // 성벽 밑 떨어진 돌 (남쪽 바닥)
      const r = rng(226 + s.index * 3 + s.variant * 59);
      for (let i = 0; i < 3; i++) {
        const x = 2 + Math.floor(r() * 27), y = 2 + Math.floor(r() * 27);
        if (s.look(x, y) || s.look(x + 1, y + 1) || !s.look(x, y - 3) || img.get(x, y)) continue;
        D.pebble(img, x, y, [PAL.stone[2], PAL.stone[4], PAL.stone[5]], r() < 0.5);
      }
    },
  });
}

// ---------- 마법 건물 (보랏빛 돌, 이어진 칸은 한 채) ----------
// 높이 13px. 윗면은 보랏빛 슬레이트 지붕과 가운데 빛나는 선, 앞면은 보랏빛 돌벽과 빛나는 창. 수정·탑 꼭대기는 objects.png.
function magicRow() {
  const HB = 12, M = PAL.magic, C = PAL.crystal;
  return D.volumeRow({
    variants: V, hmax: HB + 4, rough: 1, seed: 231,
    // 벽 높이 HB 위에 모임지붕: 가장자리에서 안쪽으로 올라간다 (지붕 비탈은 기울기로 밝고 어둡다)
    height(b) { return b.d < 2 ? HB - 2 : HB + Math.min(3, (b.d - 2) * 0.8); },
    top(p) {
      const v = p.b.v, s = p.slope;
      if (p.b.d < 2) return M[5]; // 처마 끝
      if (p.b.d > 3 && p.b.d < 4.2) return C[1]; // 처마 위 빛나는 룬 띠
      let c = s > 0.8 ? M[4] : s > -0.4 ? M[3] : M[2];
      if (v % 3 === 2 && Math.abs(s) > 0.4) c = s > 0 ? M[3] : M[1]; // 비탈의 슬레이트 줄
      // 지붕 가운데: 마름모 슬레이트 무늬 (세상 좌표, 칸마다 이어진다)
      if (p.b.d > 6) {
        // 지붕 가운데: 엇갈려 얹은 슬레이트 (8x4, 홀수 줄은 4px 비킴. 32px마다 이어진다)
        const row = p.b.v >> 2, uu = (p.b.u + (row % 2) * 4) % 8;
        c = p.b.v % 4 === 3 || uu === 0 ? M[2] : p.b.v % 4 === 0 ? M[4] : M[3];
        if (p.b.v % 4 !== 3 && uu !== 0 && hash((p.b.u + (row % 2) * 4) >> 3, row, 233 + p.variant) < 0.12) c = M[2]; // 빛바랜 슬레이트
      }
      return c;
    },
    face(p) {
      const t = p.k, u = p.b.u;
      // 창: 8px마다 세로로 긴 창 (빛)
      if (t >= 4 && t <= 8 && (u % 8 === 3 || u % 8 === 4)) return t === 8 ? M[1] : (t === 7 ? C[1] : C[2]);
      if (t % 4 === 0 || (u + (Math.floor(t / 4) % 2) * 3) % 6 === 0) return M[0];
      return t < 3 ? M[3] : t < 9 ? M[2] : M[1];
    },
    outline: M[0],
    shadow: [3, 2, SHADOW],
  });
}
// 바위 덩이 위에 얹는 큰 돌 (안쪽 바위 칸에 드문드문, 덩이가 한 장으로 보이지 않게). 아래 가운데 기준
function boulder(pal, w, h, seed) {
  const img = new Img(w + 2, h + 3), r = rng(seed), cx = (w + 2) / 2, cy = h / 2 + 1;
  // 그림자
  img.ellipse(cx + 1.5, h - 0.5, w / 2, 2, SHADOW);
  const lumps = [[0, 0, 1]].concat(Array.from({ length: 2 }, () => [(r() - 0.5) * w * 0.5, (r() - 0.3) * h * 0.3, 0.6 + r() * 0.2]));
  const hh = (x, y) => { let m = 0; for (const [dx, dy, s] of lumps) { const q = ((x - cx - dx) / (w / 2 * s)) ** 2 + ((y - cy - dy) / (h / 2 * s)) ** 2; if (q < 1) m = Math.max(m, Math.sqrt(1 - q)); } return m; };
  for (let y = 0; y < h + 1; y++) for (let x = 0; x < w + 2; x++) {
    const v = hh(x + 0.5, y + 0.5); if (v <= 0) continue;
    const s = hh(x - 0.5, y - 0.5) - hh(x + 1.5, y + 1.5) + (dither(x, y) - 0.5) * 0.15;
    const lowFace = y > cy + h * 0.18 && v < 0.75;
    img.set(x, y, lowFace ? pal.face[1 + (y > cy + h * 0.32 ? 1 : 0)] : s > 0.25 ? pal.top[3] : s > -0.05 ? pal.top[2] : s > -0.3 ? pal.top[1] : pal.top[0]);
  }
  if (pal.moss) { img.set(Math.floor(cx) - 2, 2, pal.moss[0]); img.set(Math.floor(cx) - 1, 2, pal.moss[1]); img.set(Math.floor(cx) - 3, 3, pal.moss[0]); }
  img.outline(pal.outline);
  return img;
}
function ramp4(r, idx) { return idx.map((i) => r[i]); }

// ---------- objects.png: 동굴 입구, 마법 탑·수정 ----------
// 칸 하나(32x32)나 그 위로 큰 그림. 아래 가운데가 칸 아래 가운데에 온다 (_draw_sheet와 같은 기준).
function caveMouth(pal) {
  // 바위 덩이 남쪽 면에 뚫린 아치 입구 (칸 아래 가운데 기준, 26x26). 둘레 돌 테(왼쪽 위 밝음), 위에 이맛돌, 안은 깊어질수록 어둡다
  const img = new Img(26, 26), cx = 13, base = 26;
  const inArch = (x, y, rx, ry) => { const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - base) / ry; return dx * dx + dy * dy < 1; };
  for (let y = 0; y < 26; y++) for (let x = 0; x < 26; x++) {
    if (!inArch(x, y, 12.5, 24)) continue;
    if (!inArch(x, y, 9.5, 20)) { // 돌 테: 돌 한 개씩 줄눈
      const ang = Math.atan2(base - y - 0.5, x + 0.5 - cx), seam = Math.floor(ang / 0.42) % 2 === 0;
      img.set(x, y, seam ? pal.top[1] : (x < cx - 2 ? pal.top[3] : x > cx + 2 ? pal.top[1] : pal.top[2]));
      continue;
    }
    const depth = (y - 6) / 20; // 위는 깊어 검고 바닥 쪽은 조금 보인다
    img.set(x, y, depth > 0.82 ? hex('2a2430') : depth > 0.6 ? hex('17141c') : hex('0b0a0d'));
  }
  // 이맛돌 (가운데 위)
  img.rect(11, 1, 4, 3, pal.top[3]); img.rect(12, 3, 3, 1, pal.top[1]);
  // 입구 바닥 돌 부스러기
  img.set(7, 25, pal.top[2]); img.set(8, 25, pal.top[1]); img.set(18, 25, pal.top[2]); img.set(16, 24, pal.top[0]);
  img.outline(pal.outline);
  return img;
}
function magicTower() {
  // 2x2칸 마법 건물 위에 서는 보랏빛 돌탑 (24x44). 둥근 몸, 뾰족 지붕, 꼭대기 수정, 빛나는 창. 아래 가운데 기준
  const M = PAL.magic, C = PAL.crystal, img = new Img(24, 44);
  for (let y = 16; y < 42; y++) for (let x = 4; x < 20; x++) {
    const dx = x + 0.5 - 12; if (Math.abs(dx) > 7.5) continue;
    let c = dx < -4 ? M[4] : dx < 1 ? M[3] : dx < 5 ? M[2] : M[1];
    if (y % 5 === 0) c = M[1]; // 돌 줄
    if ((y >= 24 && y <= 29 || y >= 33 && y <= 37) && Math.abs(dx + 1) < 1.5) c = y === 24 || y === 33 ? M[0] : C[2]; // 창
    img.set(x, y, c);
  }
  for (let x = 3; x < 21; x++) { img.set(x, 16, M[5]); img.set(x, 17, M[2]); } // 처마
  for (let y = 4; y < 16; y++) { const w = Math.floor((y - 3) * 0.75); for (let x = 12 - w; x < 12 + w; x++) img.set(x, y, x < 11 ? M[4] : x < 13 ? M[3] : M[2]); } // 지붕
  // 꼭대기 수정
  img.set(12, 0, C[4]); img.rect(11, 1, 2, 3, C[3]); img.set(12, 2, C[2]); img.set(11, 1, C[4]);
  img.outline(M[0]);
  return img;
}
function crystal(size) {
  // 땅이나 지붕에 박힌 빛나는 수정 무리 (size 1 작음, 2 큼)
  const C = PAL.crystal, w = size === 2 ? 16 : 10, h = size === 2 ? 22 : 13, img = new Img(w, h);
  const spikes = size === 2 ? [[8, 0, 3], [4, 7, 2], [12, 6, 2]] : [[5, 0, 2], [2, 5, 1.5], [8, 4, 1.5]];
  for (const [cx, top, hw] of spikes) for (let y = top; y < h - 1; y++) {
    const t = (y - top) / (h - 1 - top), half = Math.max(0.6, hw * Math.min(1, t * 2.5));
    for (let x = Math.floor(cx - half); x <= Math.ceil(cx + half - 1); x++) img.set(x, y, x < cx - 0.5 ? C[3] : x < cx + 0.5 ? C[2] : C[1]);
    img.set(cx, top, C[4]);
  }
  for (let x = 1; x < w - 1; x++) img.set(x, h - 1, PAL.magic[1]);
  img.outline(PAL.magic[0]);
  return img;
}

const ROCK_PALS = {
  forest: { top: [FOREST.stone[1], hex('9d968a'), FOREST.stone[2], FOREST.stone[3]], face: [hex('969080'), FOREST.stone[1], hex('62624f'), FOREST.stone[0]], outline: FOREST.outline, moss: [FOREST.leaf[2], FOREST.leaf[3]] },
  capital: { top: [PAL.stone[3], PAL.stone[4], PAL.stone[5], PAL.stone[6]], face: [PAL.stone[4], PAL.stone[3], PAL.stone[2], PAL.stone[1]], outline: PAL.outline.capital, moss: [PAL.dry[2], PAL.dry[3]] },
  hell: { top: [PAL.redRock[2], PAL.redRock[3], PAL.redRock[4], PAL.redRock[5]], face: [PAL.redRock[3], PAL.redRock[2], PAL.redRock[1], PAL.redRock[0]], outline: PAL.outline.hell },
};

function build() {
  const rows = [
    ['rock_forest', '바위 (메르카나의 숲, 숲 그림의 돌 색과 이끼). ROCK, CAVE', rockRow(ROCK_PALS.forest, 241)],
    ['rock_capital', '바위 (잃어버린 수도, 회갈). ROCK, CAVE', rockRow(ROCK_PALS.capital, 243)],
    ['rock_hell', '붉은 바위 능선 (헬그림). ROCK, CAVE', rockRow(ROCK_PALS.hell, 245, 13)],
    ['ruin', '무너진 집 (바깥 둘레 벽, 안은 잔해 바닥). RUIN', ruinRow()],
    ['wall_ruin', '무너진 성벽 (높이 14, 윗면 판석 통로와 흉벽). WALL_RUIN', wallRow()],
    ['magic', '마법 건물 (보랏빛 돌, 빛나는 창과 지붕 룬 고리). MAGIC', magicRow()],
    ...require('./dungeon').blockedRows(),
  ];
  const sheet = new Sheet(16 * V, rows.length);
  rows.forEach(([, , tiles], row) => tiles.forEach((t, col) => sheet.put(col, row, t.px)));
  sheet.save('blocked.png');

  // objects.png: 자리를 적어 둔다 (Rect2i: x, y, w, h). 아래 가운데가 기준점
  const objs = [
    ['cave_forest', caveMouth(ROCK_PALS.forest)], ['cave_capital', caveMouth(ROCK_PALS.capital)], ['cave_hell', caveMouth(ROCK_PALS.hell)],
    ...['forest', 'capital', 'hell'].flatMap((k, i) => [[`boulder_${k}_a`, boulder(ROCK_PALS[k], 20, 15, 700 + i)], [`boulder_${k}_b`, boulder(ROCK_PALS[k], 13, 10, 710 + i)]]),
    ['magic_tower', magicTower()], ['crystal_big', crystal(2)], ['crystal_small', crystal(1)],
    ...require('./dungeon').objects(),
  ];
  const ow = objs.reduce((s, [, im]) => s + im.w + 2, 0), oh = Math.max(...objs.map(([, im]) => im.h));
  const os = new Sheet(1, 1, ow, oh);
  const rects = {}; let x = 0;
  for (const [id, im] of objs) { os.blit(x, oh - im.h, im); rects[id] = [x, oh - im.h, im.w, im.h]; x += im.w + 2; }
  os.save('objects.png');
  return {
    'blocked.png': { tile: 32, columns: 16 * V, kind: 'dual_grid_variants', variants: V, rows: rows.map(([id, name]) => ({ id, name })) },
    'objects.png': { kind: 'rects', origin: 'bottom_center', rects },
  };
}

module.exports = { build };
if (require.main === module) build();
