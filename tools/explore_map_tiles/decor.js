// ④ 장식과 움직이는 그림: decor.png (나무, 전쟁 흔적, 뼈, 덤불 등 한 장짜리), anim.png (호수 물결, 수정 빛, 불씨, 깃발 펄럭임)
// 배치는 assets/tiles/explore/README.md와 tiles.json. 모양과 색은 모두 [임시]. 빛은 왼쪽 위, 그림자는 오른쪽 아래.
'use strict';
const L = require('./lib');
const { PAL, FOREST, hash, rng, dither, withAlpha, hex, Img, Sheet } = L;

const SH = withAlpha(PAL.shadow, 100);
const W = PAL.wood, M = PAL.metal, BN = PAL.bone, BK = PAL.black;

// 굵기가 있는 선 (가지): 왼쪽 위는 밝게
function stroke(img, x0, y0, x1, y1, thick, dark, light) {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2));
  for (let i = 0; i <= n; i++) {
    const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, th = thick * (1 - t * 0.5);
    for (let dy = -th / 2; dy <= th / 2; dy += 0.5) for (let dx = -th / 2; dx <= th / 2; dx += 0.5) img.set(Math.floor(x + dx), Math.floor(y + dy), dx < 0 && light ? light : dark);
  }
}
function branch(img, x, y, ang, len, thick, depth, r, cols, tips) {
  const x1 = x + Math.cos(ang) * len, y1 = y + Math.sin(ang) * len;
  stroke(img, x, y, x1, y1, thick, cols[0], cols[1]);
  if (depth <= 0 || len < 2.5) { tips.push([x1, y1]); return; }
  const k = 2 + (r() < 0.35 ? 1 : 0);
  for (let i = 0; i < k; i++) branch(img, x1, y1, ang + (r() - 0.5) * 1.5, len * (0.55 + r() * 0.2), Math.max(1, thick * 0.65), depth - 1, r, cols, tips);
}

// 줄기와 옆으로 벌어진 가지 (가지마다 잔가지 둘). tips에 가지 끝을 모은다
function crown(img, r, trunkTop, cols, spread, tips) {
  const [tx, ty] = trunkTop, mains = 3 + (r() < 0.5 ? 1 : 0);
  for (let i = 0; i < mains; i++) {
    const side = i % 2 ? 1 : -1, ang = -Math.PI / 2 + side * (0.35 + r() * spread) + (i === mains - 1 ? 0 : 0);
    const len = 5 + r() * 4, x1 = tx + Math.cos(ang) * len, y1 = ty - i * 1.2 + Math.sin(ang) * len;
    stroke(img, tx, ty - i * 1.2, x1, y1, 1.6, cols[0], cols[1]);
    for (let j = 0; j < 2; j++) {
      const a2 = ang + (j ? 0.55 : -0.55) * (0.6 + r() * 0.6), l2 = 2.5 + r() * 3;
      const x2 = x1 + Math.cos(a2) * l2, y2 = y1 + Math.sin(a2) * l2;
      stroke(img, x1, y1, x2, y2, 1, cols[0], null); tips.push([x2, y2]);
    }
    tips.push([x1, y1]);
  }
}
// 수도의 성긴 마른 나무: 조금 굽은 줄기, 옆으로 벌어진 앙상한 가지, 누렇게 마른 잎 덩이 몇 개
function dryTree(seed) {
  const img = new Img(26, 30), r = rng(seed), tips = [];
  img.ellipse(14.5, 28, 7, 2, SH);
  const lean = (r() - 0.5) * 3;
  stroke(img, 13, 29, 13 + lean, 16, 3, W[1], W[3]);
  crown(img, r, [13 + lean, 17], [W[1], W[3]], 0.8, tips);
  for (const [x, y] of tips) if (r() < 0.42) {
    const rx = 1.6 + r() * 1.4; // 잎 덩이 (마른 올리브): 아래 어둡고 왼쪽 위 밝음
    img.ellipse(x + 0.5, y + 0.8, rx, rx * 0.75, PAL.dry[2]);
    img.ellipse(x - 0.2, y - 0.1, rx * 0.75, rx * 0.55, PAL.dry[3]);
    img.set(Math.floor(x - 1), Math.floor(y - 1), PAL.dry[5]);
  }
  img.outline(PAL.outline.capital);
  return img;
}
// 헬그림의 죽은 검은 나무: 비틀린 검은 줄기, 갈퀴처럼 벌어진 가지, 잎 없음
function deadTree(seed) {
  const img = new Img(26, 30), r = rng(seed), tips = [];
  img.ellipse(14.5, 28, 7, 2, SH);
  stroke(img, 13, 29, 12, 22, 3.4, BK[1], BK[3]); stroke(img, 12, 22, 14, 15, 2.6, BK[1], BK[3]);
  crown(img, r, [14, 16], [BK[1], BK[3]], 1.0, tips);
  for (const [x, y] of tips) if (r() < 0.25) img.set(Math.floor(x), Math.floor(y), PAL.river[2]); // 가지 끝 붉은 기운 [임시]
  img.outline(PAL.outline.hell);
  return img;
}
function swordStuck() {
  const img = new Img(9, 16);
  img.ellipse(5.5, 14.5, 3.5, 1.2, SH);
  for (let y = 5; y < 15; y++) { img.set(4, y, M[3]); img.set(5, y, M[1]); } // 칼날 (왼쪽 밝음)
  img.set(4, 5, M[4]);
  img.rect(1, 4, 7, 1, M[2]); img.set(1, 4, M[3]); // 날밑
  img.rect(4, 1, 2, 3, W[2]); img.set(4, 1, W[3]); // 손잡이
  img.rect(4, 0, 2, 1, M[3]); // 머리
  img.rect(3, 14, 4, 1, PAL.dryDirt[1]); // 박힌 흙
  img.outline(PAL.outline.capital);
  return img;
}
function brokenSpear() {
  const img = new Img(16, 8);
  img.line(2, 6, 13, 2, W[1]); img.line(2, 5, 13, 1, W[3]); // 자루 (눕혀진 것)
  img.set(1, 6, W[2]); img.set(1, 7, W[1]); img.set(2, 7, W[3]); // 부러진 끝 가시
  img.set(14, 1, M[3]); img.set(15, 0, M[4]); img.set(14, 2, M[1]); img.set(13, 0, M[2]); // 창날
  for (let x = 3; x < 14; x++) img.set(x, Math.round(6 - (x - 2) * 0.36) + 1, SH);
  img.outline(PAL.outline.capital);
  return img;
}
function crackedShield() {
  const img = new Img(13, 11);
  img.ellipse(7.5, 6.5, 5.5, 4.2, SH);
  img.ellipse(6, 5, 5.5, 4.2, M[1]); // 쇠 테
  img.ellipse(6, 5, 4.4, 3.2, W[2]); img.ellipse(5.3, 4.3, 3, 2, W[3]); // 나무 판 (왼쪽 위 밝음)
  img.rect(5, 4, 2, 2, M[3]); img.set(5, 4, M[4]); // 가운데 쇠 뭉치
  img.line(7, 2, 9, 5, W[0]); img.line(9, 5, 8, 8, W[0]); // 깨진 금
  img.set(10, 6, null); img.px[6 * img.w + 10] = null; img.px[7 * img.w + 10] = null; // 떨어져 나간 귀퉁이
  img.outline(PAL.outline.capital);
  return img;
}
function tornBanner(frame) {
  // 기울어 꽂힌 깃대와 찢긴 붉은 깃발. frame 0~2: 펄럭임
  const img = new Img(12, 20), B = PAL.banner;
  img.ellipse(5, 19, 3, 1, SH);
  img.line(3, 19, 5, 1, W[1]); img.line(4, 19, 6, 1, W[3]);
  const wave = [0, 1, 0][frame], drop = [0, 0, 1][frame];
  for (let y = 0; y < 8; y++) for (let x = 0; x < 6; x++) {
    const xx = 6 + x, yy = 2 + y + Math.round(Math.sin((x + frame * 2) * 0.9) * 0.6) + (x > 3 ? drop : 0);
    if (y + x * 0.6 > 9 - wave || (x === 5 && y % 3 === 2) || (y === 7 && x % 2)) continue; // 찢긴 끝
    img.set(xx, yy, y === 0 ? B[3] : x < 2 ? B[2] : (x + y + frame) % 4 === 0 ? B[1] : B[2]);
  }
  img.outline(PAL.outline.capital);
  return img;
}
function arrowsStuck() {
  const img = new Img(10, 8);
  for (const [x, y, dx] of [[2, 1, 1], [6, 0, -1], [8, 2, 0]]) {
    img.ellipse(x + 1.5, y + 6.5, 1.5, 0.7, SH);
    for (let i = 0; i < 6; i++) img.set(x + Math.round(i * dx * 0.3), y + i, W[3]);
    img.set(x, y, PAL.bone[3]); img.set(x - 1, y, PAL.banner[2]); // 깃
  }
  return img;
}
function helmet() {
  const img = new Img(9, 7);
  img.ellipse(5, 5.5, 4, 1.4, SH);
  img.ellipse(4, 3.5, 3.6, 3, M[1]); img.ellipse(3.5, 3, 2.4, 2, M[2]); img.set(2, 2, M[4]); img.rect(1, 5, 7, 1, M[0]);
  img.outline(PAL.outline.capital);
  return img;
}
function bones(hell) {
  const img = new Img(10, 6);
  img.line(1, 1, 8, 4, BN[1]); img.line(1, 4, 8, 1, BN[2]);
  for (const [x, y] of [[1, 1], [8, 4], [1, 4], [8, 1]]) { img.set(x - 1, y, BN[3]); img.set(x, y - 1 < 0 ? 0 : y - 1, BN[3]); }
  img.outline(hell ? PAL.outline.hell : PAL.outline.capital);
  return img;
}
function skull(hell) {
  const img = new Img(8, 7);
  img.ellipse(5, 6, 3, 1, SH);
  img.ellipse(3.5, 3, 3, 2.6, BN[2]); img.ellipse(3, 2.5, 2, 1.6, BN[3]);
  img.set(2, 3, BK[0]); img.set(4, 3, BK[0]); img.rect(2, 5, 3, 1, BN[1]); img.set(3, 5, BK[1]);
  img.outline(hell ? PAL.outline.hell : PAL.outline.capital);
  return img;
}
function dryClump() {
  const img = new Img(9, 7);
  for (let i = 0; i < 6; i++) { const x = 1 + i * 1.3, h = 3 + (i % 3); for (let y = 0; y < h; y++) img.set(Math.round(x + (y > 1 ? (i - 2.5) * 0.25 * y : 0)), 6 - y, y === h - 1 ? PAL.dry[5] : y > 0 ? PAL.dry[4] : PAL.dry[2]); }
  img.rect(1, 6, 7, 1, PAL.dry[1]);
  return img;
}
function thornBush() {
  const img = new Img(11, 8), r = rng(611), tips = [];
  img.ellipse(6, 7, 4.5, 1.2, SH);
  for (let i = 0; i < 5; i++) branch(img, 5, 7, -Math.PI / 2 + (i - 2) * 0.45, 3 + r() * 1.5, 1, 1, r, [BK[2], BK[4]], tips);
  for (const [x, y] of tips) if (r() < 0.4) img.set(Math.floor(x), Math.floor(y), PAL.river[3]); // 붉은 가시 끝 [임시]
  return img;
}
function burntStump() {
  const img = new Img(9, 8);
  img.ellipse(5.5, 6.5, 4, 1.4, SH);
  img.rect(1, 2, 7, 4, W[0]); img.ellipse(4.5, 2, 3.5, 1.6, PAL.ash[1]); img.ellipse(4.5, 2, 2, 0.8, PAL.ash[3]);
  img.set(2, 4, PAL.soot); img.set(6, 3, PAL.ember[1]); img.rect(0, 5, 2, 1, W[0]); img.rect(7, 5, 2, 1, W[0]);
  img.outline(PAL.outline.capital);
  return img;
}
function rubble() {
  const img = new Img(11, 7), S = PAL.stone;
  img.ellipse(6.5, 5.5, 5, 1.6, SH);
  for (const [x, y, big] of [[1, 2, true], [5, 1, false], [6, 3, true], [3, 4, false]]) {
    if (big) { img.rect(x, y, 3, 2, S[4]); img.set(x, y, S[5]); img.rect(x, y + 2, 3, 1, S[2]); } else { img.rect(x, y, 2, 1, S[4]); img.rect(x, y + 1, 2, 1, S[2]); }
  }
  img.outline(PAL.outline.capital);
  return img;
}

// ---------- 움직이는 그림 ----------
// 호수 물결 (숲 호수의 둘레가 모두 물인 칸에 덮는다): 32x32 투명 바탕에 밝은 물결 줄, 4장
function lakeRipple(frame) {
  const img = new Img(32, 32), light = hex('5ce0ff'), pale = hex('9cf0ff');
  const lines = [[4, 7, 7], [17, 13, 6], [8, 21, 8], [21, 26, 5]];
  for (const [x0, y, len] of lines) {
    const ph = (frame + x0) % 4, grow = [0, 1, 2, 1][ph];
    const xs = x0 + ((frame * 2) % 4) - 2;
    for (let i = -grow; i < len + grow; i++) { const x = (((xs + i) % 32) + 32) % 32; img.set(x, y, i === 0 ? pale : light); }
    if (ph === 2) img.set(((xs + len + 2) % 32 + 32) % 32, y + 1, light);
  }
  return img;
}
// 수정 빛 (수정·마법 탑 꼭대기 둘레에 더하기 섞기로 얹는다): 24x24 보랏빛 둥근 빛, 숨쉬듯 4장
function crystalGlow(frame) {
  const img = new Img(24, 24), a = [0.35, 0.55, 0.75, 0.55][frame];
  for (let y = 0; y < 24; y++) for (let x = 0; x < 24; x++) {
    const d = Math.hypot(x + 0.5 - 12, y + 0.5 - 12) / 12; if (d >= 1) continue;
    const v = (1 - d) ** 1.6 * a;
    if (v < 0.04 || dither(x, y) > v * 3) continue;
    img.set(x, y, withAlpha(PAL.crystal[d < 0.35 ? 3 : 2], Math.round(Math.min(1, v * 1.6) * 255)));
  }
  return img;
}
// 불씨 (불탄 땅에 드문드문): 5x6, 4장 (깜빡이며 작은 불꽃이 오른다)
function ember(frame) {
  const img = new Img(5, 6), E = PAL.ember;
  img.set(2, 5, E[frame % 2 ? 2 : 1]); img.set(1, 5, E[0]); img.set(3, 5, E[1]);
  if (frame !== 3) img.set(2, 4, E[frame === 1 ? 3 : 2]);
  if (frame === 1) img.set(2, 3, E[4]);
  if (frame === 2) img.set(3, 2, E[3]);
  return img;
}
// 마법 건물 창 빛 (창 자리에 더하기 섞기로): 4x6, 4장 [임시]
function windowGlow(frame) {
  const img = new Img(4, 6), a = [90, 150, 210, 150][frame];
  img.rect(1, 1, 2, 4, withAlpha(PAL.crystal[3], a)); img.rect(0, 2, 4, 2, withAlpha(PAL.crystal[2], a * 0.5));
  return img;
}

function pack(name, list) {
  const pad = 2, w = list.reduce((s, [, im]) => s + im.w + pad, 0), h = Math.max(...list.map(([, im]) => im.h));
  const sheet = new Sheet(1, 1, w, h), rects = {}; let x = 0;
  for (const [id, im] of list) { sheet.blit(x, h - im.h, im); rects[id] = [x, h - im.h, im.w, im.h]; x += im.w + pad; }
  sheet.save(name);
  return rects;
}

function build() {
  const decor = [
    ['tree_dry_a', dryTree(401)], ['tree_dry_b', dryTree(409)], ['tree_dry_c', dryTree(415)],
    ['tree_dead_a', deadTree(421)], ['tree_dead_b', deadTree(433)],
    ['sword_stuck', swordStuck()], ['spear_broken', brokenSpear()], ['shield_cracked', crackedShield()], ['banner_torn', tornBanner(0)],
    ['arrows_stuck', arrowsStuck()], ['helmet', helmet()], ['rubble', rubble()], ['burnt_stump', burntStump()],
    ['bones_capital', bones(false)], ['skull_capital', skull(false)], ['bones_hell', bones(true)], ['skull_hell', skull(true)],
    ['dry_clump', dryClump()], ['thorn_bush', thornBush()],
    ...require('./dungeon').decor(),
  ];
  const drects = pack('decor.png', decor);
  const anims = [
    ['lake_ripple', 4, 4, (f) => lakeRipple(f)], ['crystal_glow', 4, 5, (f) => crystalGlow(f)],
    ['ember', 4, 8, (f) => ember(f)], ['window_glow', 4, 4, (f) => windowGlow(f)], ['banner_torn', 3, 5, (f) => tornBanner(f)],
  ];
  // anim.png: 한 줄에 하나, 프레임을 가로로
  const fw = (a) => a[3](0).w, fh = (a) => a[3](0).h;
  const AW = Math.max(...anims.map((a) => fw(a) * a[1])), AH = anims.reduce((s, a) => s + fh(a), 0);
  const as = new Sheet(1, 1, AW, AH), arects = {}; let y = 0;
  for (const a of anims) { for (let f = 0; f < a[1]; f++) as.blit(f * fw(a), y, a[3](f)); arects[a[0]] = { frame: [0, y, fw(a), fh(a)], frames: a[1], fps: a[2] }; y += fh(a); }
  as.save('anim.png');
  return {
    'decor.png': { kind: 'rects', origin: 'bottom_center', rects: drects },
    'anim.png': { kind: 'frames', note: 'frame = 첫 장 [x, y, w, h]. n번째 장은 x + n * w', anims: arects },
  };
}

module.exports = { build };
if (require.main === module) build();
