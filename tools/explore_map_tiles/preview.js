// 확인용: 실제 맵 지형(data/explore/prologue_terrain.png)의 한 구역을 이 도구의 타일로 그려 본다.
//   node tools/explore_map_tiles/preview.js <출력.png> <x> <y> [가로칸=20] [세로칸=12] [배율=2]
// 칠하는 순서와 고르는 규칙은 README.md "그리는 순서"와 같다 (탐색 맵 세션이 explore_map.gd에 옮길 때의 본보기).
// 그리기 코드가 아니라 그림 확인용이다: 안개, 맵 물건, 성채는 그리지 않는다.
'use strict';
const fs = require('fs');
const path = require('path');
const { readPng, writePng } = require('./png');
const { hash } = require('./lib');

const ROOT = path.join(__dirname, '..', '..');
const DIR = path.join(ROOT, 'assets', 'tiles', 'explore');
const LAYOUT = JSON.parse(fs.readFileSync(path.join(DIR, 'tiles.json'), 'utf8'));
const sheets = {};
const sheet = (name) => sheets[name] || (sheets[name] = readPng(path.join(DIR, name)));
const T = 32;

// 지형 (ExploreMapData.Terrain 순서)과 지형 그림의 색
const TERRAIN = ['GROUND', 'FOREST', 'LAKE', 'ROCK', 'CAVE', 'ROAD', 'PAVED', 'RUIN', 'WALL_RUIN', 'SCORCHED', 'DEBRIS', 'SAND', 'DUNE', 'RED_RIVER', 'BRIDGE', 'MAGIC'];
const COLORS = ['106,158,74', '46,107,46', '58,111,176', '122,122,122', '42,42,42', '160,124,76', '176,170,154', '110,90,72', '154,154,166', '64,56,48', '140,108,92', '224,200,144', '200,168,104', '160,30,30', '192,128,64', '122,42,160'];
const map = readPng(path.join(ROOT, 'data', 'explore', 'prologue_terrain.png'));
const terrainAt = (x, y) => {
  x = Math.max(0, Math.min(map.w - 1, x)); y = Math.max(0, Math.min(map.h - 1, y));
  const i = (y * map.w + x) * 4, k = COLORS.indexOf(`${map.data[i]},${map.data[i + 1]},${map.data[i + 2]}`);
  return TERRAIN[k < 0 ? 0 : k];
};
// 지역 (ExploreMapData.region_at): 0 헬그림, 1 잃어버린 수도, 2 메르카나의 숲
const wobble = (x) => 5 + Math.floor(3 * Math.sin(x * 0.13) + 2 * Math.sin(x * 0.31 + 1) + 0.5);
const regionAt = (x, y) => Math.max(0, Math.min(2, Math.floor((y + wobble(x)) / 150)));

function rowOf(file, id) {
  const r = LAYOUT[file].rows.findIndex((row) => row.id === id);
  if (r < 0) throw new Error(`${file}에 ${id} 줄이 없다`);
  return r;
}

// ---------- 그리기 ----------
function makeCanvas(w, h) { return { w, h, data: new Uint8Array(w * h * 4) }; }
function blit(dst, src, sx, sy, sw, sh, dx, dy) {
  for (let y = 0; y < sh; y++) for (let x = 0; x < sw; x++) {
    const X = dx + x, Y = dy + y; if (X < 0 || Y < 0 || X >= dst.w || Y >= dst.h) continue;
    const i = ((sy + y) * src.w + sx + x) * 4, a = src.data[i + 3] / 255; if (!a) continue;
    const j = (Y * dst.w + X) * 4;
    for (let c = 0; c < 3; c++) dst.data[j + c] = Math.round(src.data[i + c] * a + dst.data[j + c] * (1 - a));
    dst.data[j + 3] = 255;
  }
}

// 이중 격자 층: 칸 (x, y)~(x+1, y+1) 네 칸 가운데의 타일. has(x, y): 그 칸이 이 층인지. row(x, y): 시트 줄
function dualLayer(c, x0, y0, w, h, file, has, row) {
  const s = sheet(file), cols = LAYOUT[file].columns, V = LAYOUT[file].variants || 0;
  for (let y = y0 - 1; y < y0 + h; y++) for (let x = x0 - 1; x < x0 + w; x++) {
    const cells = [[x, y], [x + 1, y], [x, y + 1], [x + 1, y + 1]];
    let index = 0; cells.forEach(([cx, cy], k) => { if (has(cx, cy)) index |= 1 << k; });
    if (!index) continue;
    const first = cells.find(([cx, cy]) => has(cx, cy));
    const r = row(first[0], first[1]);
    let col = index;
    if (V) col = index + 16 * Math.floor(hash(x, y, 92) * V); // 번호마다 변형 (blocked.png)
    else if (index === 15) { const v = Math.floor(hash(x, y, 91) * (cols - 15)); col = v === 0 ? 15 : 15 + v; }
    blit(c, s, col * T, r * T, T, T, (x - x0) * T + T / 2, (y - y0) * T + T / 2);
  }
}

function render(x0, y0, w, h) {
  const c = makeCanvas(w * T, h * T);
  const G = 'ground.png', E = 'edges.png';
  // 1) 칸 땅: 지역마다 (헬그림 북쪽 사막 칸은 모래, 나머지는 지역 땅)
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    const reg = regionAt(x, y), t = terrainAt(x, y), hv = hash(x, y, 3);
    const id = reg === 2 ? 'forest' : reg === 1 ? (hv < 0.25 ? 'capital_worn' : 'capital') : (hv < 0.2 ? 'hell_cracked' : 'hell');
    blit(c, sheet(G), Math.floor(hash(x, y, 4) * 8) * T, rowOf(G, id) * T, T, T, (x - x0) * T, (y - y0) * T);
  }
  // 2) 지역 섞기 (경계 몇 칸에 걸쳐 거칠게)
  dualLayer(c, x0, y0, w, h, E, (x, y) => regionAt(x, y) <= 1, () => rowOf(E, 'blend_capital_on_forest'));
  dualLayer(c, x0, y0, w, h, E, (x, y) => regionAt(x, y) === 0, () => rowOf(E, 'blend_hell_on_capital'));
  // 3) 땅 위 층: 아래 → 위
  const is = (...names) => (x, y) => names.includes(terrainAt(x, y));
  dualLayer(c, x0, y0, w, h, E, is('SAND', 'DUNE'), () => rowOf(E, 'sand'));
  dualLayer(c, x0, y0, w, h, E, is('DEBRIS'), () => rowOf(E, 'debris_ground'));
  dualLayer(c, x0, y0, w, h, E, is('SCORCHED'), () => rowOf(E, 'scorched'));
  dualLayer(c, x0, y0, w, h, E, is('ROAD'), (x, y) => rowOf(E, regionAt(x, y) === 2 ? 'road_forest' : 'road_capital'));
  dualLayer(c, x0, y0, w, h, E, is('PAVED', 'MAGIC'), (x, y) => rowOf(E, regionAt(x, y) === 0 ? 'paved_hell' : 'paved_capital'));
  dualLayer(c, x0, y0, w, h, E, is('DUNE'), () => rowOf(E, 'dune'));
  // 3-1) 붉은 강 (다리 칸 밑에도 물이 흐른다). 흐름 방향: 그 층 첫 칸의 왼쪽이나 오른쪽이 강이면 동서, 아니면 남북
  const RV = 'river.png', water = (x, y) => ['RED_RIVER', 'BRIDGE'].includes(terrainAt(x, y));
  const frame = Number(process.env.FRAME || 0);
  dualLayer(c, x0, y0, w, h, RV, water, (x, y) => (water(x - 1, y) && water(x + 1, y)) || !(water(x, y - 1) && water(x, y + 1)) ? frame : 4 + frame);
  // 3-2) 다리 칸
  const BR = sheet('bridge.png');
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
    if (terrainAt(x, y) !== 'BRIDGE') continue;
    const br = (dx, dy) => terrainAt(x + dx, y + dy) === 'BRIDGE';
    // 방향은 이어진 다리 칸 전체로 정한다: 같은 세로 줄의 다리 칸 중 하나라도 좌우가 강이면 세로 다리
    const riverSide = (cx, cy) => terrainAt(cx - 1, cy) === 'RED_RIVER' || terrainAt(cx + 1, cy) === 'RED_RIVER';
    let vertical = false;
    for (let k = y; terrainAt(x, k) === 'BRIDGE' && !vertical; k--) vertical = riverSide(x, k);
    for (let k = y + 1; terrainAt(x, k) === 'BRIDGE' && !vertical; k++) vertical = riverSide(x, k);
    const side = (a, b) => a && b ? 1 : a ? 2 : b ? 0 : 3; // 가운데, 끝(뒤쪽 이웃만), 시작(앞쪽 이웃만), 한 칸
    const col = vertical ? (!br(0, -1) ? 0 : !br(0, 1) ? 8 : 4) + side(br(-1, 0), br(1, 0)) : (!br(-1, 0) ? 0 : !br(1, 0) ? 8 : 4) + side(br(0, -1), br(0, 1));
    blit(c, BR, col * T, (vertical ? 0 : 1) * T, T, T, (x - x0) * T, (y - y0) * T);
  }
  // 4) 막힌 지형 (낮은 것부터): 무너진 집 → 무너진 성벽 → 바위(동굴 포함) → 마법 건물
  const B = 'blocked.png', reg = ['hell', 'capital', 'forest'];
  dualLayer(c, x0, y0, w, h, B, is('RUIN'), () => rowOf(B, 'ruin'));
  dualLayer(c, x0, y0, w, h, B, is('WALL_RUIN'), () => rowOf(B, 'wall_ruin'));
  dualLayer(c, x0, y0, w, h, B, is('ROCK', 'CAVE'), (x, y) => rowOf(B, 'rock_' + reg[regionAt(x, y)]));
  dualLayer(c, x0, y0, w, h, B, is('MAGIC'), () => rowOf(B, 'magic'));
  // 5) 물체 (위 줄부터): 동굴 입구, 마법 탑(2x2 마법 건물의 가운데), 수정
  const O = sheet('objects.png'), R = LAYOUT['objects.png'].rects;
  const put = (id, fx, fy) => { const [rx, ry, rw, rh] = R[id]; blit(c, O, rx, ry, rw, rh, Math.round(fx - Math.floor(rw / 2)), Math.round(fy - rh)); };
  for (let y = y0 - 2; y < y0 + h + 2; y++) for (let x = x0 - 2; x < x0 + w + 2; x++) {
    const px = (x - x0) * T, py = (y - y0) * T, t = terrainAt(x, y);
    if (t === 'CAVE') put('cave_' + reg[regionAt(x, y)], px + 16, py + 32);
    // 바위 덩이 안쪽(둘레 8칸이 모두 바위)에 드문드문 큰 돌
    if (t === 'ROCK' && [-1, 0, 1].every((dy) => [-1, 0, 1].every((dx) => ['ROCK', 'CAVE'].includes(terrainAt(x + dx, y + dy)))) && hash(x, y, 95) < 0.45)
      put('boulder_' + reg[regionAt(x, y)] + (hash(x, y, 96) < 0.5 ? '_a' : '_b'), px + 8 + Math.floor(hash(x, y, 97) * 16), py + 18 + Math.floor(hash(x, y, 98) * 10));
    if (t === 'MAGIC') {
      const right = terrainAt(x + 1, y) === 'MAGIC', down = terrainAt(x, y + 1) === 'MAGIC', left = terrainAt(x - 1, y) === 'MAGIC', up = terrainAt(x, y - 1) === 'MAGIC';
      const corner = right && down && !left && !up;
      const small = corner && terrainAt(x + 2, y) !== 'MAGIC' && terrainAt(x, y + 2) !== 'MAGIC';
      if (small) put('magic_tower', px + 32, py + 32 + 6);
      else if (left && right && up && down && hash(x, y, 93) < 0.12) put(hash(x, y, 94) < 0.5 ? 'crystal_big' : 'crystal_small', px + 16, py + 20);
    }
  }
  // 6) 장식 (decor.png, 위 줄부터): 나무(수도·헬그림의 FOREST), 전쟁 흔적(DEBRIS), 탄 그루터기(SCORCHED), 뼈·덤불·마른 풀 (드문드문)
  const DC = sheet('decor.png'), DR = LAYOUT['decor.png'].rects;
  const dput = (id, fx, fy) => { const [rx, ry, rw, rh] = DR[id]; blit(c, DC, rx, ry, rw, rh, Math.round(fx - Math.floor(rw / 2)), Math.round(fy - rh)); };
  const pickOf = (list, x, y, s) => list[Math.floor(hash(x, y, s) * list.length)];
  for (let y = y0 - 1; y < y0 + h + 1; y++) for (let x = x0 - 1; x < x0 + w + 1; x++) {
    const px = (x - x0) * T, py = (y - y0) * T, t = terrainAt(x, y), rg = regionAt(x, y), hv = hash(x, y, 101);
    const jx = Math.floor(hash(x, y, 102) * 10), jy = Math.floor(hash(x, y, 103) * 6);
    if (t === 'FOREST' && rg !== 2) {
      const trees = rg === 1 ? ['tree_dry_a', 'tree_dry_b', 'tree_dry_c'] : ['tree_dead_a', 'tree_dead_b'];
      dput(pickOf(trees, x, y, 104), px + 9 + jx, py + 18); if (hv < 0.6) dput(pickOf(trees, x, y, 105), px + 18 + (jx >> 1), py + 31);
    } else if (t === 'DEBRIS') {
      const items = ['sword_stuck', 'spear_broken', 'shield_cracked', 'banner_torn', 'arrows_stuck', 'helmet', 'rubble', rg === 0 ? 'skull_hell' : 'skull_capital'];
      dput(pickOf(items, x, y, 106), px + 10 + jx, py + 16 + jy); if (hv < 0.5) dput(pickOf(items, x, y, 107), px + 20 + (jx >> 1), py + 28);
    } else if (t === 'SCORCHED' && hv < 0.12) dput('burnt_stump', px + 10 + jx, py + 18 + jy);
    else if (t === 'SAND' && hv < 0.03) dput(hv < 0.015 ? 'bones_hell' : 'skull_hell', px + 10 + jx, py + 18 + jy);
    else if (t === 'GROUND' && rg === 0 && hv < 0.05) dput(hv < 0.03 ? 'thorn_bush' : 'bones_hell', px + 10 + jx, py + 18 + jy);
    else if (t === 'GROUND' && rg === 1 && hv < 0.07) dput(hv < 0.05 ? 'dry_clump' : 'rubble', px + 10 + jx, py + 18 + jy);
  }
  return c;
}

function scaled(src, k) {
  const o = makeCanvas(src.w * k, src.h * k);
  for (let y = 0; y < o.h; y++) for (let x = 0; x < o.w; x++) {
    const i = (((y / k) | 0) * src.w + ((x / k) | 0)) * 4, j = (y * o.w + x) * 4;
    o.data[j] = src.data[i]; o.data[j + 1] = src.data[i + 1]; o.data[j + 2] = src.data[i + 2]; o.data[j + 3] = 255;
  }
  return o;
}

if (require.main === module) {
  const [, , out, xs, ys, ws, hs, ks] = process.argv;
  const img = render(Number(xs), Number(ys), Number(ws || 20), Number(hs || 12));
  writePng(out, scaled(img, Number(ks || 2)));
}
module.exports = { render, terrainAt, regionAt, dualLayer, blit, sheet, rowOf, makeCanvas, scaled, LAYOUT };
