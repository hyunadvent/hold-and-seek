// ① 수도와 헬그림의 땅과 경계: ground.png (칸 땅 변형), edges.png (땅끼리 경계, 이중 격자 16종 + 가득 찬 변형 4장)
// 배치는 assets/tiles/explore/README.md와 tiles.json. 색과 모양은 모두 [임시].
'use strict';
const L = require('./lib');
const D = require('./dual');
const { T, PAL, FOREST, hash, rng, fbm, dither, pick, withAlpha, mix, Img, Sheet } = L;

// ---------- 바탕 무늬 ----------
// 숲 타일 그림처럼 바탕은 평평한 한 색에 드문 점만 둔다 (칸마다 되풀이되는 큰 무늬는 줄지어 보여서 쓰지 않는다).
// 얼룩·풀 포기·돌·바람 무늬 같은 큰 것은 변형마다 다른 자리에 얹는다 (patches, scatter).
const speck = (u, v, s) => hash(u, v, s);
const flat = (base, light, dark, seed, pl = 0.025, pd = 0.02) => (u, v) => { const s = speck(u, v, seed); return s < pl ? light : s > 1 - pd ? dark : base; };
const tex = {
  dry: flat(PAL.dry[3], PAL.dry[4], PAL.dry[2], 5),
  forest: flat(FOREST.grass[2], FOREST.grass[3], FOREST.grass[1], 6, 0.02, 0.015),
  red: flat(PAL.red[3], PAL.red[4], PAL.red[2], 7, 0.03, 0.025),
  sand: flat(PAL.sand[3], PAL.sand[4], PAL.sand[2], 8, 0.03, 0.012),
  roadCapital: flat(PAL.dryDirt[3], PAL.dryDirt[4], PAL.dryDirt[2], 9, 0.03, 0.035),
  roadForest: flat(FOREST.dirt[2], FOREST.dirt[3], FOREST.dirt[1], 10, 0.02, 0.035),
};
// 얼룩: 가장자리를 디더로 흐린 둥근 덩이. inside(x, y)가 참인 곳에만 칠한다.
function patch(img, cx, cy, rx, ry, color, inside, soft = 0.35) {
  for (let y = Math.floor(cy - ry); y <= cy + ry; y++) for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
    const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry, q = dx * dx + dy * dy;
    if (q > 1 || !inside(x, y)) continue;
    if (q > 1 - soft && dither(x, y) < (q - (1 - soft)) / soft) continue;
    img.set(x, y, color);
  }
}
// 변형마다 얼룩 몇 개 (모양 안쪽, 경계에서 margin 이상)
function patches(img, shape, k, seed, list, margin = 2) {
  const r = rng(seed + k * 31);
  for (const [color, count, rmin, rmax] of list) for (let i = 0; i < count; i++) {
    if (r() < 0.45) continue; // 얼룩 없는 칸도 많다
    const rx = rmin + r() * (rmax - rmin), ry = rx * (0.55 + r() * 0.3), cx = 2 + r() * 28, cy = 2 + r() * 28;
    patch(img, cx, cy, rx, ry, color, (x, y) => x >= 0 && y >= 0 && x < T && y < T && (!shape || shape.dist(x + 0.5, y + 0.5) >= margin) &&
      (shape ? true : x >= 1 && y >= 1 && x < T - 1 && y < T - 1));
  }
}
// 바람 무늬: 동서로 짧게 물결치는 줄 (아래 어둡고 위 밝음)
function ripples(img, shape, k, seed, count) {
  const r = rng(seed + k * 17);
  for (let i = 0; i < count; i++) {
    const x0 = 2 + Math.floor(r() * 18), y0 = 3 + Math.floor(r() * 26), len = 6 + Math.floor(r() * 8), ph = r() * 6;
    for (let j = 0; j < len; j++) {
      const x = x0 + j, y = y0 + Math.round(Math.sin(j * 0.7 + ph) * 0.8);
      if (x >= T - 1 || y < 1 || y >= T - 1) continue;
      if (shape && (shape.dist(x + 0.5, y + 0.5) < 2 || shape.dist(x + 0.5, y - 0.5) < 2)) continue;
      img.set(x, y, PAL.sand[2]); if (j > 0 && j < len - 1) img.set(x, y - 1, PAL.sand[5]);
    }
  }
}

// ---------- 판석 (수도 돌길, 헬그림 검은 돌) ----------
// 벽돌처럼 엇갈린 판석 (8x8, 홀수 줄은 4px 비킴). 무늬는 세상 좌표로 칸마다 되풀이된다.
// 반 칸 비켜 놓이는 이중 격자 타일의 가장자리(세상 좌표 16px 선)를 넘는 돌은 변형과 상관없이 같게 그리고(이웃 타일과 이어지게),
// 타일 안쪽에 온전히 든 돌만 변형마다 빛깔·금·빠짐이 달라진다 (칸마다 똑같이 되풀이되지 않게).
function stoneAt(u, v) {
  const row = Math.floor(v / 8), off = row % 2 ? 4 : 0, idx = Math.floor((u + off) / 8), x0 = idx * 8 - off;
  return { id: row * 4 + (idx % 4), x0, x1: x0 + 8, y0: row * 8, row, crosses: x0 < 16 && x0 + 8 > 16 };
}
// 판석 한 점. pal = [줄눈, 그늘, 몸1, 몸2, 몸3, 빛], broken(stone, key) → 'gap'|'crack'|null. key = 변형 (가장자리를 넘는 돌은 0)
function flagstone(u, v, variant, pal, broken, glow) {
  const s = stoneAt(u, v), key = s.crosses ? 0 : variant, b = broken(s, key);
  const lu = u - s.x0, lv = v - s.y0;
  if (lu === 7 || lv === 7) return pal[0]; // 줄눈 (오른쪽·아래)
  if (b === 'gap') return null;
  const tone = 2 + Math.floor(hash(s.id, key, 77) * 3);
  let c = pal[tone];
  if (lu === 0 || lv === 0) c = pal[Math.min(5, tone + 1)]; // 왼쪽 위 가장자리 빛
  if (lu === 6 || lv === 6) c = pal[1]; // 오른쪽 아래 그늘
  if (b === 'crack' || b === 'glow') {
    const k = Math.floor(hash(s.id, key, 78) * 4);
    const on = k % 2 ? Math.abs(lu - lv) < 0.6 && lu > 1 && lu < 6 : Math.abs(lu + lv - 6) < 0.6 && lv > 0 && lv < 6;
    if (on) c = b === 'glow' ? glow : pal[1];
  }
  return c;
}

// ---------- 줄마다 ----------
const capitalTuft = [PAL.dry[1], PAL.dry[3], PAL.dry[5]];
const forestTuft = [FOREST.grass[0], FOREST.grass[2], FOREST.grass[3]];
const redPebble = [PAL.red[1], PAL.red[3], PAL.red[5]];
const dirtPebble = [PAL.dryDirt[1], PAL.dryDirt[3], PAL.dryDirt[5]];
const stonePebble = [PAL.stone[2], PAL.stone[4], PAL.stone[6]];
const EDGE_SHADE = withAlpha(PAL.shadow, 60); // 경계 바깥 1px 그늘 (어느 땅 위에도 맞게 반투명)

// 땅 위에 깔리는 지형 (흙길 등): 안쪽 = 무늬, 경계 안쪽 rim px = 가장자리 색, 바깥 1px = 반투명 그늘
function flatLayer({ fill, rim, rimWidth = 1.3, rough = 3, seed, shade = true, encroach, details }) {
  return D.dualRow({
    rough, seed,
    pixel(c) {
      if (c.d < 0) return shade && c.d > -1.1 ? EDGE_SHADE : null;
      if (encroach && c.d < 2.4 && hash(c.u, c.v, seed) < 0.4 - c.d * 0.12) return encroach[hash(c.u, c.v, seed + 1) < 0.5 ? 0 : 1];
      if (rim && c.d < rimWidth) return rim;
      return fill(c);
    },
    details,
  });
}

// 얼룩 목록: [색, 개수, 최소 반지름, 최대 반지름]
const DRY_PATCH = [[PAL.dry[4], 1, 3, 6], [PAL.dry[2], 1, 3, 5]];
const RED_PATCH = [[PAL.red[2], 1, 3, 6], [PAL.red[4], 1, 2, 4]];
const SAND_PATCH = [[PAL.sand[4], 1, 4, 7]];
const ROAD_PATCH = [[PAL.dryDirt[2], 1, 2, 4], [PAL.dryDirt[4], 1, 2, 4]];

function rows() {
  const out = [];
  // 0 흙길 (수도)
  out.push(['road_capital', '흙길 (잃어버린 수도의 마른 풀 위)', flatLayer({
    seed: 101,
    fill: (c) => tex.roadCapital(c.u, c.v), rim: PAL.dryDirt[2], encroach: [PAL.dry[2], PAL.dry[3]],
    details: (img, s, i, vr, k) => {
      patches(img, s, k, 3000, ROAD_PATCH, 3);
      D.scatter(img, s, 1 + (k % 2), 1000 + k, 3, 3, 3, (im, x, y, r) => D.pebble(im, x, y, dirtPebble, r() < 0.4));
      D.scatter(img, s, k % 3 === 0 ? 1 : 0, 1100 + k, 4, 3, 4, (im, x, y, r) => D.tuft(im, x, y, capitalTuft, r));
    },
  })]);
  // 1 흙길 (숲)
  out.push(['road_forest', '흙길 (메르카나의 숲 풀 위, 숲 그림 색)', flatLayer({
    seed: 103,
    fill: (c) => tex.roadForest(c.u, c.v), rim: FOREST.dirt[1], encroach: [FOREST.grass[1], FOREST.grass[2]],
    details: (img, s, i, vr, k) => {
      patches(img, s, k, 3100, [[FOREST.dirt[3], 1, 2, 4]], 3);
      D.scatter(img, s, 2, 1200 + k, 3, 3, 3, (im, x, y, r) => D.pebble(im, x, y, [FOREST.dirt[0], FOREST.dirt[1], FOREST.dirt[3]], r() < 0.3));
    },
  })]);
  // 2 돌길 (수도): 깨진 판석. 경계 가까운 돌은 통째로 빠져 가장자리가 돌 모양으로 들쭉날쭉하다
  {
    const pal = [PAL.stone[1], PAL.stone[2], PAL.stone[3], PAL.stone[4], PAL.stone[4], PAL.stone[5]];
    out.push(['paved_capital', '돌길·광장 (수도, 깨진 판석)', D.dualRow({
      rough: 3, seed: 105,
      pixel(c) {
        if (c.d < 0) return null;
        const s = stoneAt(c.u, c.v), need = 1.5 + 4 * hash(s.id, 9, 105); // 돌마다 경계에서 이만큼 안쪽이어야 남는다
        const edgeGap = c.d < need;
        const broken = (st, key) => edgeGap ? 'gap' : (hash(st.id, key, 106) < 0.05 ? 'gap' : hash(st.id, key, 107) < 0.2 ? 'crack' : null);
        const col = flagstone(c.u, c.v, c.variant, pal, broken);
        if (col && !(col === pal[0] && edgeGap)) return col;
        // 빠진 자리: 흙 (경계 바로 안은 비워 그 칸의 땅이 보인다)
        return c.d > 2.5 ? (hash(c.u, c.v, 108) < 0.3 ? PAL.dryDirt[2] : PAL.dryDirt[3]) : null;
      },
      details(img, s, i, vr, k) {
        D.scatter(img, s, k % 2 ? 1 : 0, 1300 + k, 4, 3, 4, (im, x, y, r) => D.tuft(im, x, y, capitalTuft, r));
      },
    })]);
  }
  // 3 검은 돌 (헬그림): 금에서 붉은 빛이 조금 샌다 [임시]
  {
    const pal = [PAL.black[0], PAL.black[1], PAL.black[2], PAL.black[3], PAL.black[3], PAL.black[4]];
    out.push(['paved_hell', '검은 돌길·광장 (헬그림)', D.dualRow({
      rough: 3, seed: 109,
      pixel(c) {
        if (c.d < 0) return c.d > -1.1 ? EDGE_SHADE : null;
        const s = stoneAt(c.u, c.v), need = 1 + 3 * hash(s.id, 9, 109);
        const edgeGap = c.d < need;
        const broken = (st, key) => edgeGap ? 'gap' : (hash(st.id, key, 110) < 0.012 ? 'gap' : hash(st.id, key, 111) < 0.1 ? (hash(st.id, key, 112) < 0.3 ? 'glow' : 'crack') : null);
        const col = flagstone(c.u, c.v, c.variant, pal, broken, PAL.river[2]);
        if (col && !(col === pal[0] && edgeGap)) return col;
        return c.d > 2 ? PAL.black[1] : null; // 빠진 돌 자리는 움푹 어둡다
      },
    })]);
  }
  // 4 모래 (헬그림의 붉은 땅 위)
  out.push(['sand', '모래 (헬그림 붉은 땅 위)', D.dualRow({
    rough: 5, seed: 113,
    pixel(c) {
      if (c.d < 0) return null;
      if (c.d < 2.5) return dither(c.x, c.y) < (c.d / 2.5) ? tex.sand(c.u, c.v) : (c.d < 1.2 ? PAL.sand[1] : PAL.sand[2]);
      return tex.sand(c.u, c.v);
    },
    details: (img, s, i, vr, k) => {
      patches(img, s, k, 3200, SAND_PATCH, 3);
      ripples(img, s, k, 3300, 2 + (k % 2));
      D.scatter(img, s, k % 3 === 1 ? 1 : 0, 1400 + k, 3, 3, 3, (im, x, y) => D.pebble(im, x, y, redPebble, false));
    },
  })]);
  // 5 불탄 땅 (모든 지역, 반투명 덮개: 그 칸의 땅이 비친다)
  out.push(['scorched', '불탄 땅 (모든 지역, 반투명 덮개)', D.dualRow({
    rough: 6, seed: 117,
    pixel(c) {
      if (c.d < -3) return null;
      if (c.d < 0) return dither(c.x, c.y) < (c.d + 3) / 3 * 0.6 ? withAlpha(PAL.soot, 110) : null; // 그을음 번짐
      if (c.d < 2.5) return withAlpha(PAL.soot, 150 + 30 * c.d);
      const s = hash(c.u, c.v, 120);
      return withAlpha(s < 0.05 ? PAL.ash[3] : s > 0.96 ? PAL.soot : PAL.ash[1], 220);
    },
    details(img, s, i, vr, k) {
      patches(img, s, k, 3400, [[withAlpha(PAL.ash[2], 235), 1, 3, 6], [withAlpha(PAL.ash[0], 240), 1, 2, 5]], 2);
      D.scatter(img, s, 3, 1500 + k, 2.5, 3, 2, (im, x, y, r) => { im.set(x, y, PAL.soot); im.set(x + 1, y, PAL.ash[0]); if (r() < 0.5) im.set(x + 2, y + 1, PAL.soot); });
      D.scatter(img, s, k % 2 ? 1 : 0, 1600 + k, 3, 2, 2, (im, x, y) => { im.set(x, y, PAL.ember[2]); im.set(x + 1, y + 1, PAL.ember[1]); });
      if (k >= 16 && k % 2 === 0) D.scatter(img, s, 1, 1700 + k, 5, 5, 5, (im, x, y) => {
        // 탄 그루터기 (위에서 본 둥근 나이테, 남쪽에 짧은 앞면)
        im.rect(x, y + 1, 5, 2, PAL.wood[0]); im.rect(x + 1, y, 3, 4, PAL.wood[0]);
        im.rect(x + 1, y + 1, 3, 2, PAL.ash[1]); im.set(x + 2, y + 1, PAL.ash[3]);
        im.rect(x + 1, y + 4, 3, 1, PAL.soot); im.set(x + 4, y + 3, PAL.ember[1]);
      });
    },
  })]);
  // 6 부서진 무기가 흩어진 땅의 바닥: 짓밟힌 흙 (무기·방패·깃발은 장식 시트에서 얹는다)
  out.push(['debris_ground', '짓밟힌 흙 (부서진 무기 칸 바닥, 반투명)', D.dualRow({
    rough: 6, seed: 121,
    pixel(c) {
      if (c.d < 0) return null;
      if (c.d < 3 && dither(c.x, c.y) > c.d / 3) return null;
      return withAlpha(hash(c.u, c.v, 122) < 0.08 ? PAL.dryDirt[2] : PAL.dryDirt[3], 205);
    },
    details(img, s, i, vr, k) {
      patches(img, s, k, 3500, [[withAlpha(PAL.dryDirt[2], 220), 2, 2, 4]], 3);
      D.scatter(img, s, 2, 1800 + k, 2, 3, 3, (im, x, y, r) => D.pebble(im, x, y, stonePebble, r() < 0.5));
      D.scatter(img, s, 1 + (k % 2), 1900 + k, 2, 2, 1, (im, x, y) => { im.set(x, y, PAL.metal[3]); im.set(x + 1, y, PAL.metal[1]); }); // 쇳조각
      D.scatter(img, s, 1, 2000 + k, 2, 3, 1, (im, x, y) => { im.set(x, y, PAL.wood[3]); im.set(x + 1, y, PAL.wood[2]); im.set(x + 2, y, PAL.wood[1]); }); // 나뭇조각
      if (k % 3 === 0) D.scatter(img, s, 1, 2100 + k, 3, 2, 2, (im, x, y) => { im.set(x, y, PAL.blood[1]); im.set(x + 1, y, PAL.blood[0]); im.set(x, y + 1, PAL.blood[0]); });
    },
  })]);
  // 7 지역 섞기: 수도 마른 풀 (숲 풀 위). 경계 3px는 점점이 흩어진다
  out.push(['blend_capital_on_forest', '지역 경계: 수도 마른 풀 (숲 풀 위)', D.dualRow({
    rough: 7, seed: 125,
    pixel(c) {
      if (c.d < 0) return null;
      if (c.d < 3 && hash(c.u, c.v, 126) > c.d / 3) return null;
      return tex.dry(c.u, c.v);
    },
    details: (img, s, i, vr, k) => { patches(img, s, k, 3600, DRY_PATCH, 3); D.scatter(img, s, 2, 2200 + k, 1.5, 3, 4, (im, x, y, r) => D.tuft(im, x, y, capitalTuft, r)); },
  })]);
  // 8 지역 섞기: 헬그림 붉은 땅 (수도 풀 위)
  out.push(['blend_hell_on_capital', '지역 경계: 헬그림 붉은 땅 (수도 풀 위)', D.dualRow({
    rough: 7, seed: 129,
    pixel(c) {
      if (c.d < 0) return null;
      if (c.d < 3 && hash(c.u, c.v, 130) > c.d / 3) return c.d > 1.5 ? PAL.red[2] : null;
      return tex.red(c.u, c.v);
    },
    details: (img, s, i, vr, k) => { patches(img, s, k, 3700, RED_PATCH, 3); D.scatter(img, s, 2, 2300 + k, 2, 3, 3, (im, x, y, r) => D.pebble(im, x, y, redPebble, r() < 0.4)); },
  })]);
  // 9 모래 언덕: 밝은 윗면, 어두운 남쪽 면, 바람 무늬. 지나갈 수 있는 낮은 언덕이라 테두리선은 없다
  {
    const RAISE = 6;
    out.push(['dune', '모래 언덕 (높이 6px, 남쪽 면)', D.dualRow({
      rough: 3, seed: 133, raise: RAISE,
      pixel(c) {
        if (c.d < 0) return c.d > -2 && c.shape.dist(c.x + 0.5, c.y - 1.5) >= 0 ? withAlpha(PAL.shadow, 55) : null; // 남쪽 면 아래 그늘
        if (c.top < 0) { const t = Math.min(1, -c.top / RAISE); return t < 0.35 ? PAL.sand[2] : t < 0.75 ? PAL.sand[1] : PAL.sand[0]; } // 남쪽 면
        if (c.top < 1.2) return PAL.sand[5]; // 능선 빛
        if (c.d < 1.5) return PAL.sand[3]; // 북·동·서쪽 부드러운 가장자리
        return hash(c.u, c.v, 134) < 0.03 ? PAL.sand[5] : PAL.sand[4];
      },
      details: (img, s, i, vr, k) => {
        const r = rng(3800 + k); // 윗면의 바람 무늬
        for (let n = 0; n < 2; n++) {
          const x0 = 3 + Math.floor(r() * 16), y0 = 4 + Math.floor(r() * 20), len = 7 + Math.floor(r() * 7);
          for (let j = 0; j < len; j++) {
            const x = x0 + j, y = y0 + Math.round(Math.sin(j * 0.6 + n) * 0.8);
            if (x >= T || s.dist(x + 0.5, y + 0.5 + RAISE) < 2.5 || s.dist(x + 0.5, y + 0.5) < 2.5) continue;
            img.set(x, y, PAL.sand[3]);
          }
        }
      },
    })]);
  }
  {
    // 숲 밖 물 (맵 데이터 water: 튜토리얼 시작 칸을 둘러싼 강). 숲 호수(lake_shore.png)와 같은 색과 돌 물가 [임시]
    const hex = L.hex; const W = { water: hex('#3db8e0'), deep: hex('#2f9fcc'), light: hex('#7fd3ef'), foam: hex('#ebebd6'), stone: hex('#b8ada3'), joint: hex('#7a7a66'), line: hex('#293d47') };
    out.push(['water', '물 (숲 밖, 맵 데이터 water). 돌 물가 [임시]', D.dualRow({
      rough: 3, seed: 141,
      pixel(c) {
        if (c.d < 0) return c.d > -1.5 ? withAlpha(PAL.shadow, 60) : null; // 물가 바깥 그늘
        if (c.d < 1) return W.line;
        if (c.d < 4) {
          // 돌 물가: 5x3 돌, 줄마다 비킴
          const row = Math.floor(c.v / 3), col = Math.floor((c.u + (row % 2) * 2) / 5);
          if (c.v % 3 === 2 || (c.u + (row % 2) * 2) % 5 === 4) return W.joint;
          return hash(col, row, 142) < 0.25 ? W.joint : W.stone;
        }
        if (c.d < 5) return W.line;
        if (c.d < 7) return W.deep;
        return W.water;
      },
      details: (img, s, i, vr, k) => {
        const r = rng(3900 + k); // 잔물결 (변형마다 다른 자리)
        for (let n = 0; n < 3; n++) {
          const x0 = 2 + Math.floor(r() * 24), y0 = 2 + Math.floor(r() * 27), len = 3 + Math.floor(r() * 3);
          for (let j = 0; j < len; j++) if (s.dist(x0 + j + 0.5, y0 + 0.5) > 8) img.set(x0 + j, y0, j === 0 || j === len - 1 ? W.light : W.foam);
        }
      },
    })]);
  }
  // 샛길 줄 셋 (trail.js)
  out.push(...require('./trail').rows());
  // 던전 물웅덩이 (dungeon.js)
  out.push(...require('./dungeon').edgeRows());
  return out;
}

// ---------- 칸 땅 (보통 격자, 무늬는 가장자리 1px 안쪽에만) ----------
function groundRows() {
  const r1 = (r) => 2 + Math.floor(r() * 26);
  const defs = [
    ['capital', '수도 마른 풀', tex.dry, (img, k, r) => {
      patches(img, null, k, 4000, DRY_PATCH);
      for (let i = 0; i < 2 + (k % 3); i++) D.tuft(img, r1(r), r1(r), capitalTuft, r);
      if (k % 4 === 1) D.pebble(img, r1(r), r1(r), dirtPebble, false);
    }],
    ['capital_worn', '수도 마른 풀 (짓밟히고 흙이 비침, 북쪽·전쟁터 둘레)', tex.dry, (img, k, r) => {
      patches(img, null, k, 4100, [[PAL.dryDirt[3], 2, 2, 5], [PAL.dry[2], 1, 3, 5]]);
      D.tuft(img, r1(r), r1(r), capitalTuft, r);
      if (k % 2) D.pebble(img, r1(r), r1(r), stonePebble, r() < 0.5);
    }],
    ['hell', '헬그림 메마른 붉은 땅', tex.red, (img, k, r) => {
      patches(img, null, k, 4200, RED_PATCH);
      for (let i = 0; i < 1 + (k % 2); i++) D.pebble(img, r1(r), r1(r), redPebble, r() < 0.4);
    }],
    ['hell_cracked', '헬그림 갈라진 붉은 땅', tex.red, (img, k, r) => {
      patches(img, null, k, 4300, [[PAL.red[2], 1, 3, 5]]);
      for (let i = 0; i < 2; i++) D.crack(img, 3 + Math.floor(r() * 18), 4 + Math.floor(r() * 22), 6 + Math.floor(r() * 5), PAL.red[1], PAL.red[5], r);
      if (k % 3 === 0) D.pebble(img, r1(r), r1(r), redPebble, true);
    }],
    ['sand', '모래 (헬그림 사막 칸 바탕)', tex.sand, (img, k) => { patches(img, null, k, 4400, SAND_PATCH); ripples(img, null, k, 4500, 2 + (k % 2)); }],
    ['forest', '숲 풀 (숲 그림 색, 수도 쪽 섞기용)', tex.forest, (img, k, r) => {
      patches(img, null, k, 4600, [[FOREST.grass[3], 1, 2, 4], [FOREST.grass[1], 1, 2, 4]]);
      for (let i = 0; i < 2 + (k % 2); i++) D.tuft(img, r1(r), r1(r), forestTuft, r);
    }],
  ];
  return defs.map(([id, name, fill, deco], row) => {
    const tiles = [];
    for (let k = 0; k < 8; k++) {
      const img = new Img(T, T);
      for (let y = 0; y < T; y++) for (let x = 0; x < T; x++) img.set(x, y, fill(x, y));
      deco(img, k, rng(5000 + row * 100 + k));
      tiles.push(img);
    }
    return [id, name, tiles];
  });
}

function build() {
  const g = groundRows().concat(require('./dungeon').groundRows());
  const gs = new Sheet(8, g.length);
  g.forEach(([, , tiles], row) => tiles.forEach((t, col) => gs.put(col, row, t.px)));
  gs.save('ground.png');
  const e = rows();
  const es = new Sheet(20, e.length);
  e.forEach(([, , tiles], row) => tiles.forEach((t, col) => es.put(col, row, t.px)));
  es.save('edges.png');
  return {
    'ground.png': { tile: 32, columns: 8, kind: 'variants', rows: g.map(([id, name]) => ({ id, name })) },
    'edges.png': { tile: 32, columns: 20, kind: 'dual_grid', rows: e.map(([id, name]) => ({ id, name })) },
  };
}

module.exports = { build, tex, stoneAt };
if (require.main === module) build();
