// 샛길 (지형 TRAIL): 한 칸 너비로 밟혀 다져진 좁은 길. edges.png의 trail_capital, trail_hell, trail_forest 줄 (이중 격자 16종 + 가득 찬 변형 4장).
// 이중 격자 타일의 네 모서리는 칸 가운데다. 샛길인 모서리끼리 타일 변(가로·세로 이웃)과 대각선(대각 이웃만 있을 때)으로 잇고,
// 그 뼈대에서 반지름 HW 안을 흙으로 칠한다. 홀로 떨어진 칸은 칸 가운데의 작은 흙 자리가 된다 (숨은 곳 앞에서 띄엄띄엄 끊긴 샛길).
// 너비는 세상 좌표 노이즈로 흔들어 가장자리가 들쭉날쭉하다 (이웃 타일과 이어진다). 색과 모양은 모두 [임시].
'use strict';
const L = require('./lib');
const { T, PAL, FOREST, hash, rng, fbm, dither, withAlpha, mix, Img } = L;

const HW = 4.6; // 흙 반지름 (px). 길 너비 약 9~12px
const FILLET = 9; // 꺾이는 곳 안쪽 둥근 반지름 (px)
const corners = (index) => [index & 1, (index >> 1) & 1, (index >> 2) & 1, (index >> 3) & 1].map(Boolean); // 왼쪽 위, 오른쪽 위, 왼쪽 아래, 오른쪽 아래
const PT = [[0, 0], [T, 0], [0, T], [T, T]];

function segDist(px, py, [ax, ay], [bx, by]) {
  const dx = bx - ax, dy = by - ay, t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)));
  return Math.hypot(px - ax - dx * t, py - ay - dy * t);
}

// 타일 하나의 뼈대 거리 함수 (뼈대에서 멀어질수록 +)
function skeleton(index) {
  const c = corners(index), segs = [], pts = [];
  for (let i = 0; i < 4; i++) if (c[i]) pts.push(PT[i]);
  for (const [a, b] of [[0, 1], [2, 3], [0, 2], [1, 3]]) if (c[a] && c[b]) segs.push([PT[a], PT[b]]);
  if (c[0] && c[3] && !c[1] && !c[2]) segs.push([PT[0], PT[3]]); // 대각선으로만 이어진 칸
  if (c[1] && c[2] && !c[0] && !c[3]) segs.push([PT[1], PT[2]]);
  // 꺾이는 칸 (모서리 셋): 꺾이는 모서리 P(빠진 모서리의 맞은편) 안쪽을 반지름 FILLET으로 둥글게 메운다 (그 타일 안에서만)
  let fillet = null;
  const n = c.filter(Boolean).length;
  if (n === 3) {
    const miss = c.indexOf(false), P = PT[3 - miss], M = PT[miss];
    const sx = Math.sign(M[0] - P[0]), sy = Math.sign(M[1] - P[1]), R = FILLET;
    fillet = { P, sx, sy, cx: P[0] + sx * (HW + R), cy: P[1] + sy * (HW + R), R };
  }
  const full = index === 15;
  return (x, y) => {
    if (full) return 0; // 2x2칸 샛길은 가운데까지 다 흙
    let d = 99;
    for (const p of pts) d = Math.min(d, Math.hypot(x - p[0], y - p[1]));
    for (const [a, b] of segs) d = Math.min(d, segDist(x, y, a, b));
    if (fillet) {
      const { P, sx, sy, cx, cy, R } = fillet, lx = (x - P[0]) * sx, ly = (y - P[1]) * sy; // 안쪽으로 잰 거리
      if (lx > 0 && ly > 0 && lx < HW + R && ly < HW + R) d = Math.min(d, HW + R - Math.hypot(x - cx, y - cy));
    }
    return d;
  };
}

// spec: fill(u, v) → 흙 색, rim: 가장자리 흙, worn: 가장자리 밖 눌린 풀(그 땅 색, 디더), pebble: [그늘, 몸, 빛], tuft: 길 가운데 풀 포기 색 (없으면 안 둔다)
function trailRow({ seed, fill, rim, worn, pebble, tuft }) {
  const wob = fbm(seed, [[4, 0.55], [8, 0.3], [16, 0.15]]);
  const tiles = [];
  for (let k = 0; k < 20; k++) {
    const index = k < 16 ? k : 15, sk = skeleton(index), img = new Img(T, T);
    const dist = (x, y) => sk(x, y) - HW - (wob(x + 16, y + 16) - 0.5) * 4.4; // 안쪽이 -
    for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) {
      if (index === 0) break;
      const cx = x + 0.5, cy = y + 0.5, d = dist(cx, cy), u = (x + 16) % T, v = (y + 16) % T;
      if (d > 2.2) continue;
      if (d > 0) { // 길가: 눌린 풀이 점점이, 바깥 1px 옅은 그늘
        if (worn && d < 1.6 && dither(x, y) < 0.5 - d * 0.25) img.set(x, y, worn);
        else if (d < 1.1) img.set(x, y, withAlpha(PAL.shadow, 45));
        continue;
      }
      if (d > -1.2) { img.set(x, y, rim); continue; }
      img.set(x, y, fill(u, v));
    }
    // 길 위 작은 것: 돌멩이, 가끔 가운데 풀 포기 (안쪽 깊은 곳에만)
    const r = rng(seed * 7 + k * 13);
    const inside = (x, y, m) => dist(x + 0.5, y + 0.5) < -m;
    for (let i = 0, tries = 0; i < 2 && tries < 30; tries++) {
      const x = 1 + Math.floor(r() * 29), y = 1 + Math.floor(r() * 29);
      if (!inside(x, y, 1.8) || !inside(x + 1, y + 1, 1.8)) continue;
      img.set(x, y, pebble[2]); if (r() < 0.6) { img.set(x + 1, y, pebble[1]); img.set(x + 1, y + 1, pebble[0]); }
      i++;
    }
    if (tuft && (k % 3 === 1 || k >= 16)) for (let tries = 0; tries < 30; tries++) {
      const x = 1 + Math.floor(r() * 28), y = 1 + Math.floor(r() * 28);
      if (!inside(x, y, 2.5) || !inside(x + 2, y + 2, 2.5)) continue;
      img.set(x, y + 1, tuft[1]); img.set(x + 1, y, tuft[2]); img.set(x + 1, y + 1, tuft[1]); img.set(x + 2, y + 1, tuft[0]);
      break;
    }
    tiles.push(img);
  }
  return tiles;
}

const speckle = (base, light, dark, seed) => (u, v) => { const s = hash(u, v, seed); return s < 0.05 ? light : s > 0.95 ? dark : base; };

function rows() {
  const hellFill = mix(PAL.red[4], PAL.sand[1], 0.45);
  return [
    ['trail_capital', '샛길 (수도 마른 풀 위, 밟혀 다져진 한 칸 길)', trailRow({
      seed: 151, fill: speckle(PAL.dryDirt[3], PAL.dryDirt[4], PAL.dryDirt[2], 152), rim: PAL.dryDirt[2], worn: PAL.dry[1],
      pebble: [PAL.dryDirt[1], PAL.dryDirt[3], PAL.dryDirt[5]], tuft: [PAL.dry[1], PAL.dry[3], PAL.dry[4]],
    })],
    ['trail_hell', '샛길 (헬그림 붉은 땅·모래 위)', trailRow({
      seed: 155, fill: speckle(hellFill, mix(hellFill, PAL.sand[3], 0.5), PAL.red[2], 156), rim: PAL.red[2], worn: null,
      pebble: [PAL.red[1], PAL.red[3], PAL.red[5]],
    })],
    ['trail_forest', '샛길 (메르카나의 숲 풀 위, 숲 그림 색)', trailRow({
      seed: 159, fill: speckle(FOREST.dirt[2], FOREST.dirt[3], FOREST.dirt[1], 160), rim: FOREST.dirt[1], worn: FOREST.grass[1],
      pebble: [FOREST.dirt[0], FOREST.dirt[1], FOREST.dirt[3]], tuft: [FOREST.grass[0], FOREST.grass[2], FOREST.grass[3]],
    })],
  ];
}

module.exports = { rows };
