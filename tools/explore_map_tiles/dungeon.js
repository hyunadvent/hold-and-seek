// ⑤ 던전 (동굴 속 작은 맵, ExploreMapData.fixed_region): 바닥, 동굴 벽, 웅덩이, 나가는 곳, 장식. 모두 [임시].
// 그림은 기존 시트에 줄·자리로 더한다 (탐색 맵과 같은 쓰는 법):
//   ground.png  줄 dungeon_hell, dungeon_capital, dungeon_forest  (칸 바닥 변형 8장)
//   blocked.png 줄 cave_wall_hell, cave_wall_capital, cave_wall_forest  (이중 격자 16종 x 변형 3, 바위 ROCK 칸)
//   edges.png   줄 cave_water  (이중 격자, 물웅덩이 LAKE 칸)
//   objects.png cave_exit_hell, cave_exit_capital, cave_exit_forest  (나가는 곳 CAVE 칸, 바깥 빛)
//   decor.png   cave_stalagmite_<지역>_a·b, cave_bone_pile, cave_skull_pile, cave_pebbles_<지역>, cave_mushroom, cave_crystal
// 벽은 위에서 내려다본 동굴 벽이다: 바위 칸 윗면은 어둠(가장자리 빛 1px에서 안쪽으로 약 9px 디더로 어두워진다),
// 남쪽에 바닥이 있으면 그 쪽으로 높이 약 13px의 벽면이 보인다. 바위 칸이 아닌 칸에 벽을 세우지 않는다 (판정과 그림이 같다).
'use strict';
const L = require('./lib');
const D = require('./dual');
const { T, PAL, FOREST, hash, rng, fbm, dither, withAlpha, mix, Img, hex, makeShape } = L;

const DARK = hex('0e0d12'); // explore_map.gd DUNGEON_DARK과 같은 색 (바위 속)
const V = 3;

// 지역마다 [헬그림, 수도, 숲] 색. floor = 바닥 [어두움..밝음 5], rock = 벽 [어두움..밝음 5], rim = 위 가장자리 빛,
// accent = 이끼·광맥, light = 나가는 곳 바깥 빛 [밝음, 가운데, 가장자리]
const PALS = {
  hell: {
    floor: ['2e1a18', '3e231f', '4a2c26', '5a372e', '6e463a'].map((c) => hex(c)),
    rock: ['1e1214', '33191a', '4d2420', '6b3428', '8a4632'].map((c) => hex(c)), rim: hex('a85a40'),
    accent: [hex('c0301e'), hex('e8582a')], light: ['ffd090', 'ff9a50', 'c0502a'].map((c) => hex(c)), seed: 801,
  },
  capital: {
    floor: ['2e2b26', '3c3832', '48433a', '565046', '6a6356'].map((c) => hex(c)),
    rock: ['1c1b1e', '2e2c2e', '45423e', '5e5a52', '7a746a'].map((c) => hex(c)), rim: hex('948c7e'),
    accent: [hex('5a5a34'), hex('74703f')], light: ['fff4d8', 'f0dca8', 'a89870'].map((c) => hex(c)), seed: 811,
  },
  forest: {
    floor: ['262a26', '323830', '3a4036', '464e40', '58604e'].map((c) => hex(c)),
    rock: ['181b1c', '262c2a', '3a423c', '505a4e', '6a7462'].map((c) => hex(c)), rim: hex('8a9680'),
    accent: [hex('305868'), hex('407878'), hex('50a088')], light: ['f4ffe0', 'd8f0b0', '90b878'].map((c) => hex(c)), seed: 821,
  },
};
const REGIONS = ['hell', 'capital', 'forest'];
// 타원 (색 함수 (dx, dy) 지원)
function ell(img, cx, cy, rx, ry, c) { for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) { const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; if (dx * dx + dy * dy <= 1) img.set(x, y, typeof c === 'function' ? c(dx, dy) : c); } }

// ---------- 바닥 (칸 변형 8장) ----------
function floorTiles(P) {
  const F = P.floor, out = [];
  for (let k = 0; k < 8; k++) {
    const img = new Img(T, T), r = rng(P.seed + k * 7);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const s = hash(x, y, P.seed + 1);
      img.set(x, y, s < 0.04 ? F[3] : s > 0.95 ? F[1] : F[2]);
    }
    const inner = (x, y) => x >= 1 && y >= 1 && x < T - 1 && y < T - 1;
    // 얼룩 (축축한 어두운 곳, 밝은 흙)
    for (let i = 0; i < 2; i++) {
      if (r() < 0.4) continue;
      const cx = 5 + r() * 22, cy = 5 + r() * 22, rx = 3 + r() * 4, ry = rx * (0.5 + r() * 0.3), col = i ? F[3] : F[1];
      for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
        const q = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2;
        if (q < 1 && inner(x, y) && !(q > 0.6 && dither(x, y) < (q - 0.6) / 0.4)) img.set(x, y, col);
      }
    }
    // 자갈
    for (let i = 0; i < 2 + (k % 3); i++) D.pebble(img, 2 + Math.floor(r() * 27), 2 + Math.floor(r() * 27), [F[0], F[3], F[4]], r() < 0.35);
    // 금 (변형 반쯤)
    if (k % 2 === 1) D.crack(img, 4 + Math.floor(r() * 16), 5 + Math.floor(r() * 18), 6 + Math.floor(r() * 6), F[0], F[3], r);
    // 지역 무늬: 이끼 덩이(수도·숲), 붉은 불씨 점(헬그림)
    if (P === PALS.hell) { if (k % 3 === 0) { const x = 3 + Math.floor(r() * 25), y = 3 + Math.floor(r() * 25); img.set(x, y, P.accent[0]); img.set(x + 1, y, F[0]); } }
    else if (k % 3 !== 2) {
      const cx = 4 + Math.floor(r() * 23), cy = 4 + Math.floor(r() * 23);
      for (let j = 0; j < 6; j++) { const x = cx + Math.floor(r() * 4), y = cy + Math.floor(r() * 3); if (inner(x, y)) img.set(x, y, P.accent[j % 2]); }
    }
    out.push(img);
  }
  return out;
}

// ---------- 동굴 벽 (이중 격자 16종 x 변형 3, 열 = 변형 * 16 + 번호) ----------
function wallTiles(P, seed) {
  const R = P.rock, H = 13, FADE = 9, tiles = new Array(16 * V);
  const hv = fbm(seed + 5, [[2, 0.6], [4, 0.4]]); // 벽 높이 흔들림 (세상 x)
  const strata = fbm(seed + 7, [[4, 0.5], [8, 0.5]]);
  for (let variant = 0; variant < V; variant++) for (let index = 0; index < 16; index++) {
    const img = new Img(T, T);
    if (index === 0) { tiles[variant * 16 + index] = img; continue; }
    const s = makeShape(index, { rough: 3, seed });
    const dist = (x, y) => s.dist(x, y);
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      const cx = x + 0.5, cy = y + 0.5, d = dist(cx, cy), u = (x + 16) % T, v = (y + 16) % T;
      if (d < 0) {
        // 바닥 쪽: 1px 테두리와 벽 둘레 그늘 (반투명)
        if (d > -1) img.set(x, y, withAlpha(DARK, 150));
        else if (d > -4.5 && dither(x, y) < (4.5 + d) / 4.5 * 0.9) img.set(x, y, withAlpha(DARK, 70));
        continue;
      }
      const h = Math.round(H - 2 + hv(u, 0) * 4); // 11~15px
      // 벽면: 아래로 h px 안에 바닥이 있으면. j = 바닥까지 거리 (1 = 바닥 바로 위)
      let j = 0;
      for (let t = 1; t <= h; t++) if (dist(cx, cy + t) < 0) { j = t; break; }
      if (j) {
        const g = j / h; // 0 바닥 쪽 .. 1 위 가장자리
        const ex = s.dist(cx + 1, cy + j - 0.5) - s.dist(cx - 1, cy + j - 0.5); // 벽면이 서쪽(빛)을 보면 +
        let tone = g > 0.86 ? 4 : g > 0.55 ? 3 : g > 0.22 ? 2 : 1;
        if (ex > 0.6) tone = Math.min(4, tone + 1); else if (ex < -0.6) tone = Math.max(1, tone - 1);
        if (j === 1) tone = 0; // 밑동
        let c = R[tone];
        const st = strata(u, Math.floor((cy + j) / 3) * 3); // 층 무늬 (가로 띠)
        if (tone >= 2 && st > 0.62 && dither(x, y) < 0.7) c = R[tone - 1];
        if (hash(u, 0, seed + variant * 3) < 0.07 && g < 0.9 && x > 1 && x < T - 2) c = R[Math.max(0, tone - 2)]; // 세로 금
        img.set(x, y, c);
        continue;
      }
      // 윗면: 보이는 가장자리(다른 쪽 경계, 벽면 위 가장자리)까지 거리 e
      let e = d;
      for (let t = h + 1; t <= h + FADE + 1; t++) if (dist(cx, cy + t) < 0) { e = Math.min(e, t - h - 1); break; }
      if (e < 1) { img.set(x, y, P.rim); continue; }
      if (e < 2) { img.set(x, y, R[3]); continue; }
      const f = (e - 2) / FADE; // 0 가장자리 .. 1 어둠
      if (f >= 1) { img.set(x, y, DARK); continue; }
      const k = f + (dither(x, y) - 0.5) * 0.35;
      img.set(x, y, k < 0.25 ? R[2] : k < 0.55 ? R[1] : k < 0.8 ? R[0] : DARK);
    }
    // 변형마다: 벽면의 이끼 줄기(숲·수도), 광맥(헬그림), 밑동 돌 부스러기
    const r = rng(seed * 3 + index * 11 + variant * 101);
    const isFace = (x, y) => { const c = img.get(x, y); return c && R.slice(1).some((q) => q === c) && dist(x + 0.5, y + 0.5) >= 0; };
    for (let i = 0; i < 2 + variant; i++) {
      const x = 2 + Math.floor(r() * 28), y = 2 + Math.floor(r() * 26);
      if (!isFace(x, y) || !isFace(x, y + 2)) continue;
      if (P === PALS.hell) { img.set(x, y, P.accent[0]); img.set(x + 1, y + 1, P.accent[1]); if (isFace(x + 2, y + 1)) img.set(x + 2, y + 1, P.accent[0]); }
      else for (let t = 0; t < 3 + Math.floor(r() * 3); t++) if (isFace(x, y + t)) img.set(x, y + t, P.accent[t % 2]);
    }
    for (let i = 0; i < 3; i++) { // 밑동 앞 돌 부스러기 (바닥 쪽)
      const x = 2 + Math.floor(r() * 27), y = 2 + Math.floor(r() * 27), dd = dist(x + 0.5, y + 0.5);
      if (dd < -2.5 || dd > -1.2 || dist(x + 0.5, y - 1.5) < 0) continue;
      img.set(x, y, R[2]); img.set(x + 1, y, R[1]);
    }
    tiles[variant * 16 + index] = img;
  }
  return tiles;
}

// ---------- 물웅덩이 (이중 격자, edges.png 줄) ----------
function waterRow() {
  const W = { deep: hex('121a22'), mid: hex('1a2a36'), edge: hex('24384a'), glint: hex('5a7a90'), wet: withAlpha(DARK, 120) };
  return D.dualRow({
    rough: 3, seed: 841,
    pixel(c) {
      if (c.d < -2) return null;
      if (c.d < 0) return c.d > -1 ? W.wet : dither(c.x, c.y) < 0.4 ? withAlpha(DARK, 70) : null; // 젖은 가장자리
      if (c.d < 1) return hex('0a0c10');
      if (c.d < 2.5) return W.edge;
      if (c.d < 5) return W.mid;
      return W.deep;
    },
    details(img, s, i, vr, k) {
      const r = rng(842 + k);
      for (let n = 0; n < 2; n++) { // 천장 물방울이 떨어진 잔물결 (짧은 빛 줄)
        const x0 = 3 + Math.floor(r() * 24), y0 = 3 + Math.floor(r() * 26), len = 2 + Math.floor(r() * 3);
        for (let j = 0; j < len; j++) if (s.dist(x0 + j + 0.5, y0 + 0.5) > 5) img.set(x0 + j, y0, j === 0 ? W.edge : W.glint);
      }
    },
  });
}

// ---------- 나가는 곳 (CAVE 칸, 칸 아래 가운데 기준) ----------
// 칸 아래쪽에 남쪽으로 이어지는 굴 입구가 밝게 트이고, 바깥 빛이 바닥 위로 부채꼴로 번진다 (반투명). 64x56.
function exitSprite(P) {
  const Lt = P.light, R = P.rock, w = 64, h = 56, img = new Img(w, h), cx = w / 2;
  // 빛 번짐: 아래(입구)에서 위로 넓어지는 부채꼴, 멀수록 옅다
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const up = h - 1 - y, dx = Math.abs(x + 0.5 - cx), half = 11 + up * 0.5;
    if (dx > half || up > 46) continue;
    const a = (1 - up / 46) * (1 - (dx / half) ** 2);
    if (a <= 0.05) continue;
    const ray = Math.sin((x + 0.5 - cx) / (half + 1) * 7 + 1.3) > 0.55 ? 1.25 : 1; // 빛살
    const q = Math.min(1, a * ray + (dither(x, y) - 0.5) * 0.18); // 4단계 알파 (가장자리만 디더로 섞는다)
    if (q < 0.12) continue;
    img.set(x, y, withAlpha(Lt[1], q > 0.7 ? 120 : q > 0.45 ? 90 : q > 0.25 ? 62 : 36));
  }
  // 굴 입구: 칸 아래 12px, 너비 16px. 양옆은 벽면 돌, 안은 밖으로 갈수록 밝다
  const mw = 10, top = h - 14;
  for (let y = top; y < h; y++) for (let x = cx - mw - 3; x < cx + mw + 3; x++) {
    const dx = x + 0.5 - cx, t = (y - top) / (h - top); // 0 위 .. 1 아래(바깥)
    const edge = mw - (1 - t) * 2.5; // 위쪽이 조금 좁다
    if (Math.abs(dx) < edge) img.set(x, y, t > 0.6 ? Lt[0] : t > 0.3 ? Lt[1] : Lt[2]);
    else if (Math.abs(dx) < edge + 2.5) img.set(x, y, dx < 0 ? R[3] : R[1]); // 입구 양옆 돌 (왼쪽이 빛 받음)
  }
  for (let x = cx - mw - 1; x < cx + mw + 1; x++) img.set(x, top - 1, R[0]); // 입구 위 그늘 선
  // 빛에 뜬 먼지
  const r = rng(P.seed + 99);
  for (let i = 0; i < 6; i++) img.set(cx - 12 + Math.floor(r() * 24), h - 16 - Math.floor(r() * 26), withAlpha(Lt[0], 150));
  return img;
}

// ---------- 장식 (decor.png, 아래 가운데 기준) ----------
function stalagmite(P, tall) {
  const R = P.rock, w = tall ? 9 : 7, h = tall ? 14 : 9, img = new Img(w, h + 2), cx = w / 2;
  ell(img, cx + 1, h, w / 2, 1.5, withAlpha(DARK, 110));
  for (let y = 0; y < h; y++) {
    const half = Math.max(0.5, (y + 1) / h * (w / 2 - 0.5));
    for (let x = 0; x < w; x++) { const dx = x + 0.5 - cx; if (Math.abs(dx) > half) continue; img.set(x, y, dx < -half * 0.3 ? R[4] : dx < half * 0.4 ? R[3] : R[2]); }
  }
  img.set(Math.floor(cx), 0, P.rim);
  img.outline(R[0]);
  return img;
}
function bonePile() {
  const B = PAL.bone;
  const img = new Img(14, 7), r = rng(851);
  for (let i = 0; i < 5; i++) { // 엇갈린 뼈 막대
    const x0 = 1 + Math.floor(r() * 7), y0 = 2 + Math.floor(r() * 4), len = 4 + Math.floor(r() * 3), dy = r() < 0.5 ? 0 : (r() < 0.5 ? 1 : -1);
    for (let j = 0; j < len; j++) img.set(x0 + j, y0 + Math.round(j * dy / len), j === 0 || j === len - 1 ? B[3] : B[2]);
  }
  img.set(6, 1, B[3]); img.set(7, 1, B[2]); img.rect(6, 2, 2, 1, B[1]); // 해골 조각
  img.outline(withAlpha(DARK, 220));
  return img;
}
function skullPile() {
  const B = PAL.bone;
  const img = new Img(15, 9);
  for (const [cx, cy] of [[4, 5.5], [10.5, 5.5], [7.5, 3]]) {
    ell(img, cx, cy, 2.6, 2.2, (dx) => (dx < -0.2 ? B[3] : B[2]));
    img.set(Math.round(cx - 1), Math.round(cy), B[0]); img.set(Math.round(cx + 1) - 1 + 1, Math.round(cy), B[0]);
  }
  img.outline(withAlpha(DARK, 220));
  return img;
}
function pebbles(P) {
  const img = new Img(12, 5), r = rng(P.seed + 61);
  for (let i = 0; i < 4; i++) D.pebble(img, Math.floor(r() * 9), 1 + Math.floor(r() * 2), [P.rock[1], P.rock[3], P.rock[4]], i === 0);
  return img;
}
function mushroom() {
  // 숲 동굴의 어둠 속에서 옅게 빛나는 버섯 무리
  const img = new Img(11, 8), cap = [hex('2f9fcc'), hex('7fd3ef'), hex('d8f6ff')];
  for (const [x, y, s] of [[2, 4, 1], [6, 2, 1.6], [9, 5, 0.9]]) {
    img.rect(x, y + 1, 1, 7 - y - 1, hex('a8b8a0'));
    ell(img, x + 0.5, y + 0.5, 1.4 * s + 0.4, 1 * s + 0.2, (dx, dy) => (dy < -0.2 ? cap[2] : dx < 0 ? cap[1] : cap[0]));
  }
  img.outline(hex('15303a'));
  return img;
}
function caveCrystal() {
  const C = PAL.crystal, img = new Img(9, 11);
  for (const [cx, top, hw] of [[4, 0, 1.6], [1.5, 4, 1.1], [7, 3, 1.1]]) for (let y = top; y < 10; y++) {
    const half = Math.max(0.5, hw * Math.min(1, (y - top + 1) / 3));
    for (let x = Math.floor(cx - half); x <= Math.ceil(cx + half - 1); x++) img.set(x, y, x < cx ? C[3] : C[1]);
  }
  for (let x = 0; x < 9; x++) img.set(x, 10, PAL.magic[1]);
  img.outline(PAL.magic[0]);
  return img;
}

module.exports = {
  REGIONS, PALS, DARK,
  groundRows: () => REGIONS.map((k) => [`dungeon_${k}`, `던전 바닥 (${{ hell: '헬그림', capital: '수도', forest: '숲' }[k]} 동굴) [임시]`, floorTiles(PALS[k])]),
  blockedRows: () => REGIONS.map((k) => [`cave_wall_${k}`, `동굴 벽 (${{ hell: '헬그림', capital: '수도', forest: '숲' }[k]} 던전 ROCK): 어두운 윗면, 바닥 쪽 벽면 [임시]`, wallTiles(PALS[k], PALS[k].seed + 3)]),
  edgeRows: () => [['cave_water', '던전 물웅덩이 (LAKE, 어두운 물) [임시]', waterRow()]],
  objects: () => REGIONS.map((k) => [`cave_exit_${k}`, exitSprite(PALS[k])]),
  decor: () => [
    ...REGIONS.flatMap((k) => [[`cave_stalagmite_${k}_a`, stalagmite(PALS[k], true)], [`cave_stalagmite_${k}_b`, stalagmite(PALS[k], false)], [`cave_pebbles_${k}`, pebbles(PALS[k])]]),
    ['cave_bone_pile', bonePile()], ['cave_skull_pile', skullPile()], ['cave_mushroom', mushroom()], ['cave_crystal', caveCrystal()],
  ],
};
