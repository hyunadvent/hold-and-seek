// 찰스 스프라이트 만들기 (사용자 초안: 오른쪽 모습, 앞쪽에 활을 비스듬히 들고 등에 화살통).
// 부품을 나눠 그리고 동작마다 겹친다: 그림자 → 다리 → 몸(머리·몸통·화살통) → 활 → 화살·빛.
// 칸 64x48, 발밑 가운데가 기준점 (x 32, y 41). 왼쪽은 오른쪽을 뒤집는다.
// 부품 좌표 = 초안 칸 좌표 그대로 (몸 가운데가 x 12, 발 맨 아래가 y 18).
const fs = require('fs');
const path = require('path');
const { writePng } = require('../chris_sprite/png');
const P = require('./charles_pal');
const { climbTopFrames } = require('../chris_sprite/climb_top');

const CW = 64, CH = 48;
const OX = 20, OY = 23; // 부품 좌표 → 칸 좌표
const OUT = path.join(__dirname, '..', '..', 'assets', 'characters', 'charles');
fs.mkdirSync(OUT, { recursive: true });

// ---------- 격자 도구 (멀린·크리스와 같다) ----------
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
function line(x0, y0, x1, y1) {
  const pts = []; const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx + dy, x = x0, y = y0;
  for (;;) { pts.push([x, y]); if (x === x1 && y === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x += sx; } if (e2 <= dx) { err += dx; y += sy; } }
  return pts;
}
const mirror = (g) => g.map((r) => [...r].reverse());
const R = (c, s) => '.'.repeat(c) + s; // c칸 비우고 s

// ---------- 초안 (오른쪽 모습) 2~21줄 그대로 ----------
const DRAFT = [
  '...........ooo...........', // 2  모자 꼭대기
  '.........ooabboo.........', // 3
  '........oakKyykKo........', // 4  민트 띠와 황갈 줄
  '.......oayikbbiko........', // 5
  '.......odaannhhno....oo..', // 6  모자 챙, 앞머리 / 활 위 끝
  '....oo.onnhhthHjJo..oXxo.', // 7  화살 깃털 (등 뒤) 시작
  '...oofoosqHtorqojo.oX.xo.', // 8  귀, 눈
  '..oofqoortjsossoqooX.xo..', // 9
  '..ofqFqoohtssssSooX..xo..', // 10
  '...oFquUonnnnnnooX..xo...', // 11 화살통 (갈색)
  '....ouUonnmmmmmoX...xo...', // 12
  '.....ooNmmNmmNpNo..vo....', // 13 멜빵
  '......oNNqNNNpmhNovo.....', // 14
  '......oJJqpPwKPqJvo......', // 15 허리띠, 두 손(회색 장갑)
  '.......ooNmmNNmmoo.......', // 16
  '........collooLoc........', // 17 다리
  '......cccolocoLoccc......', // 18
  '.....ccccccccccccccc.....', // 19 그림자
  '......ccccccccccccc......', // 20
  '........ccccccccc........', // 21
];
const D0 = 2; // DRAFT 첫 줄의 y

// 활 (초안 오른쪽 모습): 흰 시위가 비스듬히 곧게, 하늘색 활대가 앞으로 휘어 있다. 쥔 곳(장갑) = (16, 15)
const BOW_GRIP = [16, 15];
const BOW_CELLS = (() => {
  const cells = [];
  const X = [[21, 7], [20, 8], [19, 9], [18, 10], [17, 11], [16, 12]];
  const x = [[22, 7], [22, 8], [21, 9], [21, 10], [20, 11], [20, 12]];
  const v = [[19, 13], [18, 14], [17, 15]];
  const o = [[21, 6], [22, 6], [20, 7], [23, 7], [19, 8], [23, 8], [18, 9], [22, 9], [17, 10], [22, 10], [16, 11], [21, 11], [21, 12], [20, 13], [19, 14], [18, 15]];
  for (const [list, ch] of [[X, 'X'], [x, 'x'], [v, 'v'], [o, 'o']]) for (const [a, b] of list) cells.push([a - BOW_GRIP[0], b - BOW_GRIP[1], ch]);
  return cells;
})();
// 활 그리기: (gx, gy) = 쥔 곳, flip = 좌우 뒤집기 (앞모습은 화면 왼쪽 손에 뒤집어 든다)
function bow(g, gx, gy, flip = false) {
  const B = blank();
  for (const [a, b, ch] of BOW_CELLS) putL(B, gx + (flip ? -a : a), gy + b, ch);
  return over(g, B);
}

// 몸 (오른쪽): 초안에서 활과 다리·그림자를 뺀 것 (2~16줄)
const RIGHT = (() => {
  const rows = DRAFT.slice(0, 15).map((r) => [...r]);
  for (const [a, b] of BOW_CELLS) { const x = a + BOW_GRIP[0], y = b + BOW_GRIP[1] - D0; if (rows[y] && rows[y][x] !== undefined) rows[y][x] = '.'; }
  return rows.map((r) => r.join(''));
})();

// 앞: 새로 그린다. 가운데는 x 12이고 좌우 대칭 (멜빵·화살 깃털만 한쪽).
//  - 모자 앞에 민트 띠와 황갈 줄, 챙 아래 앞머리. 두 눈은 검은 세로 칸(초안 눈과 같다), 가운데 쪽으로 모은다.
//  - 화살통은 등 뒤라 화면 오른쪽 어깨 위로 깃털만 보인다. 멜빵이 오른쪽 어깨에서 왼쪽 아래로.
//  - 활은 화면 왼쪽 손에 (오른쪽 모습 활을 뒤집어) 든다.
const FRONT = [
  R(11, 'ooo'), // 2
  R(9, 'ooabaoo'), // 3
  R(8, 'oakKyKkao'), // 4
  R(7, 'oakKKbKKkao'), // 5
  R(7, 'odannnnnado'), // 6
  R(7, 'ohhHhthHhho'), // 7
  R(7, 'ohsossosho') + '', // 8  (아래에서 고침)
  R(7, 'otsosssosto') + 'o', // 9  화면 오른쪽 어깨 위 깃털 윤곽
  R(8, 'otssssstoofo'), // 10
  R(8, 'onnnnnnnooFo'), // 11
  R(7, 'onNmmmmmpnoo'), // 12
  R(6, 'onNmmmmmpmNno'), // 13
  R(6, 'oNoNmmmpmNoNo'), // 14
  R(6, 'oJoqpPwPpqoJo'), // 15
  R(7, 'oonmmNmmnoo'), // 16
];
FRONT[6] = R(7, 'ohsosssosho'); // 8: 눈은 x 10, 14 (두 눈 사이 세 칸)
// 뒤: 앞과 같은 틀을 뒤에서 본 모습. 모자 띠가 뒤로 돌아가고, 머리카락만 보인다. 등에 화살통(아래 quiver)이 있다.
const BACK = [
  R(11, 'ooo'), // 2
  R(9, 'ooaaaoo'), // 3
  R(8, 'oakKKKkao'), // 4
  R(7, 'oakKKKKKkao'), // 5
  R(7, 'odaaaaaaado'), // 6
  R(7, 'ohhhHhHhhho'), // 7
  R(7, 'ohHhhhhhHho'), // 8
  R(7, 'ohhhjhjhhho'), // 9
  R(8, 'ohhhhhhho'), // 10
  R(8, 'onnnnnnno'), // 11
  R(7, 'onmmmmmmmno'), // 12
  R(6, 'onNmmmmmmmNno'), // 13
  R(6, 'oNoNmmmmmNoNo'), // 14
  R(6, 'oJoqpppppqoJo'), // 15
  R(7, 'oonmmNmmnoo'), // 16
];
// 등의 화살통: 왼쪽 어깨 위로 깃털, 오른쪽 아래로 비스듬한 갈색 통
function quiver(g, dx, dy) {
  const Q = blank();
  for (const [x, y] of line(8, 10, 13, 15)) { putL(Q, x + dx, y + dy, 'u'); putL(Q, x + 1 + dx, y + dy, 'U'); }
  for (const [x, y, ch] of [[6, 8, 'f'], [7, 9, 'F'], [8, 8, 'f'], [7, 7, 'f'], [6, 10, 'F'], [8, 9, 'F']]) putL(Q, x + dx, y + dy, ch);
  outline(Q);
  // 몸 안쪽 칸에는 윤곽을 그리지 않는다
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (Q[y][x] === 'o' && g[y][x] !== '.' && g[y][x] !== 'c') Q[y][x] = '.';
  return over(g, Q);
}
const BODY = { front: FRONT, right: RIGHT, back: BACK };

// 다리: 17~18줄. 몸이 올라가면 다리 윗줄이 늘어난다. lift인 다리는 아래 칸이 윤곽(발을 든 모습).
const LEGS = {
  right: { top: { 9: 'o', 10: 'l', 11: 'l', 12: 'o', 13: 'o', 14: 'L', 15: 'o' }, bot: { 9: 'o', 10: 'l', 11: 'o', 13: 'o', 14: 'L', 15: 'o' }, legs: [[10], [14]] },
  front: { top: { 9: 'o', 10: 'l', 11: 'L', 12: 'o', 13: 'L', 14: 'l', 15: 'o' }, bot: { 9: 'o', 10: 'l', 11: 'L', 12: 'o', 13: 'L', 14: 'l', 15: 'o' }, legs: [[10, 11], [13, 14]] },
};
LEGS.back = LEGS.front;
function legs(g, dir, lift = [], bodyDy = 0) {
  const L = LEGS[dir], F = blank();
  const from = Math.min(17, 17 + bodyDy);
  for (let y = from; y <= 17; y++) for (const [x, ch] of Object.entries(L.top)) putL(F, +x, y, ch);
  for (const [x, ch] of Object.entries(L.bot)) putL(F, +x, 18, ch);
  lift.forEach((i) => L.legs[i].forEach((x) => putL(F, x, 18, 'o')));
  return over(g, F);
}
const SHADOW = [R(8, 'ccccccccc'), R(6, 'ccccccccccccc'), R(5, 'ccccccccccccccc'), R(6, 'ccccccccccccc'), R(8, 'ccccccccc')]; // 17~21줄

// ---------- 화살·빛 ----------
// 화살: 깃털 → 대 → 촉. (x0, y0)에서 (dx, dy) 방향으로 len칸. red = 스킬의 붉은 화살
function arrow(g, x0, y0, dx, dy, len, red = false) {
  const A = blank();
  for (let i = 0; i < len; i++) putL(A, x0 + dx * i, y0 + dy * i, i < 2 ? 'f' : red ? 'R' : 'u');
  const hx = x0 + dx * len, hy = y0 + dy * len;
  putL(A, hx, hy, red ? 'G' : 'g'); putL(A, hx + dx, hy + dy, red ? 'E' : 'g');
  // 촉 양옆 (화살 방향에 수직)
  putL(A, hx - dy, hy + dx, red ? 'G' : 'g'); putL(A, hx + dy, hy - dx, red ? 'G' : 'g');
  outline(A);
  return over(g, A);
}
// 날아간 자국: (x0, y0)부터 방향으로 len칸, 두께 w (붉은 빛은 가운데가 밝다)
function streak(g, x0, y0, dx, dy, len, kind = 'white', w = 1) {
  for (let i = 0; i < len; i++) for (let k = -(w >> 1); k <= (w >> 1); k++) {
    const x = x0 + dx * i - dy * k, y = y0 + dy * i + dx * k;
    const ch = kind === 'white' ? 'Z' : k === 0 ? (i % 3 === 0 ? 'E' : 'G') : 'R';
    putL(g, x, y, ch);
  }
  return g;
}
// 붉은 빛: 화살촉 둘레. level 1 = 작게, 2 = 크게
function glow(g, cx, cy, level) {
  const r = level;
  for (let y = -r - 1; y <= r + 1; y++) for (let x = -r - 1; x <= r + 1; x++) {
    const d = Math.abs(x) + Math.abs(y);
    if (d === r + 1) putL(g, cx + x, cy + y, 'R');
    else if (d <= r) putL(g, cx + x, cy + y, d === 0 ? 'E' : 'G');
  }
  return g;
}

// 앞모습에서 정면(보는 사람 쪽)을 겨누는 활: 배 앞에 가로로 들고, 활대 끝이 위로 휜다.
// drawn = 시위를 당긴 모습 (가운데가 몸 쪽 위로 올라간다). 화살은 촉만 보인다 (red = 스킬의 붉은 화살)
function frontBow(g, dx, dy, drawn, arrowKind) {
  const B = blank();
  const arc = [[7, 12], [8, 13], [9, 14], [10, 14], [11, 15], [12, 15], [13, 15], [14, 14], [15, 14], [16, 13], [17, 12]];
  arc.forEach(([x, y], i) => putL(B, x + dx, y + dy, i === 0 || i === arc.length - 1 ? 'x' : 'X'));
  const mid = drawn ? 11 : 12; // 시위 가운데 높이
  for (const [x, y] of [...line(8, 12, 12, mid), ...line(12, mid, 16, 12)]) putL(B, x + dx, y + dy, 'v');
  putL(B, 12 + dx, 15 + dy, 'J'); // 활 쥔 손
  if (drawn) putL(B, 12 + dx, mid + dy, 'J'); // 시위 당긴 손
  if (arrowKind) { // 화살촉 (보는 사람 쪽을 향해 마름모)
    const red = arrowKind === 'red';
    putL(B, 12 + dx, 16 + dy, red ? 'E' : 'g'); putL(B, 11 + dx, 16 + dy, red ? 'G' : 'g'); putL(B, 13 + dx, 16 + dy, red ? 'G' : 'g'); putL(B, 12 + dx, 17 + dy, red ? 'G' : 'g');
  }
  outline(B);
  return over(g, B);
}

// 뒷모습에서 정면(몬스터 쪽, 화면 위)을 겨누는 활: 몸 앞에 가로로 든다. 몸보다 멀리 있어 어깨 높이 위쪽에 그리고,
// 머리와 몸에 가려 활대 양 끝만 보인다 (활대 끝이 앞쪽(위)으로 휜다). 화살을 걸면 머리 위로 화살촉이 보인다.
// 활대·시위는 몸 아래 층(under), 화살촉은 몸 위 층(top).
function backBow(dx, dy, drawn, arrowKind) {
  const U = blank();
  const arc = [[4, 11], [5, 10], [6, 9], [7, 8], [8, 7], [9, 7], [10, 6], [11, 6], [12, 6], [13, 6], [14, 6], [15, 7], [16, 7], [17, 8], [18, 9], [19, 10], [20, 11]];
  arc.forEach(([x, y], i) => putL(U, x + dx, y + dy, i === 0 || i === arc.length - 1 ? 'x' : 'X'));
  const mid = drawn ? 13 : 12; // 시위 가운데 높이 (당기면 몸 쪽(아래)으로)
  for (const [x, y] of [...line(5, 11, 12, mid), ...line(12, mid, 19, 11)]) putL(U, x + dx, y + dy, 'v');
  outline(U);
  const T = blank();
  if (arrowKind) { // 화살촉 (위를 향해), 머리 위로 대가 조금
    const red = arrowKind === 'red';
    putL(T, 12 + dx, -1 + dy, red ? 'E' : 'g'); putL(T, 11 + dx, 0 + dy, red ? 'G' : 'g'); putL(T, 13 + dx, 0 + dy, red ? 'G' : 'g');
    putL(T, 12 + dx, 0 + dy, red ? 'G' : 'g'); putL(T, 12 + dx, 1 + dy, red ? 'R' : 'u');
    outline(T);
  }
  return { under: U, top: T };
}

// ---------- 방향별 기본 자세 ----------
// grip: 활 쥔 곳, flip: 활 뒤집기, nock·aim: 화살 시작점과 방향 (오른쪽은 앞으로, 앞은 정면(화면 아래)으로, 뒤는 위로)
const BASE = {
  right: { grip: [16, 15], flip: false, nock: [17, 10], aim: [1, 0] },
  front: { grip: [7, 15], flip: true, nock: [12, 13], aim: [0, 1] }, // 쏠 때는 frontBow로 정면(아래)을 겨눈다
  back: { grip: [17, 15], flip: false, nock: [20, 14], aim: [0, -1] },
};
function pose(dir, o = {}) {
  const d = dir === 'left' ? 'right' : dir;
  return { dir, d, body: o.body || [0, 0], bow: o.bow || [0, 0], lift: o.lift || [], flash: o.flash, noShadow: o.noShadow, noBow: o.noBow, arrow: o.arrow, streak: o.streak, glow: o.glow };
}

// ---------- 한 칸 그리기 ----------
function frame(p) {
  let g = blank();
  const b = BASE[p.d], [bx, by] = p.body;
  if (!p.noShadow) stamp(g, SHADOW, 17);
  legs(g, p.d, p.lift, by);
  // 앞·뒷모습은 활을 몸 앞 가운데에 가로로 들고 정면으로 쏜다 (서 있을 때도 같은 자세).
  const center = p.d === 'front' || p.d === 'back';
  const arrowKind = p.arrow && (p.arrow.red ? 'red' : 'white');
  const backHold = p.d === 'back' && !p.noBow ? backBow(bx, by, !!p.arrow, arrowKind) : null;
  if (backHold) over(g, backHold.under);
  const B = blank(); stamp(B, BODY[p.d], D0, bx, by); over(g, B);
  if (p.d === 'back') quiver(g, bx, by);
  if (backHold) over(g, backHold.top);
  if (p.d === 'front' && !p.noBow) frontBow(g, bx, by, !!p.arrow, arrowKind);
  else if (!center && !p.noBow) bow(g, b.grip[0] + bx + p.bow[0], b.grip[1] + by + p.bow[1], b.flip);
  // 화살 시작점: 앞은 시위 가운데, 뒤는 머리 위 화살촉 바로 아래.
  const [nx, ny] = p.d === 'front' ? [12 + bx, 13 + by] : p.d === 'back' ? [12 + bx, 2 + by] : [b.nock[0] + bx + p.bow[0], b.nock[1] + by + p.bow[1]], [ax, ay] = b.aim;
  if (p.arrow && !center) arrow(g, nx - ax * 1, ny - ay * 1, ax, ay, p.arrow.len || 7, p.arrow.red);
  if (p.glow) glow(g, nx + ax * (p.d === 'front' ? 4 : p.d === 'back' ? 2 : 8), ny + ay * (p.d === 'front' ? 4 : p.d === 'back' ? 2 : 8), p.glow); // 앞·뒤는 화살촉 자리
  if (p.streak) { const s = p.streak; streak(g, nx + ax * s.from, ny + ay * s.from, ax, ay, s.len, s.kind, s.w); }
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'W')));
  if (p.dir === 'left') g = mirror(g);
  return g;
}

// ---------- 동작 ----------
const DIRS = ['front', 'left', 'right', 'back'];
const side = (d) => d === 'left' || d === 'right';
const back = (d) => (d === 'front' ? [0, -1] : d === 'back' ? [0, 1] : [-1, 0]); // 맞으면 밀리는 쪽
const ANIMS = {
  // 서기: 2칸. 둘째 칸은 몸이 1칸 내려간다.
  idle: { fps: 3, loop: true, frames: (d) => [pose(d), pose(d, { body: [0, 1] })] },
  // 걷기: 4칸. 발을 번갈아 들고, 지나가는 칸에서 몸이 1칸 올라간다.
  walk: { fps: 8, loop: true, frames: (d) => [pose(d, { lift: [1] }), pose(d, { body: [0, -1] }), pose(d, { lift: [0] }), pose(d, { body: [0, -1] })] },
  // 기본 공격 "활 공격": 4칸. 화살을 걸어 당기고(활이 몸 쪽으로) 쏜다(쏘는 순간 = 1번째 칸, 흰 자국).
  attack: {
    fps: 10, loop: false, hit: 1, frames: (d) => {
      const pull = side(d) ? [-1, -1] : d === 'front' ? [0, 0] : [0, 1];
      return [
        pose(d, { body: back(d), bow: pull, arrow: { len: 7 } }),
        pose(d, { streak: { from: 4, len: 10 } }),
        pose(d, { streak: { from: 11, len: 5 } }),
        pose(d),
      ];
    },
  },
  // 스킬 "피의 길": 6칸. 몸을 낮췄다가 붉은 화살을 크게 당겨 빛을 모으고(점점 크게), 화면 끝까지 붉은 길을 쏜다.
  skill: {
    fps: 8, loop: false, hit: 4, frames: (d) => {
      const pull = side(d) ? [-2, -1] : d === 'front' ? [0, 0] : [0, 2];
      return [
        pose(d, { body: [0, 1] }),
        pose(d, { body: back(d), bow: pull, arrow: { len: 7, red: true } }),
        pose(d, { body: back(d), bow: pull, arrow: { len: 7, red: true }, glow: 1 }),
        pose(d, { body: back(d), bow: pull, arrow: { len: 7, red: true }, glow: 2 }),
        pose(d, { streak: { from: 4, len: 40, kind: 'red', w: 3 } }),
        pose(d),
      ];
    },
  },
  // 맞음: 2칸. 하얗게 번쩍이며 뒤로 1칸 밀린다.
  hurt: { fps: 8, loop: false, frames: (d) => [pose(d, { body: back(d), flash: true }), pose(d, { body: back(d) })] },
};

// 쓰러짐: 옆모습 3칸 (휘청 → 무릎 꿇기 → 누움). 앞·뒤 방향은 옆모습을 쓴다.
function deathFrames(d) {
  const sd = d === 'left' ? 'left' : 'right';
  const f0 = frame(pose(sd, { body: [-1, 0], flash: true }));
  const f1 = frame(pose(sd, { body: [-1, 2], bow: [1, 1] }));
  const lie = (() => { // 몸을 반시계로 90도 돌려 눕힌다 (머리가 뒤쪽). 활은 발 앞 바닥에 떨어진다.
    const s = frame(pose('right', { noBow: true, noShadow: true }));
    const g = blank();
    for (const [x0, x1, y] of [[23, 41, 40], [22, 42, 41], [23, 41, 42]]) for (let x = x0; x <= x1; x++) put(g, x, y, 'c');
    const x0 = OX + 2, x1 = OX + 18, y0 = OY + 2, y1 = OY + 18;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const ch = s[y][x]; if (ch === '.' || ch === 'c') continue;
      put(g, 24 + (y - y0), 41 - (x - x0), ch);
    }
    const B = blank(); // 바닥의 활 (가로): 아래 흰 시위, 위로 휜 하늘색 활대
    for (let x = 43; x <= 52; x++) put(B, x, 41, 'X');
    for (let x = 44; x <= 51; x++) put(B, x, 39, 'x');
    put(B, 43, 40, 'v'); put(B, 52, 40, 'v');
    outline(B); over(g, B);
    return g;
  })();
  const f = [f0, f1, lie];
  return sd === 'left' ? [f[0], f[1], mirror(f[2])] : f;
}

// 사다리 오르기: 위에서 본 모습 2칸 (tools/chris_sprite/climb_top.js). 초록 모자 챙 둘레에 민트 띠가 보인다.
// 활은 등에 가로로 메고, 화살통의 깃털이 머리 위로 솟는다.
function climbFrames() {
  return climbTopFrames({
    map: { O: 'o', A: 'b', B: 'a', C: 'd', D: 'l', E: 'm', F: 'n', K: 'J', L: 'H', S: 'm' },
    headExtra: (g, put) => {
      const rows = ['....kkkk....', '...k....k...', '...k....k...', '....kkkk....'];
      rows.forEach((r, i) => [...r].forEach((ch, c) => { if (ch !== '.') put(g, 26 + c, 27 + i, ch); }));
    },
    weapon: (g, put, line) => {
      // 화살통: 등에 비스듬히, 깃털이 머리 위로
      for (const [x, y] of line(35, 38, 30, 23)) { put(g, x, y, 'u'); put(g, x + 1, y, 'U'); }
      put(g, 29, 20, 'f'); put(g, 30, 21, 'F'); put(g, 31, 20, 'f'); put(g, 30, 19, 'f'); put(g, 29, 22, 'F'); put(g, 31, 22, 'f'); put(g, 30, 22, 'g');
      // 활: 등 아래쪽을 가로지르는 활대와 시위
      for (const [x, y] of [[25, 38], [26, 37], [27, 37], [28, 36], [29, 36], [30, 36], [31, 36], [32, 36], [33, 36], [34, 36], [35, 37], [36, 37], [37, 38]]) put(g, x, y, 'v');
      put(g, 25, 39, 'x'); put(g, 37, 39, 'x');
      for (let x = 26; x <= 36; x++) put(g, x, 39, 'X');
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

// 초안 확인: 서 있는 오른쪽 첫 칸이 초안과 칸마다 같은지
{
  const want = blank(); stamp(want, DRAFT, D0);
  const got = frame(pose('right'));
  let diff = 0;
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (want[y][x] !== got[y][x]) { diff++; if (diff <= 10) console.log('다른 칸', x - OX, y - OY, want[y][x], got[y][x]); }
  console.log('초안과 다른 칸:', diff);
}

const info = { cell: [CW, CH], origin: [32, 41], directions: DIRS, animations: {} };
const all = {};
for (const [name, a] of Object.entries(ANIMS)) {
  const rows = DIRS.map((d) => a.frames(d).map(frame));
  all[name] = rows; sheet(rows, `charles_${name}.png`);
  info.animations[name] = { frames: rows[0].length, fps: a.fps, loop: a.loop, ...(a.hit !== undefined ? { hit_frame: a.hit } : {}) };
}
all.death = DIRS.map(deathFrames); sheet(all.death, 'charles_death.png');
info.animations.death = { frames: 3, fps: 6, loop: false };
all.climb = [climbFrames()]; sheet(all.climb, 'charles_climb.png');
info.animations.climb = { frames: 2, fps: 4, loop: true, directions: ['back'] };

// 얼굴 (스킬바·대화창): 앞모습 머리와 어깨 16x16
{
  const g = frame(pose('front', { noBow: true, noShadow: true }));
  const S = 16, x0 = OX + 4, y0 = OY + 2; const o = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const c = P[g[y0 + y][x0 + x]]; if (c) o.set(c, (y * S + x) * 4); }
  writePng(path.join(OUT, 'charles_portrait.png'), S, S, o);
}
fs.writeFileSync(path.join(OUT, 'charles_frames.json'), JSON.stringify(info, null, 2));
console.log('만듦:', Object.keys(all).join(', '), '→', OUT);
