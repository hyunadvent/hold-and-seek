// 배경 물체 그리기 (옆에서 본 모습). 모두 작은 캔버스에 그려 테두리를 두른 뒤 겹에 얹는다.
// 빛은 왼쪽 위: 왼쪽 면이 밝고 오른쪽 면이 어둡다. 생김새는 모두 [임시].
'use strict';
const { Cv, mix, alpha, dark, hash, rng, pick, haze } = require('./common');

// 작은 그림 하나: 그리고(paint) → 테두리 → 대기 원근(fog) → 겹에 아래 가운데 기준으로 얹는다
function stamp(layer, x, by, w, h, paint, { outline, fog = 0, sky, alpha: a = 1 } = {}) {
  const s = new Cv(h, w);
  paint(s);
  if (outline) s.outline(outline);
  if (fog > 0) s.map((c) => haze(c, sky, fog));
  layer.draw(s, Math.round(x - w / 2), Math.round(by - h), a);
}

// 전나무 (숲 그림의 전나무처럼 층진 잎, 청록 경사)
function fir(layer, x, by, h, R, o) {
  const w = Math.round(h * 0.62) | 1, L = R.leaf, T = R.trunk, r = rng(Math.round(x * 13 + h));
  stamp(layer, x, by, w + 2, h, (s) => {
    const cx = (w + 2) / 2, trunkH = Math.max(3, Math.round(h * 0.14)), tw = Math.max(2, Math.round(h / 16));
    for (let y = h - trunkH - 2; y < h; y++) for (let i = 0; i < tw; i++) s.set(Math.floor(cx - tw / 2) + i, y, i === 0 ? T[3] : i === tw - 1 ? T[0] : T[1]);
    const tiers = Math.max(3, Math.round(h / 13)), crownH = h - trunkH;
    for (let y = 0; y < crownH; y++) {
      const f = y / crownH, tier = Math.min(tiers - 1, Math.floor(f * tiers)), lf = f * tiers - tier;
      const hw = (w / 2) * (0.25 + 0.75 * (tier + 1) / tiers) * (0.45 + 0.55 * lf) + (r() < 0.3 ? 1 : 0);
      for (let dx = -Math.floor(hw); dx <= Math.floor(hw); dx++) {
        const k = dx / Math.max(1, hw);
        let c = k < -0.45 ? L[3] : k < 0.25 ? L[2] : L[1];
        if (lf > 0.82) c = L[1];               // 층 아래 그늘
        if (lf < 0.15 && k < 0) c = L[4] || L[3]; // 층 위 빛
        s.set(Math.floor(cx + dx), y, c);
      }
    }
  }, { outline: L[0], ...o });
}

// 마른 나무·죽은 나무 (가지가 옆으로 벌어진다). leaves = 남은 잎 색 경사 (없으면 잎 없음)
function deadTree(layer, x, by, h, trunk, leaves, o, seed = 1) {
  const w = Math.round(h * 0.9), r = rng(seed * 977 + Math.round(x));
  stamp(layer, x, by, w, h, (s) => {
    const branch = (x0, y0, ang, len, wid, depth) => {
      const n = Math.round(len);
      let px = x0, py = y0;
      for (let i = 0; i < n; i++) {
        px += Math.cos(ang); py += Math.sin(ang);
        for (let k = 0; k < wid; k++) s.set(px + k - Math.floor(wid / 2), py, k === 0 ? trunk[3] : k === wid - 1 ? trunk[0] : trunk[1]);
        if (depth > 0 && i > n * 0.45 && r() < 0.11) branch(px, py, ang + (r() < 0.5 ? -1 : 1) * (0.5 + r() * 0.5), len * (0.35 + r() * 0.25), Math.max(1, wid - 1), depth - 1);
      }
      if (leaves && depth <= 1) for (let k = 0; k < 6; k++) if (r() < 0.55) s.set(px + Math.round((r() - 0.5) * 5), py + Math.round((r() - 0.5) * 3), leaves[Math.floor(r() * leaves.length)]);
      if (depth > 0) { branch(px, py, ang - 0.45 - r() * 0.3, len * 0.5, Math.max(1, wid - 1), depth - 1); branch(px, py, ang + 0.45 + r() * 0.3, len * 0.5, Math.max(1, wid - 1), depth - 1); }
    };
    branch(w / 2, h - 1, -Math.PI / 2 + (r() - 0.5) * 0.2, h * 0.5, Math.max(2, Math.round(h / 14)), 3);
  }, { outline: dark(trunk[0], 0.3), ...o });
}

// 덤불 (둥근 덩이 몇 개)
function bush(layer, x, by, w, h, L, o) {
  const r = rng(Math.round(x * 7 + w));
  stamp(layer, x, by, w + 2, h + 1, (s) => {
    const n = 4;
    for (let k = 0; k < n; k++) {
      const ry = h * (k === 1 || k === 2 ? 0.5 + r() * 0.12 : 0.32 + r() * 0.12), rx = Math.min(ry * 1.25, w / 3), cx = 1 + rx + (w - 2 * rx) * (k / (n - 1)) + (r() - 0.5) * 2; // 가운데 덩이가 높다
      const cy = h + 1 - ry - (k % 2 ? 0 : r() * h * 0.25);
      s.ellipse(cx, cy, rx, ry, (dx, dy, px, py) => pick(L.slice(1), 0.55 - dx * 0.3 - dy * 0.45, px, py));
    }
  }, { outline: L[0], ...o });
}

// 바위 덩이 (왼쪽 위가 밝다, 금과 이끼)
function boulder(layer, x, by, w, h, S, o, moss) {
  const r = rng(Math.round(x * 11 + w * 3));
  stamp(layer, x, by, w + 2, h + 1, (s) => {
    const cx = (w + 2) / 2;
    for (let y = 0; y < h; y++) for (let i = 0; i < w + 2; i++) {
      const dx = (i + 0.5 - cx) / (w / 2), dy = (y + 0.5 - h) / h;      // dy: -1 위 ~ 0 바닥
      const top = 1 - Math.pow(Math.abs(dx), 2.2 + (hash(i, 0, w) * 0.6));
      if (-dy > top || Math.abs(dx) > 1) continue;
      const v = 0.6 - dx * 0.35 + dy * 0.45;
      let c = pick(S, v, i, y);
      if (moss && -dy > top - 0.12 && dx < 0.2 && hash(i, y, 5) < 0.6) c = moss[hash(i, y, 6) < 0.5 ? 0 : 1];
      s.set(i, y, c);
    }
    for (let k = 0; k < 2; k++) { let px = Math.round(cx + (r() - 0.5) * w * 0.6), py = Math.round(h * (0.3 + r() * 0.3)); for (let j = 0; j < 4; j++) { s.get(px, py) && s.set(px, py, S[0]); px += r() < 0.5 ? 1 : 0; py += 1; } }
  }, { outline: dark(S[0], 0.2), ...o });
}

// 돌 쌓은 벽 토막 (무너진 성벽·건물 벽). tops = 열마다 높이 줄이기 (무너짐), holes = 창 구멍 [x, y, w, h]
function stoneWall(layer, x, by, w, h, S, o, seed = 1, holes = []) {
  const r = rng(seed * 131 + Math.round(x)), cut = [];
  let cur = 0; for (let i = 0; i < w; i++) { if (r() < 0.18) cur = Math.max(0, Math.min(h * 0.55, cur + (r() - 0.45) * 6)); cut.push(Math.round(cur + (i < 3 || i > w - 4 ? r() * 4 : 0))); }
  stamp(layer, x, by, w, h, (s) => {
    for (let i = 0; i < w; i++) for (let y = cut[i]; y < h; y++) {
      if (holes.some(([hx, hy, hw, hh]) => i >= hx && i < hx + hw && y >= hy && y < hy + hh && !(y === hy && (i === hx || i === hx + hw - 1)))) continue;
      const row = Math.floor((h - 1 - y) / 4), joint = (h - 1 - y) % 4 === 3 || (i + (row % 2) * 4) % 8 === 0;
      let c = joint ? S[1] : (hash(Math.floor((i + (row % 2) * 4) / 8), row, seed) < 0.3 ? S[2] : S[3]);
      if (y <= cut[i] + 1) c = S[4];                                   // 무너진 윗면 빛
      if (i < 2) c = S[Math.min(S.length - 1, 4)]; if (i >= w - 2) c = S[1]; // 왼쪽 빛, 오른쪽 그늘
      s.set(i, y, c);
    }
    for (const [hx, hy, hw, hh] of holes) for (let y = hy; y < hy + hh; y++) if (s.get(hx + hw, y)) s.set(hx + hw, y, S[1]);
  }, { outline: dark(S[0], 0.25), ...o });
}

// 기둥 (부러진 위)
function column(layer, x, by, h, S, o, seed = 1) {
  const w = 7, r = rng(seed * 71 + Math.round(x)), broken = Math.round(r() * 5);
  stamp(layer, x, by, w + 2, h, (s) => {
    for (let y = 0; y < h; y++) for (let i = 1; i <= w; i++) {
      const topCut = broken * (i / w);
      if (y < topCut) continue;
      const dx = (i - 1) / (w - 1);
      let c = dx < 0.3 ? S[4] : dx < 0.7 ? S[3] : S[2];
      if (y > h - 4) c = dx < 0.5 ? S[3] : S[1];             // 받침
      if ((y + 1) % 9 === 0) c = S[1];                         // 돌 마디
      s.set(i, y, c);
    }
    for (let i = 0; i <= w + 1; i++) s.set(i, h - 1, S[1]);
  }, { outline: dark(S[0], 0.25), ...o });
}

// 붉은 바위 탑 (헬그림: 층진 붉은 바위, 위가 평평하거나 뾰족)
function rockSpire(layer, x, by, w, h, S, o, seed = 1, sharp = false) {
  const r = rng(seed * 53 + Math.round(x));
  // 옆 가장자리가 매끄럽게 흔들리는 바위 (턱은 몇 군데만)
  const ph = [r() * 6, r() * 6, r() * 6], prof = [];
  for (let y = 0; y < h; y++) {
    const f = y / h, wob = Math.sin(y * 0.35 + ph[0]) * 0.08 + Math.sin(y * 0.9 + ph[1]) * 0.05;
    const hw = sharp ? Math.pow(f, 0.8) * w / 2 : (0.62 + 0.38 * Math.pow(f, 1.2) + wob) * w / 2 * (y < 3 ? 0.9 + 0.1 * y / 3 : 1);
    prof.push({ hw, off: sharp ? 0 : Math.sin(y * 0.22 + ph[2]) * w * 0.05 });
  }
  stamp(layer, x, by, w + 2, h, (s) => {
    const cx = (w + 2) / 2;
    for (let y = 0; y < h; y++) for (let i = 0; i < w + 2; i++) {
      const dx = (i + 0.5 - cx - prof[y].off) / Math.max(1, prof[y].hw);
      if (Math.abs(dx) > 1) continue;
      let c = pick(S.slice(1), 0.62 - dx * 0.42, i, y);
      if ((y % 11 === 10 && hash(i >> 3, y, seed) < 0.5) || (dx > 0.6 && hash(i, y >> 2, seed) < 0.35)) c = S[1];  // 갈라진 층
      if (!sharp && y < 2) c = S[S.length - 2];
      s.set(i, y, c);
    }
  }, { outline: dark(S[0], 0.3), ...o });
}

// 마법 탑 (보랏빛 돌, 뾰족 지붕, 빛나는 창)
function magicTower(layer, x, by, h, M, C, o, seed = 1) {
  const w = Math.max(9, Math.round(h * 0.22)) | 1;
  stamp(layer, x, by, w + 6, h, (s) => {
    const cx = (w + 6) / 2, roofH = Math.round(h * 0.28);
    for (let y = 0; y < h; y++) {
      const hw = y < roofH ? (w / 2 + 2) * (y / roofH) : w / 2;
      for (let dx = -Math.floor(hw); dx <= Math.floor(hw); dx++) {
        const k = dx / Math.max(1, hw);
        let c = y < roofH ? (k < -0.2 ? M[4] : k < 0.4 ? M[3] : M[2]) : (k < -0.5 ? M[4] : k < 0.4 ? M[3] : M[2]);
        if (y >= roofH && (y - roofH) % 6 === 5) c = M[1];
        if (y === roofH || y === roofH + 1) c = M[1];   // 처마 그늘
        s.set(Math.floor(cx + dx), y, c);
      }
    }
    for (let y = roofH + 5; y < h - 6; y += 9) { s.set(Math.floor(cx), y, C[3]); s.set(Math.floor(cx), y + 1, C[2]); s.set(Math.floor(cx), y + 2, C[1]); s.set(Math.floor(cx) - 1, y + 1, C[1]); }
    s.set(Math.floor(cx), 0, C[3]);
  }, { outline: M[0], ...o });
  // 창 빛 번짐 (옅게)
  for (let y = by - h + Math.round(h * 0.28) + 4; y < by - 6; y += 9) for (let dy = -3; dy <= 3; dy++) for (let dx = -3; dx <= 3; dx++) {
    const d = Math.hypot(dx, dy); if (d < 3.5) layer.set(x + dx, y + dy + 1, C[2], 0.12 * (1 - d / 3.5));
  }
}

// 수정 (빛나는 결정)
function crystal(layer, x, by, h, C, o) {
  const w = Math.max(3, Math.round(h * 0.4));
  stamp(layer, x, by, w + 2, h, (s) => {
    for (let y = 0; y < h; y++) { const hw = y < h * 0.3 ? (y / (h * 0.3)) * w / 2 : w / 2 * (1 - (y - h * 0.3) / (h * 1.6)); for (let dx = -Math.floor(hw); dx <= Math.floor(hw); dx++) s.set(Math.floor((w + 2) / 2 + dx), y, dx < 0 ? C[3] : dx === 0 ? C[2] : C[1]); }
  }, { outline: C[0], ...o });
  for (let dy = -h; dy <= 2; dy++) for (let dx = -6; dx <= 6; dx++) { const d = Math.hypot(dx, (dy + h / 2) * 0.7); if (d < 7) layer.set(x + dx, by + dy, C[2], 0.1 * (1 - d / 7)); }
}

// 버려진 수레 (부서진 바퀴)
function cart(layer, x, by, Wd, o) {
  stamp(layer, x, by, 30, 16, (s) => {
    for (let i = 2; i < 26; i++) for (let y = 4; y < 9; y++) s.set(i, y, y === 4 ? Wd[3] : y === 8 ? Wd[0] : (i % 6 === 0 ? Wd[1] : Wd[2]));
    for (let i = 0; i < 6; i++) s.set(26 + i * 0.6, 6 + i * 0.4, Wd[1]);            // 손잡이
    s.ellipse(8, 11, 4.5, 4.5, (dx, dy) => (Math.hypot(dx, dy) > 0.7 ? Wd[1] : Math.abs(dx) < 0.2 || Math.abs(dy) < 0.2 ? Wd[2] : null));
    for (let i = 0; i < 6; i++) s.set(20 + i, 14 - (i > 3 ? 1 : 0), Wd[2]);            // 떨어진 바퀴 조각
  }, { outline: dark(Wd[0], 0.3), ...o });
}

module.exports = { stamp, fir, deadTree, bush, boulder, stoneWall, column, rockSpire, magicTower, crystal, cart };
