// ③ 붉은 강과 다리: river.png (붉은 강 물가 이중 격자 16종 x 흐름 4장, 가로 흐름과 세로 흐름), bridge.png (다리 칸)
// 배치는 assets/tiles/explore/README.md와 tiles.json. 색과 모양은 모두 [임시].
'use strict';
const L = require('./lib');
const D = require('./dual');
const { T, PAL, hash, rng, dither, withAlpha, Img, Sheet } = L;

const R = PAL.river, RR = PAL.redRock, B = PAL.black;
const FRAMES = 4; // 흐름 그림 수 (한 장에 8px씩 흘러 4장이면 한 바퀴)
const EDGE_SHADE = withAlpha(PAL.shadow, 70);

// 흐르는 무늬 (세상 좌표로 칸마다 되풀이). along = 흐르는 방향 좌표, across = 가로지르는 좌표. 프레임마다 along으로 8px
const STREAKS = (() => {
  const r = rng(301), list = [];
  for (let i = 0; i < 9; i++) list.push({ a: Math.floor(r() * 32), c: Math.floor(r() * 32), len: 3 + Math.floor(r() * 6), hot: r() < 0.35 });
  return list;
})();
const BLOBS = (() => { const r = rng(303), list = []; for (let i = 0; i < 3; i++) list.push({ a: r() * 32, c: r() * 32, rx: 5 + r() * 4, rc: 2.5 + r() * 2 }); return list; })();
function water(along, across, frame) {
  const a = (((along - frame * 8) % 32) + 32) % 32;
  // 느리게 흐르는 밝은 덩이 (어둡게 빛나는 강)
  let c = R[2];
  for (const b of BLOBS) {
    let da = Math.abs(a - b.a); da = Math.min(da, 32 - da);
    let dc = Math.abs(across - b.c); dc = Math.min(dc, 32 - dc);
    const q = (da / b.rx) ** 2 + (dc / b.rc) ** 2;
    if (q < 1) c = q < 0.45 ? R[3] : (dither(along, across) < 1 - q ? R[3] : c);
  }
  if (hash(Math.floor(a / 2), across, 305) < 0.06) c = R[1]; // 어두운 결
  for (const s of STREAKS) {
    if (across !== s.c) continue;
    let da = a - s.a; if (da < 0) da += 32;
    if (da < s.len) c = s.hot && da === s.len - 1 ? R[5] : R[4];
  }
  return c;
}

// 물가: 물 쪽으로 거리 d (경계에서) — 0~1.2 젖은 테 그림자, 1.2~5 붉은 바위 물가 돌, 5~6 짙은 테두리, 그 안 물
function riverRow(horizontal, frame) {
  return D.dualRow({
    rough: 2.5, seed: 311,
    pixel(c) {
      if (c.d < 0) return c.d > -1.1 ? EDGE_SHADE : null;
      if (c.d < 1.2) return RR[1];
      if (c.d < 5) {
        // 돌 하나씩 (물가를 따라 돌아도 끊기지 않게 세상 좌표로)
        const seam = ((Math.floor((c.u + 2) / 5) + Math.floor((c.v + 2) / 5)) % 2) === 0;
        if (c.d >= 1.8 && c.d < 3.3 && seam) return RR[4];
        if (c.d >= 4.2) return RR[1];
        return hash(c.u, c.v, 313) < 0.1 ? RR[2] : RR[3];
      }
      if (c.d < 6) return R[0];
      if (c.d < 7.5) return R[1]; // 물가 가까운 물은 어둡다
      return horizontal ? water(c.u, c.v, frame) : water(c.v, c.u, frame);
    },
  }, 0);
}

// ---------- 다리 (칸 하나씩, 32x32) ----------
// 세로 다리(위아래로 건넘, 강이 동서로 흐름): 열 = [왼쪽, 가운데, 오른쪽, 한 칸 너비] x [위 끝, 가운데, 아래 끝] → 12장
// 가로 다리(좌우로 건넘, 강이 남북으로 흐름): [위, 가운데, 아래, 한 칸 높이] x [왼쪽 끝, 가운데, 오른쪽 끝] → 12장
// 검은 돌 다리 [임시]: 판석 바닥, 양쪽 난간, 끝에 난간 기둥. 난간 높이 4px.
const DECK = [B[1], B[2], B[3], B[4]], RAIL = [B[2], B[3], B[4], B[5]], OUT = PAL.outline.hell;
function deckPx(img, x, y, along, across) {
  // 판석: 건너는 방향으로 8px마다 줄눈, 가로지르는 쪽은 엇갈림
  const row = Math.floor(along / 8), seam = along % 8 === 7 || (across + row * 5) % 11 === 10;
  let c = seam ? DECK[0] : (hash(Math.floor(across / 11), row, 321) < 0.5 ? DECK[2] : DECK[1]);
  if (!seam && along % 8 === 0) c = DECK[3];
  img.set(x, y, c);
}
function verticalPiece(colKind, rowKind) {
  const img = new Img(T, T);
  const railL = colKind === 'left' || colKind === 'single', railR = colKind === 'right' || colKind === 'single';
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) deckPx(img, x, y, y, x);
  const rail = (x0) => {
    for (let y = 0; y < T; y++) { img.set(x0, y, OUT); img.set(x0 + 1, y, RAIL[3]); img.set(x0 + 2, y, RAIL[2]); img.set(x0 + 3, y, RAIL[1]); img.set(x0 + 4, y, OUT); if (y % 8 === 7) img.set(x0 + 2, y, RAIL[0]); }
    img.set(x0 + 5, 0, withAlpha(PAL.shadow, 90)); for (let y = 0; y < T; y++) img.set(x0 + 5, y, withAlpha(PAL.shadow, 70)); // 난간 그늘 (오른쪽)
  };
  if (railL) rail(0);
  if (railR) rail(27);
  const post = (x0, y0) => { // 난간 기둥: 밝은 네모 머리(6x4)와 남쪽 면(2px), 둘레 테두리
    img.rect(x0 - 1, y0 - 1, 8, 8, OUT);
    img.rect(x0, y0, 6, 4, B[5]); img.rect(x0, y0, 6, 1, PAL.black[5]); img.set(x0, y0 + 1, B[5]); img.rect(x0 + 1, y0 + 1, 4, 2, RAIL[2]);
    img.rect(x0, y0 + 4, 6, 2, RAIL[0]);
  };
  if (rowKind === 'top') { if (railL) post(0, 1); if (railR) post(26, 1); }
  if (rowKind === 'bottom') { if (railL) post(0, 24); if (railR) post(26, 24); }
  return img;
}
function horizontalPiece(rowKind, colKind) {
  const img = new Img(T, T);
  const railT = rowKind === 'top' || rowKind === 'single', railB = rowKind === 'bottom' || rowKind === 'single';
  for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) deckPx(img, x, y, x, y);
  if (railT) { // 북쪽 난간: 윗면 + 남쪽 면(바닥 위로 보인다)
    for (let x = 0; x < T; x++) { img.set(x, 0, OUT); img.set(x, 1, RAIL[3]); img.set(x, 2, RAIL[2]); img.set(x, 3, RAIL[1]); img.set(x, 4, RAIL[0]); img.set(x, 5, RAIL[0]); img.set(x, 6, OUT); img.set(x, 7, withAlpha(PAL.shadow, 80)); if (x % 8 === 7) { img.set(x, 4, OUT); img.set(x, 5, OUT); } }
  }
  if (railB) { // 남쪽 난간과 다리 바닥의 남쪽 면 (물 위로 보이는 두께)
    for (let x = 0; x < T; x++) {
      img.set(x, 22, OUT); img.set(x, 23, RAIL[3]); img.set(x, 24, RAIL[2]); img.set(x, 25, RAIL[0]); img.set(x, 26, RAIL[0]);
      img.set(x, 27, B[1]); img.set(x, 28, B[0]); img.set(x, 29, B[0]); img.set(x, 30, OUT);
      if (x % 8 === 7) { img.set(x, 25, OUT); img.set(x, 26, OUT); }
      img.set(x, 31, withAlpha(PAL.shadow, 110)); // 다리 밑 그림자
    }
    // 아치 (가운데 칸에만: 다리 밑으로 물이 흐르는 어두운 구멍)
    if (colKind === 'mid') for (let x = 10; x < 22; x++) { const h = Math.round(Math.sqrt(Math.max(0, 36 - (x - 15.5) ** 2)) * 0.5); for (let y = 30 - h; y < 31; y++) img.set(x, y, R[0]); }
  }
  if (colKind === 'left' || colKind === 'right') {
    // 끝의 난간 기둥
    const x0 = colKind === 'left' ? 1 : 24;
    if (railT) { img.rect(x0, 0, 7, 6, RAIL[3]); img.rect(x0, 6, 7, 3, RAIL[0]); }
    if (railB) { img.rect(x0, 19, 7, 6, RAIL[3]); img.rect(x0, 25, 7, 3, RAIL[0]); }
  }
  return img;
}

function build() {
  // river.png: 줄 = 흐름 그림. 0~3 가로 흐름(동서), 4~7 세로 흐름(남북). 열 = 이중 격자 번호 0~15
  const rows = [];
  for (const hz of [true, false]) for (let f = 0; f < FRAMES; f++) rows.push(riverRow(hz, f));
  const rs = new Sheet(16, rows.length);
  rows.forEach((tiles, row) => tiles.forEach((t, col) => rs.put(col, row, t.px)));
  rs.save('river.png');
  // bridge.png
  const vk = ['left', 'mid', 'right', 'single'], rk = ['top', 'mid', 'bottom'];
  const bs = new Sheet(12, 2);
  let col = 0; for (const r of rk) for (const c of vk) bs.put(col++, 0, verticalPiece(c, r).px);
  col = 0; for (const c of rk.map((k) => k === 'top' ? 'left' : k === 'bottom' ? 'right' : 'mid')) for (const r of ['top', 'mid', 'bottom', 'single']) bs.put(col++, 1, horizontalPiece(r, c).px);
  bs.save('bridge.png');
  return {
    'river.png': { tile: 32, columns: 16, kind: 'dual_grid_frames', frames: FRAMES, fps: 6, rows: [
      ...Array.from({ length: FRAMES }, (_, f) => ({ id: `flow_east_${f}`, name: `붉은 강 동서로 흐름 ${f + 1}장` })),
      ...Array.from({ length: FRAMES }, (_, f) => ({ id: `flow_south_${f}`, name: `붉은 강 남북으로 흐름 ${f + 1}장` })),
    ] },
    'bridge.png': { tile: 32, columns: 12, kind: 'pieces', rows: [
      { id: 'vertical', name: '세로 다리 (위아래로 건넘). 열 = 줄(위 끝 0~3, 가운데 4~7, 아래 끝 8~11) x 너비 자리(왼쪽, 가운데, 오른쪽, 한 칸)' },
      { id: 'horizontal', name: '가로 다리 (좌우로 건넘). 열 = 칸(왼쪽 끝 0~3, 가운데 4~7, 오른쪽 끝 8~11) x 높이 자리(위, 가운데, 아래, 한 칸)' },
    ] },
  };
}

module.exports = { build };
if (require.main === module) build();
