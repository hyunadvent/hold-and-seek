// 크리스 스프라이트 만들기. 멀린의 틀(몸 3방향, 발, 팔, 그림자)을 그대로 쓰고 색과 들고 있는 것(깃발)만 바꾼다.
// 멀린 오른쪽 모습 = 사용자 초안 그대로이고, 모든 영웅의 기초다 (tools/merlin_sprite 참고).
// 부품을 나눠 그리고 동작마다 겹친다: 그림자 → 몸(머리·몸통·안 쓰는 팔) → 발 → 깃발 → 깃발 쥔 팔·손.
// 깃발은 "쥔 곳"(손)과 "깃대 위 끝"으로 놓는다. 손 위치와 끝 방향만 바꾸면 새 자세가 된다.
// 칸 64x48, 발밑 가운데가 기준점 (x 32, y 41). 왼쪽은 오른쪽을 뒤집는다.
// 부품 좌표: 몸 가운데가 x 10, 발밑 윤곽이 y 24.
// 글자는 멀린과 같고 색만 크리스 것 (chris_pal.js): 머리 금발, 옷은 금빛 갑옷, 지팡이 자리에 깃발.
const fs = require('fs');
const path = require('path');
const { writePng } = require('./png');
const P = require('./chris_pal');

const CW = 64, CH = 48;
const OX = 22, OY = 17; // 부품 좌표 → 칸 좌표
const OUT = path.join(__dirname, '..', '..', 'assets', 'characters', 'chris');
fs.mkdirSync(OUT, { recursive: true });


// ---------- 격자 도구 (크리스와 같다) ----------
const blank = () => Array.from({ length: CH }, () => Array(CW).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH;
function stamp(g, rows, y0, dx = 0, dy = 0) {
  rows.forEach((r, i) => [...r].forEach((ch, x) => {
    const X = x + OX + dx, Y = y0 + i + OY + dy;
    if (ch !== '.' && inside(X, Y)) g[Y][X] = ch;
  }));
}
function put(g, x, y, ch) { if (inside(x, y)) g[y][x] = ch; }
const putL = (g, x, y, ch) => put(g, x + OX, y + OY, ch); // 부품 좌표로 찍기
function outline(g, skip = 'oc') { // 부품 둘레의 빈칸(상하좌우)에 윤곽을 두른다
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

// ---------- 부품: 몸 (머리·몸통·깃발을 쥐지 않은 팔). 4~23줄 ----------
// 23줄은 옷자락 아래 윤곽이고, 발이 나올 자리는 비워 둔다 (발은 feet가 그린다).
// 멀린 초안 = 오른쪽 모습 (몸이 오른쪽으로 살짝 돌아 있고, 앞쪽 손이 화면 오른쪽에서 깃발을 쥔다).
const RIGHT = [
  '.........oooo.......', // 4
  '.......oojhhho......', // 5
  '......ohhhjhhho.....', // 6
  '.....ohhhhhjHhHo....', // 7
  '....ojhhhhhhjjhHo...', // 8
  '....ojjhhjHhjthho...', // 9
  '....ojjhjhhjttjho...', // 10
  '....ojjhjjjttttjo...', // 11
  '....ojsjteettetjo...', // 12
  '....ojttswgssgsoo...', // 13
  '.....oojtssssstoo...', // 14
  '.......oootttoo.....', // 15
  '......onmlomolo.....', // 16
  '.....onnoolhlono....', // 17
  '....ommonnhjhnom....', // 18  뒤쪽 팔(늘어뜨림)과 앞쪽 소매 시작
  '....osuonnjojnon....', // 19  앞쪽 소매가 손 옆까지 (초안)
  '....ostonllnlnoo....', // 20
  '.....oonnllnlno.....', // 21
  '......onllnnolo.....', // 22
  '......ooo.oo.oo.....', // 23  발 자리: 9, 12
];
// 앞: 새로 그린다. 가운데는 x 9.5 (두 칸 사이)이고 좌우 대칭이다.
//  - 얼굴은 오른쪽 모습보다 한 칸 좁고(12칸), 두 눈 사이가 두 칸이다. 눈동자는 안쪽 (앞을 보는 느낌).
//  - 얼굴은 밝은 피부(s) 위주, 그늘(t)은 가장자리에만.
//  - 다리는 오른쪽 모습처럼 옷자락 너비 그대로 이어지고, 가운데 어두운 두 칸으로 나뉜다. 깃발은 화면 왼쪽 손, 오른쪽 팔은 늘어뜨린다.
const FRONT = [
  '........oooo........', // 4
  '......oohhhhoo......', // 5
  '.....ohhhjhhjho.....', // 6
  '....ohhHhhhhHhho....', // 7
  '....ojhhhhhhhhjo....', // 8
  '....ojhhjhhjhhjo....', // 9
  '....ojjhtjjthjjo....', // 10
  '....ojjtsssstjjo....', // 11
  '....ojseesseesjo....', // 12
  '....ojswgssgwsjo....', // 13
  '.....ojtsssstjo.....', // 14
  '.......oottoo.......', // 15
  '......onmllmno......', // 16
  '.....onnohhonno.....', // 17  넥타이 매듭
  '....ommonjjnommo....', // 18
  '....ommonnnnouso....', // 19  오른쪽(화면) 손
  '....oomonllnotso....', // 20
  '.....oonnllnnoo.....', // 21
  '......onlnnlno......', // 22  옷자락 아래 다리: 가운데 어두운 두 칸이 다리 사이 (오른쪽 모습처럼 너비가 이어진다)
  '......oo.oo.oo......', // 23  발 자리: 8, 11
];
// 뒤: 앞과 같은 틀(가운데 x 9.5, 머리 12칸)을 뒤에서 본 모습. 머리카락만 보이고 넥타이·옷깃 트임이 없다.
// 몸통은 앞을 좌우로 뒤집은 것: 늘어뜨린 팔이 화면 왼쪽, 깃발 쥔 손이 화면 오른쪽.
const BACK = [
  '........oooo........', // 4
  '......oohhhhoo......', // 5
  '.....ohhhjhhjho.....', // 6
  '....ohhHhhhhHhho....', // 7
  '....ojhhhhhhhhjo....', // 8
  '....ojhhjhhjhhjo....', // 9
  '....ojhjhhhhjhjo....', // 10
  '....ojjhjhhjhjjo....', // 11
  '....ojjjhjjhjjjo....', // 12
  '....oojjjhhjjjoo....', // 13
  '.....oojjjjjjoo.....', // 14
  '.......oojjoo.......', // 15  목덜미 머리카락
  '......onmllmno......', // 16
  '.....onnmmmmnno.....', // 17
  '....ommonmmnommo....', // 18
  '....osuonnnnommo....', // 19  왼쪽(화면) 손
  '....ostonllnomoo....', // 20
  '.....oonnllnnoo.....', // 21
  '......onlnnlno......', // 22
  '......oo.oo.oo......', // 23  발 자리: 8, 11
];
// 크리스: 몸통(16줄~)의 넥타이 자리(h, j)는 어두운 목·가슴 띠(N, M)로
const torso = (rows) => rows.map((r, i) => (i >= 12 ? r.replace(/h/g, 'N').replace(/j/g, 'M') : r));
const BODY = { front: torso(FRONT), right: torso(RIGHT), back: torso(BACK) };
const FEET = { front: [8, 11], right: [9, 12], back: [8, 11] };
const SHADOW = ['.....c.........c....', '.....ccccccccccc....', '...ccccccccccccccc..', '....ccccccccccccc...', '......ccccccccc.....']; // 23~27줄 (초안)

// 발: 옷자락 아래 1칸. lift인 발은 옷 속에 들어가 보이지 않는다 (그 자리는 윤곽).
// 발 아래(24줄): 보통 윤곽. 오른쪽 모습은 초안 그대로 앞쪽 발이 한 칸 더 내려오고(회색), 둘레 윤곽이 빗살처럼 놓인다.
// 앞·뒤: 두 발 모두 한 칸 더 내려오고(회색), 발 사이와 바깥에 윤곽 (오른쪽 모습의 앞쪽 발과 같은 모양).
const FOOT_BELOW = { right: ['o', 'l'], front: ['l', 'l'], back: ['l', 'l'] };
const UNDER = { right: [7, 11, 13], front: [7, 9, 10, 12], back: [7, 9, 10, 12] };
function feet(g, dir, lift = []) {
  const F = blank();
  FEET[dir].forEach((x, i) => putL(F, x, 23, lift.includes(i) ? 'o' : 'n'));
  FEET[dir].forEach((x, i) => { if (!lift.includes(i)) putL(F, x, 24, (FOOT_BELOW[dir] || [])[i] || 'o'); });
  for (const x of UNDER[dir] || []) putL(F, x, 24, 'o');
  return over(g, F);
}

// ---------- 깃발: grip = 쥔 곳, tip = 쥔 곳에서 깃대 위 끝까지, below = 쥔 곳 아래 길이 ----------
// 깃대 위 끝에 금 장식 두 칸. 천은 깃대 끝 두 칸 아래부터, 줄마다 그 높이의 깃대 옆에 붙는다.
// side = 천이 펼쳐지는 쪽 (+1 오른쪽). cloth = 천 모양 (a, b, c를 번갈아 쓰면 펄럭인다).
const CLOTH = {
  a: ['RR', 'RRRR', 'RRRRRS', 'RRRRRRSS', 'RRRRRTSSRR', 'RRRRTSSRRRS', 'SRRRTSRRRS', 'SSRTSSRSS', 'SSTS..SS', '.SS....S'],
  b: ['RRR', 'RRRRRR', 'RRRRRRRR', 'RRRRRTRRRS', 'RRRRTSRRRSS', 'SRRTSSRRSSS', 'SSRTSRRS.SS', '.STSS.SS..S', '..SS......'],
  c: ['R', 'RRR', 'RRRRR', 'RRRRRRS', 'RRRRRTSRR', 'RRRTSSRRRS', 'SRRTSRRRSS', 'SSTSSRRSS', '.SSS.SSS', '..S....S'],
};
function flag(g, gx, gy, tdx, tdy, side, o = {}) {
  const F = blank();
  const len = Math.hypot(tdx, tdy), below = o.below ?? 6;
  const ux = tdx / len, uy = tdy / len;
  const tx = gx + tdx, ty = gy + tdy;
  const bx = Math.round(gx - ux * below), by = Math.round(gy - uy * below);
  const up = line(tx, ty, gx, gy), down = line(gx, gy, bx, by).slice(1);
  // 깃대 색: 손 위와 손 바로 아래는 나무, 그 아래는 어두운 나무, 아래 끝은 금 (시안)
  up.forEach(([x, y]) => putL(F, x, y, 'p'));
  down.forEach(([x, y], i) => putL(F, x, y, i === down.length - 1 ? 'F' : i < 1 ? 'p' : 'q'));
  for (const k of [1, 2]) putL(F, tx + Math.round(ux * k), ty + Math.round(uy * k), 'F');
  const pole = [...up, ...down];
  const poleAt = (y) => {
    const xs = pole.filter((p) => p[1] === y).map((p) => p[0]);
    return xs.length ? (side > 0 ? Math.max(...xs) : Math.min(...xs)) : null;
  };
  CLOTH[o.cloth || 'a'].forEach((r, i) => {
    const y = ty + 2 + i, px = poleAt(y); if (px === null) return;
    [...r].forEach((ch, j) => { if (ch !== '.') putL(F, px + side * (1 + j), y, ch); });
  });
  outline(F);
  return over(g, F);
}

// ---------- 깃발 쥔 팔: 어깨 → 손. 손은 2x2 (깃대 칸과 몸 쪽 옆 칸) ----------
function arm(g, sx, sy, gx, gy, hs) {
  const A = blank();
  for (const [x, y] of line(sx, sy, gx - hs, gy)) putL(A, x, y, 'm');
  putL(A, gx - hs, gy, 't'); putL(A, gx, gy, 's'); putL(A, gx - hs, gy + 1, 'u'); putL(A, gx, gy + 1, 't');
  // 팔 윤곽은 갑옷(n) 위와 손 아래 깃대 위에는 그리지 않는다 (멀린과 같다)
  outline(A);
  const below = gy + 1 + OY;
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    if (A[y][x] !== 'o') continue;
    if (g[y][x] === 'n' || ('pqF'.includes(g[y][x]) && y > below)) A[y][x] = '.';
  }
  return over(g, A);
}

// ---------- 방향별 기본 자세 ----------
// 오른쪽: 앞쪽 손(화면 오른쪽)이 깃대를 세워 쥐고, 천은 앞(오른쪽)으로. 깃대는 머리 위(1줄)부터 발밑(24줄)까지.
// 앞: 깃발 쥔 손이 화면 왼쪽, 천은 바깥(왼쪽). 뒤: 깃발 쥔 손이 화면 오른쪽, 천은 바깥(오른쪽).
const BASE = {
  front: { shoulder: [5, 18], grip: [2, 19], tip: [0, -18], below: 5, side: -1, hs: -1 },
  right: { shoulder: [15, 18], grip: [17, 18], tip: [0, -17], below: 6, side: 1, hs: 1 },
  back: { shoulder: [14, 18], grip: [17, 19], tip: [0, -18], below: 5, side: 1, hs: 1 },
};
function pose(dir, o = {}) {
  const d = dir === 'left' ? 'right' : dir;
  const b = BASE[d], bd = o.body || [0, 0];
  return {
    dir, body: bd, lift: o.lift || [], flash: o.flash, noShadow: o.noShadow, noFlag: o.noFlag,
    shoulder: [b.shoulder[0] + bd[0], b.shoulder[1] + bd[1]],
    grip: o.grip || [b.grip[0] + bd[0], b.grip[1] + bd[1]],
    tip: o.tip || b.tip, side: o.side ?? b.side, hs: b.hs, cloth: o.cloth, below: o.below ?? b.below,
  };
}

// ---------- 한 칸 그리기 ----------
function frame(p) {
  let g = blank();
  if (!p.noShadow) stamp(g, SHADOW, 23);
  const d = p.dir === 'left' ? 'right' : p.dir;
  const B = blank(); stamp(B, BODY[d], 4, p.body[0], p.body[1]); over(g, B);
  feet(g, d, p.lift);
  if (!p.noFlag) {
    flag(g, p.grip[0], p.grip[1], p.tip[0], p.tip[1], p.side, { cloth: p.cloth, below: p.below });
    arm(g, p.shoulder[0], p.shoulder[1], p.grip[0], p.grip[1], p.hs);
  }
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'W')));
  if (p.dir === 'left') g = mirror(g);
  return g;
}

// ---------- 동작 ----------
const DIRS = ['front', 'left', 'right', 'back'];
const side = (d) => d === 'left' || d === 'right';
const ANIMS = {
  // 서기: 2칸. 둘째 칸은 몸이 1칸 내려가고 천이 살짝 흔들린다.
  idle: { fps: 3, loop: true, frames: (d) => [pose(d), pose(d, { body: [0, 1], cloth: 'c' })] },
  // 걷기: 4칸. 발을 번갈아 내딛고, 지나가는 칸에서 몸이 1칸 올라간다. 천이 펄럭인다.
  walk: {
    fps: 8, loop: true, frames: (d) => [
      pose(d, { lift: [1], cloth: 'a' }), pose(d, { body: [0, -1], cloth: 'b' }),
      pose(d, { lift: [0], cloth: 'c' }), pose(d, { body: [0, -1], cloth: 'b' }),
    ],
  },
  // 기본 공격: 4칸. 깃발을 뒤로 당겼다가 앞으로 내지르고(맞는 순간 = 2번째 칸) 돌아온다.
  attack: {
    fps: 10, loop: false, hit: 2, frames: (d) => {
      if (side(d)) return [
        pose(d, { body: [-1, 0], grip: [15, 19], tip: [-2, -17], cloth: 'b' }),
        pose(d, { body: [1, 0], grip: [19, 17], tip: [10, -13], below: 5, cloth: 'b' }),
        pose(d, { body: [1, 0], grip: [19, 17], tip: [12, -9], below: 5, cloth: 'c' }),
        pose(d),
      ];
      const b = BASE[d], s = b.side;
      return [
        pose(d, { body: [0, 1], grip: [b.grip[0], b.grip[1] + 1], cloth: 'b' }),
        pose(d, { body: [0, -1], grip: [b.grip[0] + s, b.grip[1] - 3], tip: [s * 8, -15], cloth: 'b' }),
        pose(d, { body: [0, -1], grip: [b.grip[0] + s, b.grip[1] - 3], tip: [s * 10, -12], cloth: 'c' }),
        pose(d),
      ];
    },
  },
  // 스킬 "진격하라!": 6칸. 깃발을 높이 들어 올리고(2번째 칸) 크게 흔든다.
  skill: {
    fps: 8, loop: false, hit: 2, frames: (d) => {
      const b = BASE[d === 'left' ? 'right' : d], g = b.grip, s = b.side;
      const up = [g[0], g[1] - 6];
      return [
        pose(d, { body: [0, 1], grip: [g[0], g[1] + 1], cloth: 'a' }),
        pose(d, { grip: [up[0], up[1] + 3], cloth: 'b' }),
        pose(d, { body: [0, -1], grip: up, tip: [s * 2, -17], cloth: 'c' }),
        pose(d, { body: [0, -1], grip: up, tip: [0, -17], cloth: 'b' }),
        pose(d, { body: [0, -1], grip: up, tip: [s * 2, -17], cloth: 'a' }),
        pose(d),
      ];
    },
  },
  // 맞음: 2칸. 하얗게 번쩍이며 뒤로 1칸 밀린다.
  hurt: {
    fps: 8, loop: false, frames: (d) => {
      const back = d === 'front' ? [0, -1] : d === 'back' ? [0, 1] : [-1, 0];
      return [pose(d, { body: back, flash: true, cloth: 'b' }), pose(d, { body: back, cloth: 'c' })];
    },
  },
};

// 쓰러짐: 옆모습 3칸 (휘청 → 무릎 꿇기 → 누움). 앞·뒤 방향은 옆모습을 쓴다.
function deathFrames(d) {
  const sd = d === 'left' ? 'left' : 'right';
  const f0 = frame(pose(sd, { body: [-1, 0], flash: true, cloth: 'b' }));
  const f1 = frame(pose(sd, { body: [-1, 2], grip: [17, 20], tip: [6, -15], below: 4, cloth: 'c' }));
  const lie = (() => { // 몸을 반시계로 90도 돌려 눕힌다 (머리가 뒤쪽). 깃발은 옆 바닥에 떨어진다.
    const s = frame(pose('right', { noFlag: true, noShadow: true }));
    const g = blank();
    stamp(g, ['.ccccccccccccccccccccc.', 'ccccccccccccccccccccccc', '.ccccccccccccccccccccc.'], 23, -8, 0);
    const x0 = OX + 3, x1 = OX + 17, y0 = OY + 4, y1 = OY + 24;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const ch = s[y][x]; if (ch === '.' || ch === 'c') continue;
      put(g, OX - 6 + (y - y0), 41 - (x - x0), ch);
    }
    const F = blank(); // 바닥에 떨어진 깃발 (깃대는 가로, 천은 깃대 끝 쪽에 구겨져 놓인다)
    for (let x = OX + 14; x <= OX + 27; x++) put(F, x, 41, x === OX + 14 ? 'F' : x < OX + 20 ? 'q' : 'p');
    put(F, OX + 28, 41, 'F'); put(F, OX + 29, 41, 'F');
    ['..RRRRR', '.RRRRRRS', 'RRRRTSRS', 'SRRTSSS.', '.SS.S...'].forEach((r, i) => [...r].forEach((ch, j) => ch !== '.' && put(F, OX + 20 + j, 36 + i, ch)));
    outline(F); over(g, F);
    return g;
  })();
  const f = [f0, f1, lie];
  return sd === 'left' ? [f[0], f[1], mirror(f[2])] : f;
}

// 사다리 오르기: 뒷모습 2칸. 두 손을 번갈아 올리고, 깃발은 천을 말아 등에 비스듬히 멘다.
function climbFrames() {
  const mk = (k) => {
    const g = blank();
    const F = blank();
    // 깃대: 오른쪽 아래(엉덩이 옆)에서 왼쪽 위(머리 위)로. 말아 둔 천은 머리 위로 보이는 부분에 감긴다.
    const pole = line(15, 22, 1, 1);
    for (const [x, y] of pole) putL(F, x, y, 'q');
    putL(F, 0, 0, 'F'); putL(F, 0, -1, 'F');
    for (const [x, y] of pole) if (y >= 2 && y <= 7) { putL(F, x - 1, y, 'R'); putL(F, x - 2, y, 'S'); putL(F, x, y, y % 2 ? 'T' : 'R'); }
    outline(F); over(g, F);
    const B = blank(); stamp(B, BODY.back, 4, 0, k ? 0 : 1); over(g, B);
    feet(g, 'back', k ? [0] : [1]);
    const hand = (sx, sy, hx, hy) => {
      const A = blank();
      for (const [x, y] of line(sx, sy, hx, hy + 1)) putL(A, x, y, 'm');
      putL(A, hx, hy, 't'); putL(A, hx + 1, hy, 's');
      over(g, outline(A));
    };
    hand(5, 18 + (k ? 0 : 1), 3, k ? 13 : 16);
    hand(15, 18 + (k ? 0 : 1), 15, k ? 16 : 13);
    return g;
  };
  return [mk(0), mk(1)];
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
  all[name] = rows; sheet(rows, `chris_${name}.png`);
  info.animations[name] = { frames: rows[0].length, fps: a.fps, loop: a.loop, ...(a.hit !== undefined ? { hit_frame: a.hit } : {}) };
}
all.death = DIRS.map(deathFrames); sheet(all.death, 'chris_death.png');
info.animations.death = { frames: 3, fps: 6, loop: false };
all.climb = [climbFrames()]; sheet(all.climb, 'chris_climb.png');
info.animations.climb = { frames: 2, fps: 4, loop: true, directions: ['back'] };

// 얼굴 (스킬바·대화창): 앞모습 머리와 어깨 16x16
{
  const g = frame(pose('front', { noFlag: true, noShadow: true }));
  const S = 16, x0 = OX + 2, y0 = OY + 4; const o = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const c = P[g[y0 + y][x0 + x]]; if (c) o.set(c, (y * S + x) * 4); }
  writePng(path.join(OUT, 'chris_portrait.png'), S, S, o);
}
fs.writeFileSync(path.join(OUT, 'chris_frames.json'), JSON.stringify(info, null, 2));
console.log('만듦:', Object.keys(all).join(', '), '→', OUT);
