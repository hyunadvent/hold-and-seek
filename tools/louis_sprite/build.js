// 루이 스프라이트 만들기 (사용자 초안: 오른쪽 모습, 앞쪽 손에 칼, 뒤쪽 팔에 빨간 방패).
// 부품을 나눠 그리고 동작마다 겹친다: 그림자 → 몸(투구·몸통·방패) → 칼 쥔 팔·손 → 칼.
// 칼은 "쥔 곳"(손)과 방향으로 놓는다. 오른쪽 모습의 칼은 초안 그대로의 틀이고, 위·아래는 그 틀을 90도 돌린다.
// 칸 64x48 (크리스·멀린과 같다), 발밑 가운데가 기준점 (x 32, y 41). 왼쪽은 오른쪽을 뒤집는다.
// 부품 좌표 = 초안 좌표 그대로 (초안 칸 69px, 몸 가운데 x 11, 그림자 20~22줄).
const fs = require('fs');
const path = require('path');
const { writePng } = require('../chris_sprite/png');
const P = require('./louis_pal');
const { climbTopFrames } = require('../chris_sprite/climb_top');

const CW = 64, CH = 48;
const OX = 20, OY = 21; // 부품 좌표 → 칸 좌표 (20줄 = 발밑 41)
const OUT = path.join(__dirname, '..', '..', 'assets', 'characters', 'louis');
fs.mkdirSync(OUT, { recursive: true });

// ---------- 격자 도구 ----------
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
const getL = (g, x, y) => (inside(x + OX, y + OY) ? g[y + OY][x + OX] : '.');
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

// ---------- 부품: 몸 (투구·몸통·방패·다리). 2~19줄 ----------
// 오른쪽 = 초안 그대로 (칼 쥔 손과 칼은 따로 그린다).
const RIGHT = [
  '......ooo',              // 2  깃털 끝
  '.....oPPPo',             // 3
  '...ooPPQQQoooo',         // 4
  '..oPPQQQbmmmlmo',        // 5
  '...ooQobnmbbbbbo',       // 6  이마 띠
  '.....ookmbmmmlmo',       // 7
  '......okbmomoloo',       // 8  얼굴 가리개 틈
  '......oknnonoloo',       // 9
  '......oknnonoloo',       // 10
  '....oooooknnnmno',       // 11
  '...okxmmfoooooo',        // 12 방패 윗테
  '...okrrrmoaakao',        // 13
  '...okrrrmoakfak',        // 14
  '...okrormokmlmo',        // 15 방패 가운데 검은 점
  '...okrrrmobbbbo',        // 16 허리띠
  '...okrrrxondDnm',        // 17
  '...okkknkodoodo',        // 18 다리
  '....ooooobo.obo',        // 19 장화 (가운데 빈칸은 그림자)
];
// 앞: 새로 그린다. 가운데는 x 11.5 (두 칸 사이)이고 몸은 좌우 대칭이다.
//  - 투구는 오른쪽 모습과 같은 너비(10칸). 얼굴 가리개는 가운데 밝은 두 줄을 사이에 둔 틈 두 줄.
//  - 칼은 오른손(화면 왼쪽)에 세워 들고, 방패는 왼팔(화면 오른쪽)에 비스듬히 보인다 (방패는 따로 그린다).
const FRONT = [
  '..........oooo',         // 2
  '.........oPPPQo',        // 3
  '........ooPPQQoo',       // 4
  '.......onmmlmmmno',      // 5
  '.......obbbbbbbbo',      // 6
  '.......oknmlmmnko',      // 7
  '.......okmollomko',      // 8
  '.......oknollonko',      // 9
  '.......oknollonko',      // 10
  '.......oonnmmnnoo',      // 11
  '........oooooooo',       // 12
  '.......oaaakkaaao',      // 13
  '.......oaakffkaao',      // 14
  '.......oakmllmkao',      // 15
  '.......obbbbbbbbo',      // 16
  '.......oadDaaDdao',      // 17
  '.......ooodoodooo',      // 18
  '.........oboobo',        // 19
];
// 뒤: 앞과 같은 틀을 뒤에서 본 모습. 얼굴 가리개 없이 투구 뒤통수, 몸통은 가슴 무늬 없이 등.
const BACK = [
  '..........oooo',         // 2
  '.........oQPPPo',        // 3
  '........ooQQPPoo',       // 4
  '.......onmmmlmmno',      // 5
  '.......obbbbbbbbo',      // 6
  '.......onmmmmmmno',      // 7
  '.......onmmlmmmno',      // 8
  '.......onnmmmmnno',      // 9
  '.......oknnmmnnko',      // 10
  '.......ookknnkkoo',      // 11
  '........oooooooo',       // 12
  '.......oaaaaaaaao',      // 13
  '.......oakaaaakao',      // 14
  '.......oakaffakao',      // 15
  '.......obbbbbbbbo',      // 16
  '.......oadDaaDdao',      // 17
  '.......ooodoodooo',      // 18
  '.........oboobo',        // 19
];
const BODY = { right: RIGHT, front: FRONT, back: BACK };
// 발 (다리 칸 18줄, 장화 칸 19줄). 걸을 때 든 발은 장화가 다리 자리로 올라간다.
const FEET = { right: [[10, 9], [13, 13]], front: [[10, 10], [13, 13]], back: [[10, 10], [13, 13]] };
// 그림자 19~22줄. 오른쪽 = 초안 그대로, 앞·뒤는 좌우 대칭.
const SHADOW = {
  right: ['...........c...ccc', '....ccccccccccccccc', '.....ccccccccccccc', '.......ccccccccc'],
  front: ['.......cccccccccc', '....cccccccccccccccc', '.....cccccccccccccc', '.......cccccccccc'],
};
SHADOW.back = SHADOW.front;

// 방패: 앞모습은 화면 오른쪽(왼팔)에 비스듬히(앞면이 좁게), 뒷모습은 화면 왼쪽에 안쪽 면(손잡이 띠).
const SHIELD_FRONT = ['oooooo', 'okrrmo', 'okrrmo', 'okormo', 'okrrmo', 'okrrxo', 'okkkno', 'oooooo']; // 12~19줄, x 15~20
const SHIELD_INNER = ['oooooo', 'oknnmo', 'obbbbo', 'oknnmo', 'oknnmo', 'obbbbo', 'okkkko', 'oooooo']; // 12~19줄, x 3~8
const SHIELD_FACE = ['oooooo', 'okrrro', 'okrrmo', 'okromo', 'okrrmo', 'okrrmo', 'okkkko', 'oooooo']; // 등에 멘 방패 (사다리)

// ---------- 칼: 오른쪽을 가리키는 틀 (초안 그대로). 좌표는 손 기준 (dx, dy) ----------
// 손잡이 금(1칸 x 4줄) 오른쪽으로 날 2줄(위 밝은 날, 아래 어두운 날)과 위아래 윤곽.
const SWORD = [];
{
  const S = (dx, dy, ch) => SWORD.push([dx, dy, ch]);
  S(1, -2, 'o'); S(1, 3, 'o');
  S(1, -1, 'g'); S(1, 0, 'g'); S(1, 1, 'g'); S(1, 2, 'g');
  for (let k = 2; k <= 11; k++) S(k, -1, 'o');
  for (let k = 2; k <= 10; k++) S(k, 2, 'o');
  const top = 'SSSSSWSSWW';
  [...top].forEach((ch, i) => S(2 + i, 0, ch)); S(12, 0, 'o');
  for (let k = 2; k <= 10; k++) S(k, 1, k <= 5 ? 'A' : 'V'); S(11, 1, 'o');
}
// 방향: right = 틀 그대로, up = 반시계 90도, down = 시계 90도, left = 좌우 뒤집기
const ROT = {
  right: (dx, dy) => [dx, dy],
  up: (dx, dy) => [dy, -dx],
  down: (dx, dy) => [-dy, dx],
  left: (dx, dy) => [-dx, dy],
};
// 비스듬한 칼 (sx, sy = ±1): 밝은 날과 어두운 날을 계단으로 붙이고, 손잡이 금은 날과 수직. len = 날 길이.
function swordDiag(L, hx, hy, sx, sy, len = 9) {
  const cx = hx + sx, cy = hy + sy; // 손잡이 금: 날과 수직으로 3칸
  for (const t of [-1, 0, 1]) putL(L, cx + t * sx, cy - t * sy, 'G');
  for (let k = 2; k <= len; k++) { // 밝은 날, 그 아래 칸에 어두운 날
    const x = hx + k * sx, y = hy + k * sy;
    putL(L, x, y, k % 4 === 3 ? 'W' : 'S');
    putL(L, x, y + 1, k <= 5 ? 'A' : 'V');
  }
}
function sword(g, hx, hy, dir, o = {}) {
  const L = blank();
  if (Array.isArray(dir)) swordDiag(L, hx, hy, dir[0], dir[1], o.len);
  else for (const [dx, dy, ch] of SWORD) { const [a, b] = ROT[dir](dx, dy); if (!o.maxY || hy + b <= o.maxY) putL(L, hx + a, hy + b, ch); }
  if (Array.isArray(dir)) outline(L);
  if (o.maxY !== undefined) for (let y = o.maxY + 1 + OY; y < CH; y++) L[y] = Array(CW).fill('.');
  return over(g, L);
}
// 칼 쥔 손: 쇠 장갑 1칸 + 아래 어두운 1칸. 어깨에서 손까지 팔(남색 갑옷)을 잇는다.
function hand(g, sx, sy, hx, hy) {
  const A = blank();
  if (sx !== null) for (const [x, y] of line(sx, sy, hx, hy)) { putL(A, x, y, 'a'); putL(A, x, y + 1, 'k'); }
  putL(A, hx, hy, 'm'); putL(A, hx, hy + 1, 'k');
  outline(A);
  return over(g, A);
}

// ---------- 방향별 기본 자세 ----------
// 오른쪽: 손이 몸 앞 (15, 15), 칼은 앞으로 (초안). 어깨에서 이어지는 팔은 몸에 가려 보이지 않는다.
// 앞: 오른손(화면 왼쪽)이 (4, 16)에서 칼을 세워 든다. 뒤: 오른손은 화면 오른쪽 (19, 16).
const BASE = {
  right: { hand: [15, 15], shoulder: null, sword: 'right' },
  front: { hand: [4, 16], shoulder: [7, 13], sword: 'up' },
  back: { hand: [19, 16], shoulder: [16, 13], sword: 'up' },
};

// 몸 격자를 만든다: body = 몸 전체 이동, squat = 숨쉬기 (위 몸이 1칸 내려오고 다리는 그대로), lift = 든 발 번호
function bodyLayer(d, o = {}) {
  const B = blank();
  stamp(B, BODY[d], 2, o.body ? o.body[0] : 0, o.body ? o.body[1] : 0);
  if (d !== 'right' && !o.noShield) { // 방패 (앞·뒤 모습만 따로)
    if (d === 'front') stamp(B, SHIELD_FRONT, 12, 15 + (o.body ? o.body[0] : 0), o.body ? o.body[1] : 0);
    else stamp(B, SHIELD_INNER, 12, 3 + (o.body ? o.body[0] : 0), o.body ? o.body[1] : 0);
  }
  const dy0 = o.body ? o.body[1] : 0, dx0 = o.body ? o.body[0] : 0;
  for (const i of o.lift || []) { // 든 발: 장화가 다리 자리로 올라가고 그 아래는 빈다
    const [lx, bx] = FEET[d][i];
    putL(B, bx + dx0, 19 + dy0, '.'); putL(B, lx + dx0, 18 + dy0, 'b');
    if (getL(B, bx + dx0 - 1, 19 + dy0) === 'o' && bx !== lx) putL(B, bx + dx0 - 1, 19 + dy0, 'o');
  }
  if (o.squat) { // 2~16줄을 1칸 내린다 (17줄이 겹쳐 사라지고, 18·19줄 다리는 그대로)
    for (let y = 16 + OY; y >= 2 + OY; y--) B[y + 1] = [...B[y]];
    B[2 + OY] = Array(CW).fill('.');
  }
  return B;
}

function pose(dir, o = {}) {
  const d = dir === 'left' ? 'right' : dir;
  const b = BASE[d], bd = o.body || [0, 0], sq = o.squat ? 1 : 0;
  return {
    dir, d, body: bd, squat: o.squat, noShield: o.noShield, lift: o.lift || [], flash: o.flash, noShadow: o.noShadow, noSword: o.noSword,
    hand: o.hand || [b.hand[0] + bd[0], b.hand[1] + bd[1] + sq],
    shoulder: b.shoulder && [b.shoulder[0] + bd[0], b.shoulder[1] + bd[1] + sq],
    sword: o.sword || b.sword, len: o.len, maxY: o.maxY, shout: o.shout,
  };
}

// 도발의 함성: 투구 둘레에 외침 줄 (노랑·흰색). k = 0, 1 번갈아 크기가 바뀐다.
function shout(g, d, k) {
  const L = blank();
  const marks = d === 'right'
    ? [[17, 5], [18, 4], [17, 8], [19, 8], [17, 11], [18, 12]]
    : [[5, 5], [4, 4], [4, 8], [3, 8], [18, 5], [19, 4], [19, 8], [20, 8]];
  marks.forEach(([x, y], i) => putL(L, x + (k && d === 'right' ? 1 : 0), y, i % 2 ? 'Z' : 'Y'));
  if (k) marks.forEach(([x, y]) => { if (d === 'right') putL(L, x + 2, y, 'Y'); });
  return over(g, L);
}

// ---------- 한 칸 그리기 ----------
function frame(p) {
  let g = blank();
  if (!p.noShadow) stamp(g, SHADOW[p.d], 19);
  over(g, bodyLayer(p.d, p));
  if (!p.noSword) {
    const [hx, hy] = p.hand;
    if (p.d === 'right') { // 오른쪽: 손이 몸 앞으로 나오면 그 사이를 팔로 잇는다
      if (hx > 15 + p.body[0]) hand(g, 15 + p.body[0], hy, hx, hy); else hand(g, null, 0, hx, hy);
      // 초안의 손 위아래 윤곽
      putL(g, hx, hy - 1, 'o'); putL(g, hx, hy + 2, 'o');
    } else hand(g, p.shoulder[0], p.shoulder[1], hx, hy);
    sword(g, hx, hy, p.sword, { len: p.len, maxY: p.maxY });
  }
  if (p.shout !== undefined) shout(g, p.d, p.shout);
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'Z')));
  if (p.dir === 'left') g = mirror(g);
  return g;
}
// 뒷모습은 칼과 팔을 앞모습의 좌우 뒤집기로 쓴다 (칼 방향 'up'은 그대로라 밝은 날이 바깥쪽에 온다)

// ---------- 동작 ----------
const DIRS = ['front', 'left', 'right', 'back'];
const side = (d) => d === 'left' || d === 'right';
const ANIMS = {
  // 서기: 2칸. 둘째 칸은 숨을 쉬듯 윗몸이 1칸 내려온다.
  idle: { fps: 3, loop: true, frames: (d) => [pose(d), pose(d, { squat: true })] },
  // 걷기: 4칸. 발을 번갈아 들고, 지나가는 칸에서 몸이 1칸 올라간다.
  walk: {
    fps: 8, loop: true, frames: (d) => [
      pose(d, { lift: [1] }), pose(d, { body: [0, -1] }), pose(d, { lift: [0] }), pose(d, { body: [0, -1] }),
    ],
  },
  // 기본 공격 (찌르기): 4칸. 칼을 당겼다가 앞으로 찌르고(맞는 순간 = 2번째 칸) 돌아온다.
  // 앞·뒤: 칼을 들어 올렸다가 바깥 아래로 비스듬히 벤다.
  attack: {
    fps: 10, loop: false, hit: 2, frames: (d) => {
      if (side(d)) return [
        pose(d, { body: [-1, 0], hand: [13, 15] }),
        pose(d, { body: [1, 0], hand: [18, 15] }),
        pose(d, { body: [1, 0], hand: [19, 15] }),
        pose(d),
      ];
      const h = BASE[d].hand, s = d === 'front' ? -1 : 1;
      return [
        pose(d, { body: [0, 1], hand: [h[0], h[1] - 2] }),
        pose(d, { hand: [h[0] + s, h[1] - 2], sword: [s, -1], len: 9 }),
        pose(d, { hand: [h[0] + s, h[1]], sword: [s, 1], len: 7, maxY: 19 }),
        pose(d),
      ];
    },
  },
  // 스킬 "도발의 함성": 6칸. 칼을 높이 들고 외친다 (투구 둘레에 외침 줄).
  skill: {
    fps: 8, loop: false, hit: 2, frames: (d) => {
      const up = side(d) ? { hand: [15, 11], sword: 'up' } : { hand: [BASE[d].hand[0], BASE[d].hand[1] - 4] };
      return [
        pose(d, { squat: true }),
        pose(d, { ...up, hand: [up.hand[0], up.hand[1] + 2] }),
        pose(d, { body: [0, -1], ...up, shout: 0 }),
        pose(d, { body: [0, -1], ...up, shout: 1 }),
        pose(d, { body: [0, -1], ...up, shout: 0 }),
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
// 뒷모습 칼·팔: 앞모습과 좌우가 반대 (BASE.back). 비스듬한 칼 방향의 가로 부호는 attack에서 s로 맞춘다.

// 쓰러짐: 옆모습 3칸 (휘청 → 무릎 꿇고 칼을 땅에 짚음 → 누움). 앞·뒤 방향은 옆모습을 쓴다.
function deathFrames(d) {
  const sd = d === 'left' ? 'left' : 'right';
  const f0 = frame(pose(sd, { body: [-1, 0], flash: true }));
  const f1 = frame(pose(sd, { body: [-1, 2], hand: [15, 16], sword: [1, 1], len: 6, maxY: 20 }));
  const lie = (() => { // 몸을 반시계로 90도 돌려 눕힌다 (머리가 뒤쪽). 칼은 옆 바닥에 떨어진다.
    const s = frame(pose('right', { noSword: true, noShadow: true }));
    const g = blank();
    stamp(g, ['.cccccccccccccccccccccccc.', 'cccccccccccccccccccccccccc', '.cccccccccccccccccccccccc.'], 19, -8, 0);
    const x0 = OX + 2, x1 = OX + 15, y0 = OY + 2, y1 = OY + 19;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const ch = s[y][x]; if (ch === '.' || ch === 'c') continue;
      put(g, OX - 6 + (y - y0), 41 - (x - x0), ch);
    }
    const S = blank(); // 바닥에 떨어진 칼 (가로, 날 1줄)
    put(S, OX + 13, 41, 'G'); put(S, OX + 13, 40, 'G');
    for (let x = OX + 14; x <= OX + 23; x++) put(S, x, 41, x === OX + 19 ? 'W' : 'S');
    outline(S); over(g, S);
    return g;
  })();
  const f = [f0, f1, lie];
  return sd === 'left' ? [f[0], f[1], mirror(f[2])] : f;
}

// 사다리 오르기: 위에서 본 모습 2칸 (tools/chris_sprite/climb_top.js). 투구 위로 붉은 깃털이 앞뒤로 뻗는다.
// 방패는 등에 메고(머리 아래로 붉은 방패가 보인다), 칼자루가 머리 위로 솟는다.
function climbFrames() {
  return climbTopFrames({
    map: { O: 'o', A: 'l', B: 'm', C: 'n', D: 'f', E: 'm', F: 'n', K: 'l', L: 'f', S: 'f' },
    headExtra: (g, put) => { for (let y = 25; y <= 33; y++) { put(g, 31, y, 'P'); put(g, 32, y, y < 29 ? 'P' : 'Q'); } put(g, 31, 34, 'Q'); put(g, 32, 34, 'Q'); },
    weapon: (g, put, line) => {
      for (const [x, y] of line(27, 41, 35, 22)) put(g, x, y, y < 25 ? 'g' : (x % 2 ? 'S' : 'A'));
      put(g, 34, 24, 'G'); put(g, 35, 24, 'G'); put(g, 36, 24, 'G'); put(g, 35, 21, 'G');
      // 방패: 둥근 붉은 방패, 쇠 테
      const rows = ['..ffffff..', '.frrrrrrf.', 'frrrrrrrrf', 'frrrffrrrf', 'frrrrrrrdf', '.frrrrrdf.', '..ffffff..'];
      rows.forEach((r, i) => [...r].forEach((ch, c) => { if (ch !== '.') put(g, 27 + c, 33 + i, ch); }));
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

// 뒷모습의 칼·팔은 앞모습을 좌우로 뒤집어 그린다 (몸은 BACK 그대로)
const frameAny = (p) => {
  if (p.d !== 'back' || p.noSword) return frame(p);
  const body = frame({ ...p, noSword: true, shout: undefined });
  const fp = { ...p, dir: 'front', d: 'front', noShadow: true };
  fp.hand = [23 - p.hand[0], p.hand[1]];
  fp.shoulder = p.shoulder && [23 - p.shoulder[0], p.shoulder[1]];
  if (Array.isArray(p.sword)) fp.sword = [-p.sword[0], p.sword[1]];
  const L = blank();
  const [hx, hy] = fp.hand; hand(L, fp.shoulder[0], fp.shoulder[1], hx, hy); sword(L, hx, hy, fp.sword, { len: fp.len, maxY: fp.maxY });
  // 좌우 뒤집기: 부품 x 11.5 축 = 칸 x 31.5 축
  const M = mirror(L);
  let g = over(body, M);
  if (p.shout !== undefined) shout(g, 'back', p.shout);
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'Z')));
  return g;
};

const info = { cell: [CW, CH], origin: [32, 41], directions: DIRS, animations: {} };
const all = {};
for (const [name, a] of Object.entries(ANIMS)) {
  const rows = DIRS.map((d) => a.frames(d).map(frameAny));
  all[name] = rows; sheet(rows, `louis_${name}.png`);
  info.animations[name] = { frames: rows[0].length, fps: a.fps, loop: a.loop, ...(a.hit !== undefined ? { hit_frame: a.hit } : {}) };
}
all.death = DIRS.map(deathFrames); sheet(all.death, 'louis_death.png');
info.animations.death = { frames: 3, fps: 6, loop: false };
all.climb = [climbFrames()]; sheet(all.climb, 'louis_climb.png');
info.animations.climb = { frames: 2, fps: 4, loop: true, directions: ['back'] };

// 얼굴 (스킬바·대화창): 앞모습 투구 16x16
{
  const g = frame(pose('front', { noSword: true, noShadow: true, noShield: true }));
  const S = 16, x0 = OX + 4, y0 = OY + 2; const o = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const c = P[g[y0 + y][x0 + x]]; if (c) o.set(c, (y * S + x) * 4); }
  writePng(path.join(OUT, 'louis_portrait.png'), S, S, o);
}
fs.writeFileSync(path.join(OUT, 'louis_frames.json'), JSON.stringify(info, null, 2));
module.exports = { frame, pose, all };
console.log('만듦:', Object.keys(all).join(', '), '→', OUT);
