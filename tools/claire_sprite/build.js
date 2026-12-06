// 클레어 스프라이트 만들기 (사용자 초안: 오른쪽 모습, 앞쪽 손에 메이스).
// 멀린·크리스와 같은 방식: 부품을 나눠 그리고 동작마다 겹친다.
//   그림자 → 다리·발 → 몸(머리·몸통·안 쓰는 손) → 메이스 → 메이스 쥔 손(소매).
// 메이스는 초안에서 그대로 떼어 낸 부품이고, "쥔 곳"(손 안의 자루 칸)을 축으로 옮기거나 90도씩 돌린다.
// 칸 64x48, 발밑 가운데가 기준점 (x 32, y 41). 왼쪽은 오른쪽을 뒤집는다.
// 부품 좌표 = 초안 칸 좌표 그대로 (발 x 11·15, 발밑 윤곽 y 19, 몸 가운데 x 13).
const fs = require('fs');
const path = require('path');
const { writePng } = require('../chris_sprite/png');
const P = require('./claire_pal');
const { climbTopFrames } = require('../chris_sprite/climb_top');

const CW = 64, CH = 48;
const OX = 19, OY = 22; // 부품 좌표 → 칸 좌표 (발밑 윤곽 19줄 = y 41, 가운데 13 = x 32)
const OUT = path.join(__dirname, '..', '..', 'assets', 'characters', 'claire');
fs.mkdirSync(OUT, { recursive: true });

// ---------- 격자 도구 (멀린과 같다) ----------
const blank = () => Array.from({ length: CH }, () => Array(CW).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH;
function stamp(g, rows, y0, dx = 0, dy = 0) {
  rows.forEach((r, i) => [...r].forEach((ch, x) => {
    const X = x + OX + dx, Y = y0 + i + OY + dy;
    if (ch !== '.' && inside(X, Y)) g[Y][X] = ch;
  }));
}
function put(g, x, y, ch) { if (inside(x, y)) g[y][x] = ch; }
const putL = (g, x, y, ch) => put(g, x + OX, y + OY, ch);
function outline(g, skip = 'oc') {
  const add = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    if (g[y][x] !== '.') continue;
    for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const X = x + a, Y = y + b;
      if (inside(X, Y) && g[Y][X] !== '.' && !skip.includes(g[Y][X])) { add.push([x, y]); break; }
    }
  }
  for (const [x, y] of add) g[y][x] = 'o';
  return g;
}
function over(dst, src) { for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (src[y][x] !== '.') dst[y][x] = src[y][x]; return dst; }
// 윤곽('o')은 빈칸(그림자 포함)에만 얹는다: 소매·손 둘레 윤곽이 몸을 덮지 않게
function overSoft(dst, src) {
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const ch = src[y][x]; if (ch === '.') continue;
    if (ch === 'o' && dst[y][x] !== '.' && dst[y][x] !== 'c') continue;
    dst[y][x] = ch;
  }
  return dst;
}
function line(x0, y0, x1, y1) {
  const pts = []; const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx + dy, x = x0, y = y0;
  for (;;) { pts.push([x, y]); if (x === x1 && y === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x += sx; } if (e2 <= dx) { err += dx; y += sy; } }
  return pts;
}
const mirror = (g) => g.map((r) => [...r].reverse());

// ---------- 부품: 몸. 1~19줄 (18줄 발, 19줄 발밑 윤곽) ----------
// 오른쪽 = 초안 그대로. 메이스와 메이스 쥔 손은 따로 그리므로 여기서는 비웠다 (손 자리는 윤곽).
// 모자 십자는 초안에서 칸 사이에 걸쳐 있어 칸에 맞춰 3x3 십자로 다듬었다.
const RIGHT = [
  '.............ooooo..........', // 1
  '...........ookiYiko.........', // 2
  '.........ooakiYYYio.........', // 3
  '........oabkkiiYiio.........', // 4
  '........oankkkkkkko.........', // 5
  '.......oabboobdbdbo.........', // 6
  '.......oabbfavbbvdo.........', // 7
  '.......oaabdeessedo.........', // 8
  '.......oaabdwrssrso.........', // 9  눈: 앞쪽 눈 흰자+눈동자, 먼 쪽 눈동자
  '........aaabttsstabo........', // 10 (초안: 왼쪽 머리끝에 윤곽이 없다)
  '.........ooaggggnon.........', // 11
  '........okKogilxoko.........', // 12
  '.......ooooniGGhgo..........', // 13 가슴 금 십자
  '.......oqsngilhlgo..........', // 14 뒤쪽 손 (화면 왼쪽)
  '.......oqqnkkkkiLo..........', // 15
  '........ooiilggllo..........', // 16
  '..........oLLoozo...........', // 17 다리
  '..........oko.oko...........', // 18 발: 11, 15
  '..........ooo.ooo...........', // 19
];
// 앞: 새로 그린다. 가운데는 x 13이고 좌우 대칭이다 (메이스 쥔 손만 다르다).
//  - 모자 가운데 노란 십자, 앞머리, 두 눈 사이 3칸. 눈동자는 안쪽 (앞을 보는 느낌).
//  - 다리는 오른쪽 모습처럼 2칸 너비 두 개, 발은 11·15.
const FRONT = [
  '...........ooooo............', // 1
  '..........okiYiko...........', // 2
  '.........okiYYYiko..........', // 3
  '........oakiiYiikao.........', // 4
  '........oakkkkkkkao.........', // 5
  '.......oabbdbdbdbbao........', // 6
  '.......oabfvbbbvfbao........', // 7
  '.......oabeessseebao........', // 8
  '.......oabwrsssrwbao........', // 9
  '.......oaattsssttaao........', // 10
  '........ooagggggaoo.........', // 11
  '.......okKogixigoKko........', // 12
  '.......ooongGhGgnooo........', // 13
  '.......oqsngihignsqo........', // 14 두 손
  '.......oqqnkkikknqqo........', // 15
  '........ooillgllioo.........', // 16
  '..........oLLoLLo...........', // 17
  '..........oko.oko...........', // 18
  '..........ooo.ooo...........', // 19
];
// 뒤: 앞과 같은 틀을 뒤에서 본 모습. 모자에 십자가 없고, 머리카락이 목깃까지 내려온다.
const BACK = [
  '...........ooooo............', // 1
  '..........okiiiko...........', // 2
  '.........okiiiiiko..........', // 3
  '........oakiiiiikao.........', // 4
  '........oakkkkkkkao.........', // 5
  '.......oabbdbbbdbbao........', // 6
  '.......oabdbbfbbdbao........', // 7
  '.......oabbdbbbdbbao........', // 8
  '.......oaabbdbdbbaao........', // 9
  '.......oaaabbbbbaaao........', // 10
  '........ooaaabaaaoo.........', // 11
  '.......okKogkikgoKko........', // 12
  '.......ooongkkkgnooo........', // 13
  '.......oqsngikignsqo........', // 14
  '.......oqqnkkkkknqqo........', // 15
  '........ooillgllioo.........', // 16
  '..........oLLoLLo...........', // 17
  '..........oko.oko...........', // 18
  '..........ooo.ooo...........', // 19
];
const BODY = { front: FRONT, right: RIGHT, back: BACK };
const FEET = [11, 15];
const SHADOW = ['.......ccccccccccccc........', '......ccccccccccccccc.......', '.......ccccccccccccc........', '.........ccccccccc..........']; // 18~21줄 (초안)

// 몸 찍기: 위(1~16줄)는 dy만큼 움직이고, 다리·발(17~19줄)은 땅에 그대로 둔다.
// 몸이 올라가면(dy<0) 다리를 늘여 틈을 메운다. lift = 들어 올린 발(옷 속으로 들어가 윤곽만 남는다).
function body(g, d, bd, o = {}) {
  const rows = o.rows || BODY[d];
  const B = blank();
  const low = rows.slice(16);
  stamp(B, low, 17, bd[0], 0);
  for (let y = 16; y > 16 + bd[1]; y--) stamp(B, [rows[16]], y, bd[0], 0);
  for (const i of o.lift || []) { putL(B, FEET[i] + bd[0], 18, 'o'); }
  stamp(B, rows.slice(0, 16), 1, bd[0], bd[1]);
  return over(g, B);
}

// ---------- 메이스: 초안에서 떼어 낸 부품. 축 (18, 15) = 손 안의 자루 칸 ----------
const MACE_PIVOT = [18, 15];
const MACE = [ // 7~18줄, 0~27칸 (초안 그대로). s = 자루 너머로 보이는 손가락
  '.......................ooo..', // 7
  '......................oCCDo.', // 8
  '.....................oCRHDo.', // 9  붉은 보석
  '.....................oDRRCo.', // 10
  '.....................oDCCo..', // 11
  '....................oDooo...', // 12
  '...................oDo......', // 13
  '..................oCo.......', // 14
  '..................Cso.......', // 15 축
  '.................oCo........', // 16
  '................oCo.........', // 17
  '.................o..........', // 18
];
const MACE_CELLS = [];
MACE.forEach((r, i) => [...r].forEach((ch, x) => { if (ch !== '.') MACE_CELLS.push([x - MACE_PIVOT[0], i + 7 - MACE_PIVOT[1], ch]); }));
// rot: 0 = 초안(머리가 오른쪽 위), 1 = 시계 방향 90도(머리가 오른쪽 아래), -1 = 반시계(왼쪽 위). m = 좌우 뒤집기
const turn = (dx, dy, rot) => (rot === 1 ? [-dy, dx] : rot === -1 ? [dy, -dx] : rot === 2 ? [-dx, -dy] : [dx, dy]);
function mace(g, px, py, rot = 0, m = false, o = {}) {
  const M = blank();
  for (const [dx, dy, ch] of MACE_CELLS) {
    let [a, b] = turn(dx, dy, rot); if (m) a = -a;
    putL(M, px + a, py + b, ch);
  }
  if (o.glow) glow(M, ...headAt(px, py, rot, m), o.glow);
  return over(g, M);
}
function headAt(px, py, rot, m) { // 보석의 밝은 칸 (축에서 6, -6)
  let [a, b] = turn(6, -6, rot); if (m) a = -a;
  return [px + a, py + b];
}
// 빛: 마름모 모양의 노란 빛, 가운데는 흰 빛. lv 1~3
function glow(g, cx, cy, lv) {
  // 가운데 흰 빛(X), 둘레 노란 빛(Q). 크게 빛날수록 흰 빛도 넓어지고, 바깥에 빛살 네 줄이 뻗는다
  for (let y = -lv; y <= lv; y++) for (let x = -lv; x <= lv; x++) {
    const d = Math.abs(x) + Math.abs(y);
    if (d <= lv) putL(g, cx + x, cy + y, d <= lv - 2 || d === 0 ? 'X' : 'Q');
  }
  if (lv >= 2) for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) putL(g, cx + a * (lv + 1), cy + b * (lv + 1), 'Q');
}
// 반짝이 (작은 십자)
function sparkle(g, x, y, big) {
  putL(g, x, y, 'X');
  for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) putL(g, x + a, y + b, 'Q');
  if (big) for (const [a, b] of [[2, 0], [-2, 0], [0, 2], [0, -2]]) putL(g, x + a, y + b, 'Q');
}

// ---------- 메이스 쥔 손: 축 바로 몸 쪽 두 칸 (초안: 위 q, 아래 u). 손이 올라가면 어깨에서 소매를 잇는다 ----------
function hand(g, px, py, m, shoulder) {
  const A = blank();
  const s = m ? 1 : -1; // 손이 축의 어느 쪽에 붙는지 (몸 쪽)
  if (shoulder) {
    for (const [x, y] of line(shoulder[0], shoulder[1], px + s, py + 1)) putL(A, x, y, 'k');
  }
  putL(A, px + s, py - 1, 'q'); putL(A, px + s, py, 'u');
  outline(A);
  return overSoft(g, A);
}

// ---------- 방향별 기본 자세 ----------
// 오른쪽: 초안 그대로 앞쪽 손(화면 오른쪽)에 메이스. 앞: 메이스는 화면 왼쪽 손(뒤집은 모양). 뒤: 화면 오른쪽 손.
const BASE = {
  right: { pivot: [18, 15], m: false, shoulder: [16, 13] },
  front: { pivot: [7, 15], m: true, shoulder: [9, 13] },
  back: { pivot: [19, 15], m: false, shoulder: [17, 13] },
};
function pose(dir, o = {}) {
  const d = dir === 'left' ? 'right' : dir;
  const b = BASE[d], bd = o.body || [0, 0];
  const raised = !!o.pivot;
  return {
    dir, d, body: bd, lift: o.lift || [], flash: o.flash, noShadow: o.noShadow, noMace: o.noMace,
    pivot: o.pivot ? [o.pivot[0] + bd[0], o.pivot[1] + bd[1]] : [b.pivot[0] + bd[0], b.pivot[1] + bd[1]],
    rot: o.rot || 0, m: b.m, behind: o.behind, glow: o.glow, sparkles: o.sparkles || [], fx: o.fx,
    shoulder: raised ? [b.shoulder[0] + bd[0], b.shoulder[1] + bd[1]] : null,
  };
}

// ---------- 한 칸 그리기 ----------
function frame(p) {
  let g = blank();
  if (!p.noShadow) stamp(g, SHADOW, 18);
  if (!p.noMace && p.behind) mace(g, p.pivot[0], p.pivot[1], p.rot, p.m, { glow: p.glow });
  body(g, p.d, p.body, { lift: p.lift });
  if (!p.noMace) {
    if (!p.behind) mace(g, p.pivot[0], p.pivot[1], p.rot, p.m, { glow: p.glow });
    hand(g, p.pivot[0], p.pivot[1], p.m, p.shoulder);
  }
  for (const [x, y, big] of p.sparkles) sparkle(g, x, y, big);
  if (p.fx) p.fx(g);
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'W')));
  if (p.dir === 'left') g = mirror(g);
  return g;
}

// ---------- 동작 ----------
const DIRS = ['front', 'left', 'right', 'back'];
const side = (d) => d === 'left' || d === 'right';
// 내려친 자리의 먼지·충격 (오른쪽 모습 기준 좌표)
const dust = (x) => (g) => { for (const [a, b, ch] of [[0, 0, 'X'], [-1, 0, 'Q'], [1, 0, 'Q'], [0, -1, 'Q'], [-2, -1, 'X'], [2, -1, 'X'], [-3, 0, 'Q'], [3, 0, 'Q']]) putL(g, x + a, 19 + b, ch); };
const ANIMS = {
  // 서기: 2칸. 둘째 칸은 윗몸이 1칸 내려간다.
  idle: { fps: 3, loop: true, frames: (d) => [pose(d), pose(d, { body: [0, 1] })] },
  // 걷기: 4칸. 발을 번갈아 들고, 지나가는 칸에서 몸이 1칸 올라간다.
  walk: {
    fps: 8, loop: true, frames: (d) => [
      pose(d, { lift: [1] }), pose(d, { body: [0, -1] }), pose(d, { lift: [0] }), pose(d, { body: [0, -1] }),
    ],
  },
  // 기본 공격 "메이스": 4칸. 메이스를 높이 들었다가 앞으로 내려친다 (맞는 순간 = 1번 칸, 0부터 셈).
  attack: {
    fps: 10, loop: false, hit: 1, frames: (d) => {
      if (side(d)) return [
        pose(d, { body: [-1, 0], pivot: [19, 11] }),
        pose(d, { body: [1, 0], pivot: [19, 14], rot: 1 }),
        pose(d, { body: [1, 0], pivot: [19, 14], rot: 1, fx: dust(25) }),
        pose(d),
      ];
      const b = BASE[d], s = b.m ? -1 : 1, px = b.pivot[0];
      return [
        pose(d, { body: [0, 1], pivot: [px, 11] }),
        pose(d, { body: [0, -1], pivot: [px + s, 14], rot: 1 }),
        pose(d, { body: [0, -1], pivot: [px + s, 14], rot: 1, fx: dust(13 + s * 12) }),
        pose(d),
      ];
    },
  },
  // 스킬 "빛이여!": 6칸. 메이스를 높이 들어 보석에 빛을 모으고(점점 커짐), 빛이 둘레로 퍼진다.
  skill: {
    fps: 8, loop: false, hit: 3, frames: (d) => {
      const b = BASE[d === 'left' ? 'right' : d], px = b.pivot[0];
      const up = [px + (b.m ? -1 : 1), 10];
      return [
        pose(d, { body: [0, 1] }),
        pose(d, { pivot: [up[0], 12], glow: 1 }),
        pose(d, { body: [0, -1], pivot: up, glow: 2 }),
        pose(d, { body: [0, -1], pivot: up, glow: 3, sparkles: [[4, 8, true], [22, 15, true], [9, 0], [20, 3]] }),
        pose(d, { pivot: up, glow: 1, sparkles: [[3, 12], [23, 10], [13, -1]] }),
        pose(d),
      ];
    },
  },
  // 맞음: 2칸. 하얗게 번쩍이며 뒤로 1칸 밀린다.
  hurt: {
    fps: 8, loop: false, frames: (d) => {
      const back = d === 'front' ? [0, -1] : d === 'back' ? [0, 1] : [-1, 0];
      return [pose(d, { body: back, flash: true }), pose(d, { body: back })];
    },
  },
};

// 쓰러짐: 옆모습 3칸 (휘청 → 무릎 꿇기 → 누움). 앞·뒤 방향은 옆모습을 쓴다.
function deathFrames(d) {
  const sd = d === 'left' ? 'left' : 'right';
  const f0 = frame(pose(sd, { body: [-1, 0], flash: true }));
  const f1 = frame(pose(sd, { body: [-1, 2], pivot: [18, 16], rot: 1 }));
  const lie = (() => { // 몸을 반시계로 90도 돌려 눕힌다 (머리가 뒤쪽). 메이스는 옆 바닥에 떨어진다.
    const s = frame(pose('right', { noMace: true, noShadow: true }));
    const g = blank();
    stamp(g, ['....ccccccccccccccccccccccc.', '...ccccccccccccccccccccccccc', '....ccccccccccccccccccccccc.'], 18, -10, 0);
    const x0 = OX + 6, x1 = OX + 19, y0 = OY + 1, y1 = OY + 19;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const ch = s[y][x]; if (ch === '.' || ch === 'c') continue;
      put(g, OX - 7 + (y - y0), 41 - (x - x0), ch);
    }
    const M = blank(); // 바닥에 떨어진 메이스 (가로): 자루 → 머리(보석)
    for (let x = OX + 14; x <= OX + 20; x++) put(M, x, 41, x === OX + 14 ? 'C' : x % 2 ? 'D' : 'C');
    ['CCD', 'RHD', 'RRC'].forEach((r, i) => [...r].forEach((ch, j) => put(M, OX + 21 + j, 39 + i, ch)));
    outline(M); over(g, M);
    return g;
  })();
  const f = [f0, f1, lie];
  return sd === 'left' ? [f[0], f[1], mirror(f[2])] : f;
}

// 사다리 오르기: 위에서 본 모습 2칸 (tools/chris_sprite/climb_top.js). 두건 아래로 보라 머리가 등에 흘러내린다.
// 메이스는 등에 메고, 머리 부분이 머리 위로 솟는다.
function climbFrames() {
  return climbTopFrames({
    map: { O: 'o', A: 'l', B: 'i', C: 'k', D: 'K', E: 'k', F: 'g', K: 's', L: 't', S: 'k' },
    headExtra: (g, put) => {
      const rows = ['..bdbbdbb.', '.abbdbbdba', '..abbbbaa.'];
      rows.forEach((r, i) => [...r].forEach((ch, c) => { if (ch !== '.') put(g, 27 + c, 33 + i, ch); }));
      put(g, 26, 34, 'o'); put(g, 37, 34, 'o'); put(g, 28, 36, 'o'); put(g, 35, 36, 'o'); for (let x = 29; x <= 34; x++) put(g, x, 36, 'o');
    },
    weapon: (g, put, line) => {
      for (const [x, y] of line(36, 39, 30, 22)) put(g, x, y, 'C');
      for (let y = 18; y <= 21; y++) for (let x = 28; x <= 31; x++) put(g, x, y, (x === 28 || y === 21) ? 'C' : 'D');
      put(g, 29, 19, 'R'); put(g, 30, 19, 'H'); put(g, 29, 20, 'R');
    },
  });
}

// ---------- 그리기 ----------
function toRgba(g) {
  const o = new Uint8Array(CW * CH * 4);
  g.forEach((r, y) => r.forEach((ch, x) => { const c = P[ch]; if (ch !== '.' && c === undefined) throw new Error('팔레트에 없는 글자 ' + ch); if (c) o.set(c, (y * CW + x) * 4); }));
  return o;
}
function sheet(rows, name) {
  const n = Math.max(...rows.map((r) => r.length));
  const W = CW * n, H = CH * rows.length, o = new Uint8Array(W * H * 4);
  rows.forEach((r, j) => r.forEach((g, i) => { const im = toRgba(g); for (let y = 0; y < CH; y++) o.set(im.subarray(y * CW * 4, (y + 1) * CW * 4), ((j * CH + y) * W + i * CW) * 4); }));
  writePng(path.join(OUT, name), W, H, o);
}

const info = { cell: [CW, CH], origin: [32, 41], directions: DIRS, animations: {} };
const all = {};
for (const [name, a] of Object.entries(ANIMS)) {
  const rows = DIRS.map((d) => a.frames(d).map(frame));
  all[name] = rows; sheet(rows, `claire_${name}.png`);
  info.animations[name] = { frames: rows[0].length, fps: a.fps, loop: a.loop, ...(a.hit !== undefined ? { hit_frame: a.hit } : {}) };
}
all.death = DIRS.map(deathFrames); sheet(all.death, 'claire_death.png');
info.animations.death = { frames: 3, fps: 6, loop: false };
all.climb = [climbFrames()]; sheet(all.climb, 'claire_climb.png');
info.animations.climb = { frames: 2, fps: 4, loop: true, directions: ['back'] };

// 얼굴 (스킬바·대화창): 앞모습 머리와 어깨 16x16
{
  const g = frame(pose('front', { noMace: true, noShadow: true }));
  const S = 16, x0 = OX + 5, y0 = OY + 1; const o = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const c = P[g[y0 + y][x0 + x]]; if (c) o.set(c, (y * S + x) * 4); }
  writePng(path.join(OUT, 'claire_portrait.png'), S, S, o);
}
fs.writeFileSync(path.join(OUT, 'claire_frames.json'), JSON.stringify(info, null, 2));
console.log('만듦:', Object.keys(all).join(', '), '→', OUT);
module.exports = { frame, pose, OX, OY };
