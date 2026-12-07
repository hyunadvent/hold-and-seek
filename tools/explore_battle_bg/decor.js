// 땅 장식 (옆에서 본 작은 그림, 아래 가운데 기준): 자국, 무기 잔해, 돌, 뼈. 지역마다 한 장. [임시]
'use strict';
const { Cv, dark, mix, alpha, rng } = require('./common');
const { REGIONS, SHARED } = require('./regions');

function sprites(region) {
  const R = REGIONS[region], S = region === 'hell' ? SHARED.black.slice(1) : R.stone, M = SHARED.metal, Wd = SHARED.wood;
  const bone = region === 'hell' ? SHARED.bone.map((c) => mix(c, [200, 150, 90, 255], 0.25)) : SHARED.bone;
  const groundDark = dark(R.ground[1], 0.35);
  const list = {};
  const add = (name, w, h, paint, outline) => { const s = new Cv(h, w); paint(s); if (outline) s.outline(outline); list[name] = s; };
  // 자국
  add('mark_trample', 20, 5, (s) => s.ellipse(10, 2.5, 9.5, 2.5, (dx, dy, x, y) => ((x + y) % 3 ? alpha(groundDark, 90) : alpha(groundDark, 50))));
  add('mark_scorch', 22, 6, (s) => s.ellipse(11, 3, 10.5, 3, (dx, dy) => alpha(SHARED.ash[0], Math.hypot(dx, dy) < 0.6 ? 170 : 100)));
  add('mark_crack', 15, 3, (s) => { let y = 1; for (let x = 0; x < 15; x++) { if (x % 4 === 3) y = y === 1 ? (x % 8 === 3 ? 0 : 2) : 1; s.set(x, y, alpha(dark(R.ground[0], 0.3), 200)); } });
  add('mark_blood', 12, 4, (s) => s.ellipse(6, 2, 5.5, 2, (dx, dy, x) => (x % 4 === 0 ? SHARED.blood[1] : SHARED.blood[0])));
  // 돌
  const rock = (w, h) => (s) => s.ellipse(w / 2, h, w / 2, h, (dx, dy) => (dy > 0 ? null : dx + dy < -0.6 ? S[3] : dx < 0.3 ? S[2] : S[1]));
  add('stone_a', 8, 5, rock(8, 5), dark(S[0], 0.2));
  add('stone_b', 12, 7, rock(12, 7), dark(S[0], 0.2));
  add('stone_c', 5, 3, rock(5, 3), dark(S[0], 0.2));
  // 뼈
  add('bones', 12, 4, (s) => { for (let x = 2; x < 10; x++) s.set(x, 2, bone[2]); s.set(1, 1, bone[3]); s.set(1, 3, bone[2]); s.set(10, 1, bone[2]); s.set(10, 3, bone[1]); for (let x = 3; x < 8; x++) s.set(x + 1, 3, bone[1]); }, dark(bone[0], 0.3));
  add('skull', 7, 6, (s) => { s.ellipse(3.5, 2.6, 3, 2.6, (dx, dy) => (dx < -0.2 ? bone[3] : bone[2])); s.rect(2, 4, 3, 1, bone[1]); s.set(2, 2, bone[0]); s.set(4, 2, bone[0]); }, dark(bone[0], 0.3));
  // 무기 잔해
  add('sword_stuck', 9, 15, (s) => { for (let y = 4; y < 15; y++) { s.set(4, y, M[3]); s.set(5, y, M[1]); } s.rect(1, 4, 7, 1, Wd[2]); s.rect(4, 0, 2, 4, Wd[1]); s.set(4, 0, M[2]); }, dark(M[0], 0.3));
  add('spear_broken', 20, 6, (s) => { for (let x = 0; x < 15; x++) s.set(x, 4 - Math.floor(x / 6), Wd[x % 5 === 0 ? 1 : 2]); s.set(15, 2, M[3]); s.set(16, 1, M[3]); s.set(17, 1, M[2]); s.set(16, 2, M[1]); }, dark(Wd[0], 0.3));
  add('shield_lying', 14, 5, (s) => s.ellipse(7, 3, 6.5, 2.5, (dx, dy) => (Math.hypot(dx, dy) > 0.75 ? M[1] : dx < -0.2 ? SHARED.banner[2] : SHARED.banner[1])), dark(M[0], 0.3));
  add('arrows_stuck', 10, 8, (s) => { for (const [x0, lean] of [[2, 1], [5, 0], [8, -1]]) for (let k = 0; k < 7; k++) s.set(x0 + Math.round(lean * k / 4), 7 - k, k > 4 ? SHARED.banner[2] : Wd[3]); });
  add('helmet', 9, 6, (s) => { s.ellipse(4.5, 5, 4, 4.5, (dx, dy) => (dy > 0 ? null : dx < -0.3 ? M[3] : M[2])); s.rect(1, 4, 7, 1, M[1]); }, dark(M[0], 0.3));
  // 지역 특유
  if (region === 'forest') {
    add('root', 16, 5, (s) => { for (let x = 0; x < 16; x++) { const y = 4 - Math.round(Math.sin(x / 15 * Math.PI) * 3); s.set(x, y, R.trunk[2]); s.set(x, y + 1, R.trunk[1]); } }, dark(R.trunk[0], 0.2));
    add('leaves', 10, 3, (s) => { const r = rng(5); for (let i = 0; i < 9; i++) s.set(Math.floor(r() * 10), Math.floor(r() * 3), [SHARED.ember[2], SHARED.wood[3], R.ground[3]][i % 3]); });
    add('mushroom', 6, 6, (s) => { s.rect(2, 3, 2, 3, SHARED.bone[3]); s.ellipse(3, 2.5, 3, 2.2, (dx, dy) => (dy > 0.3 ? null : dx < -0.2 ? SHARED.banner[3] : SHARED.banner[2])); s.set(2, 1, SHARED.bone[3]); }, dark(SHARED.banner[0], 0.2));
  } else if (region === 'capital') {
    add('rubble', 14, 6, (s) => { for (const [x, y, w, h] of [[0, 3, 5, 3], [4, 1, 6, 5], [9, 3, 5, 3]]) for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) s.set(x + i, y + j, j === 0 || i === 0 ? S[4] : S[2]); }, dark(S[0], 0.2));
    add('pot_broken', 8, 6, (s) => { s.ellipse(4, 3.5, 3.5, 2.8, (dx, dy) => (dx > 0.4 && dy < 0 ? null : dx < -0.2 ? SHARED.wood[4] : SHARED.wood[3])); }, dark(SHARED.wood[0], 0.2));
    add('banner_fallen', 16, 4, (s) => { for (let x = 0; x < 16; x++) s.set(x, 3, Wd[1]); for (let x = 3; x < 12; x++) for (let y = 1; y < 3; y++) if ((x + y) % 5) s.set(x, y, SHARED.banner[y === 1 ? 3 : 2]); });
  } else {
    add('shard', 7, 9, (s) => { for (let y = 0; y < 9; y++) for (let x = 0; x < 7; x++) { const hw = (y / 9) * 3.2; if (Math.abs(x - 3 + (y < 4 ? 1 : 0)) <= hw) s.set(x, y, x < 3 ? SHARED.black[4] : SHARED.black[2]); } }, SHARED.black[0]);
    add('crystal_shard', 6, 7, (s) => { for (let y = 0; y < 7; y++) for (let x = 0; x < 6; x++) if (Math.abs(x - 2.5) <= (y / 7) * 2.6) s.set(x, y, x < 3 ? SHARED.crystal[3] : SHARED.crystal[1]); }, SHARED.crystal[0]);
    add('ember_rock', 9, 5, (s) => { s.ellipse(4.5, 5, 4.5, 4.5, (dx, dy) => (dy > 0 ? null : Math.abs(dx) < 0.15 ? SHARED.ember[3] : dx < 0 ? SHARED.black[3] : SHARED.black[2])); }, SHARED.black[0]);
  }
  return list;
}

// 한 줄로 늘어놓는다 (아래를 맞춰서). rects = [x, y, w, h]
function pack(list, file) {
  const entries = Object.entries(list), gap = 2;
  const w = entries.reduce((s, [, c]) => s + c.w + gap, 0), h = Math.max(...entries.map(([, c]) => c.h));
  const sheet = new Cv(h, w), rects = {};
  let x = 0;
  for (const [name, c] of entries) { sheet.draw(c, x, h - c.h); rects[name] = [x, h - c.h, c.w, c.h]; x += c.w + gap; }
  sheet.save(file);
  return rects;
}

function build() {
  const decor = {};
  for (const region of Object.keys(REGIONS)) decor[region] = { file: `${region}_decor.png`, origin: 'bottom_center', rects: pack(sprites(region), `${region}_decor.png`) };
  return { decor };
}
module.exports = { build };
