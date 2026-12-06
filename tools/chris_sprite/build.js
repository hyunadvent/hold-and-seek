// 크리스 스프라이트 만들기 (사용자 초안: 오른쪽 모습).
// 부품을 나눠 그리고 동작마다 겹친다: 그림자 → (뒤쪽 팔) → 다리 → 몸(머리·몸통) → 깃발 → 앞쪽 팔·손.
// 팔과 깃발은 "붙이는 점"(어깨, 손)으로 놓는다. 손이 깃대를 쥐고, 깃대 끝과 천은 손을 따라간다.
// 칸 64x48 (깃발을 휘두를 자리), 발밑 가운데가 기준점 (x 32, y 41). 왼쪽은 오른쪽을 뒤집는다.
const fs = require('fs');
const path = require('path');
const { writePng } = require('./png');
const P = require('./chris_pal');

const CW = 64, CH = 48;
const OX = 23, OY = 16; // 부품 격자(초안 좌표) → 칸 좌표
const OUT = process.argv[2] || path.join(__dirname, '../../assets/characters/chris');
fs.mkdirSync(OUT, { recursive: true });

// ---------- 격자 도구 ----------
const blank = () => Array.from({ length: CH }, () => Array(CW).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH;
function stamp(g, rows, y0, dx = 0, dy = 0) { // 초안 좌표의 글자 줄을 칸에 찍는다 ('.'은 건너뜀)
  rows.forEach((r, i) => [...r].forEach((ch, x) => {
    const X = x + OX + dx, Y = y0 + i + OY + dy;
    if (ch !== '.' && inside(X, Y)) g[Y][X] = ch;
  }));
}
function put(g, x, y, ch) { if (inside(x, y)) g[y][x] = ch; }
function outline(g) { // 부품 둘레의 빈칸(상하좌우)에 테두리를 두른다. 그림자 칸은 둘레를 만들지 않는다.
  const add = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    if (g[y][x] !== '.') continue;
    for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const X = x + a, Y = y + b;
      if (inside(X, Y) && g[Y][X] !== '.' && g[Y][X] !== 'o' && g[Y][X] !== 'c' && g[Y][X] !== 'q' && g[Y][X] !== 'p') { add.push([x, y]); break; }
    }
  }
  for (const [x, y] of add) g[y][x] = 'o';
  return g;
}
function over(dst, src) { for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (src[y][x] !== '.') dst[y][x] = src[y][x]; return dst; }
function line(x0, y0, x1, y1) { // 브레젠험 선
  const pts = []; const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx + dy, x = x0, y = y0;
  for (;;) { pts.push([x, y]); if (x === x1 && y === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x += sx; } if (e2 <= dx) { err += dx; y += sy; } }
  return pts;
}
const mirror = (g) => g.map((r) => [...r].reverse());
const shift = (g, dx, dy) => { const o = blank(); for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (g[y][x] !== '.' && inside(x + dx, y + dy)) o[y + dy][x + dx] = g[y][x]; return o; };

// ---------- 부품: 몸 (머리·몸통, 팔·다리 없음). 초안 좌표 7~22줄 ----------
const BODY = {
  right: [
    '......ooooo.......', // 7
    '.....okHHhhoo.....', // 8
    '....okhHHHhhjo....', // 9
    '...okhhHHHhhhjo...', // 10
    '...okhhhhjhhjjo...', // 11
    '...okjhkjhjkhjo...', // 12
    '...okkskskkssko...', // 13
    '...otksnnssnsso...', // 14
    '....otswrssrso....', // 15
    '.....otssssto.....', // 16
    '....oonnnnnno.....', // 17
    '...oBCFBBBCFBCo...', // 18
    '...oCDFBABCFCDo...', // 19
    '...ooEFCBCDFoo....', // 20
    '.....oFDCCDFo.....', // 21
    '.....onnnnnno.....', // 22
  ],
  front: [
    '......oooooo......', // 7
    '....ookHHhhhoo....', // 8
    '...okhHHHhhhhjo...', // 9
    '...ohhHHHhhhhjo...', // 10
    '...okhhhhjhhhjo...', // 11
    '...okjhkjhhkjko...', // 12
    '...okskssssksko...', // 13
    '...oksnnssnnsko...', // 14
    '...okswrssrwsko...', // 15  오른쪽 눈은 눈동자가 안쪽 (앞을 보는 느낌, 사용자 수정)
    '....otssssssto....', // 16
    '.....onnnnnno.....', // 17
    '...oBCFBAABFDEo...', // 18
    '...oCDFBAABFEFo...', // 19
    '....oFCBBBCDFo....', // 20
    '....oFDCCCCDFo....', // 21
    '.....onnnnnno.....', // 22
  ],
  back: [
    '......oooooo......', // 7
    '....ookHHhhhoo....', // 8
    '...okhHHHhhhhjo...', // 9
    '...ohhHHHhhhhjo...', // 10
    '...okhhhhjhhhjo...', // 11
    '...okhhjhhjhhko...', // 12
    '...okjhhjjhhjko...', // 13
    '...okkjhkkhjkko...', // 14
    '...okkjkkkkjkko...', // 15
    '....okkttttkko....', // 16
    '.....onnnnnno.....', // 17
    '...oBCFBBBBFDEo...', // 18
    '...oCDFBCCBFEFo...', // 19
    '....oFCBBBCDFo....', // 20
    '....oFDCCCCDFo....', // 21
    '.....onnnnnno.....', // 22
  ],
};
const SHADOW = [ // 초안 좌표 24~27줄
  '....ccccccccccc...',
  '..ccccccccccccccc.',
  '...ccccccccccccc..',
  '.....ccccccccc....',
];

// ---------- 다리: 다리 두 개의 x(초안 좌표), 들림(위로 몇 칸) ----------
// 다리 하나 = 위 'CD'(정강이) + 아래 'EE'(신). 뒤쪽 다리는 한 단계 어둡게.
function legs(g, list) {
  const L = blank();
  for (const { x, lift = 0, dark = false } of list) {
    const top = dark ? 'DE' : 'CD', bot = dark ? 'EF' : 'EE';
    for (let i = 0; i < 2; i++) { put(L, x + i + OX, 23 - lift + OY, top[i]); put(L, x + i + OX, 24 - lift + OY, bot[i]); }
  }
  return over(g, outline(L));
}

// ---------- 팔: 어깨 → 손 (초안 좌표). 소매 색, 손 색 ----------
function arm(g, sx, sy, hx, hy, sleeve = 'C', hand = 's') {
  const A = blank();
  const pts = line(sx, sy, hx, hy);
  pts.forEach(([x, y], i) => put(A, x + OX, y + OY, i === pts.length - 1 ? hand : sleeve));
  return over(g, outline(A));
}

// ---------- 깃발: 손(쥔 곳) 기준. tip = 손에서 깃대 끝까지, side = 천이 펼쳐지는 쪽 ----------
const CLOTH = {
  a: ['RR', 'RRRR', 'RRRRRS', 'RRRRRRSS', 'RRRRRTSSRR', 'RRRRTSSRRRS', 'SRRRTSRRRS', 'SSRTSSRSS', 'SSTS..SS', '.SS....S'],
  b: ['RRR', 'RRRRRR', 'RRRRRRRR', 'RRRRRTRRRS', 'RRRRTSRRRSS', 'SRRTSSRRSSS', 'SSRTSRRS.SS', '.STSS.SS..S', '..SS......'],
  c: ['R', 'RRR', 'RRRRR', 'RRRRRRS', 'RRRRRTSRR', 'RRRTSSRRRS', 'SRRTSRRRSS', 'SSTSSRRSS', '.SSS.SSS', '..S....S'],
};
function flag(g, hx, hy, tdx, tdy, side, cloth = 'a', below = 4) {
  const F = blank();
  // 깃대: 손 아래(below칸)부터 끝까지 한 줄
  const len = Math.hypot(tdx, tdy);
  const bx = Math.round(hx - (tdx / len) * below), by = Math.round(hy - (tdy / len) * below);
  const tx = hx + tdx, ty = hy + tdy;
  const pole = line(bx, by, tx, ty);
  for (const [x, y] of pole) put(F, x + OX, y + OY, 'q');
  // 천: 깃대 끝에서 3칸 아래부터, 줄마다 그 높이의 깃대 옆에 붙인다
  const rows = CLOTH[cloth];
  const poleAt = (y) => { const c = pole.filter((p) => p[1] === y); return c.length ? c[c.length - 1][0] : null; };
  const C = blank();
  rows.forEach((r, i) => {
    const y = ty + 2 + i; const px = poleAt(y); if (px === null) return;
    [...r].forEach((ch, j) => { if (ch !== '.') put(C, px + side * (1 + j) + OX, y + OY, ch); });
  });
  // 끝 장식 (금)
  put(C, tx + OX, ty - 1 + OY, 'g'); put(C, tx + OX, ty - 2 + OY, 'g');
  outline(C);
  over(F, C);
  return over(g, F);
}

// ---------- 한 칸 그리기 ----------
// pose: { dir, body:{dx,dy}, legs:[...], arms:{back:[sx,sy,hx,hy], front:[...]}, flag:{hx,hy,tdx,tdy,side,cloth}|null, hide }
function frame(p) {
  let g = blank();
  if (!p.noShadow) stamp(g, SHADOW, 24);
  const bd = p.body || { dx: 0, dy: 0 };
  const dir = p.dir === 'left' ? 'right' : p.dir;
  const A = p.arms || {};
  const armAt = (a, sleeve, hand) => a && arm(g, a[0] + bd.dx, a[1] + bd.dy, a[2], a[3], sleeve, hand);
  if (p.flagBehind && p.flag) flag(g, p.flag.hx, p.flag.hy, p.flag.tdx, p.flag.tdy, p.flag.side, p.flag.cloth, p.flag.below);
  armAt(A.back, 'D', 't');
  if (p.legs) legs(g, p.legs);
  const B = blank(); stamp(B, BODY[dir], 7, bd.dx, bd.dy); over(g, B);
  armAt(A.mid, 'D', 't');
  if (!p.flagBehind && p.flag) flag(g, p.flag.hx, p.flag.hy, p.flag.tdx, p.flag.tdy, p.flag.side, p.flag.cloth, p.flag.below);
  armAt(A.front, 'C', 's');
  if (p.flash) g = g.map((r) => r.map((ch) => (ch === '.' || ch === 'o' || ch === 'c' ? ch : 'A')));
  if (p.dir === 'left') g = mirror(g);
  return g;
}

// ---------- 방향별 기본 자세 ----------
// 오른쪽: 뒤쪽 팔(화면 왼쪽)은 늘어뜨리고, 앞쪽 팔(오른손)이 깃대를 쥔다. 초안과 같다.
const BASE = {
  right: {
    legs: (s) => s === 'stand' ? [{ x: 6, dark: true }, { x: 10 }]
      : s === 'a' ? [{ x: 4, dark: true }, { x: 11 }] : s === 'b' ? [{ x: 11, dark: true }, { x: 5 }] : [{ x: 7, dark: true }, { x: 9, lift: 1 }],
    back: [4, 19, 3, 21], frontShoulder: [12, 19], grip: [15, 20], tip: [3, -19], side: 1,
  },
  front: { // 앞: 오른손(화면 왼쪽)이 깃대를 쥐고, 천은 바깥(왼쪽)으로
    legs: (s) => s === 'stand' ? [{ x: 6 }, { x: 10, dark: true }]
      : s === 'a' ? [{ x: 6, lift: 1 }, { x: 10, dark: true }] : s === 'b' ? [{ x: 6 }, { x: 10, dark: true, lift: 1 }] : [{ x: 6 }, { x: 10, dark: true }],
    mid: [13, 19, 14, 21], frontShoulder: [4, 19], grip: [2, 21], tip: [-1, -19], side: -1,
  },
  back: { // 뒤: 오른손은 화면 오른쪽. 깃발은 몸 옆(뒤쪽)
    legs: (s) => s === 'stand' ? [{ x: 6, dark: true }, { x: 10 }]
      : s === 'a' ? [{ x: 6, dark: true, lift: 1 }, { x: 10 }] : s === 'b' ? [{ x: 6, dark: true }, { x: 10, lift: 1 }] : [{ x: 6, dark: true }, { x: 10 }],
    mid: [4, 19, 3, 21], frontShoulder: [13, 19], grip: [15, 21], tip: [1, -19], side: 1, flagBehind: true,
  },
};
function pose(dir, o = {}) {
  const b = BASE[dir === 'left' ? 'right' : dir];
  const bd = o.body || { dx: 0, dy: 0 };
  const grip = o.grip || [b.grip[0] + bd.dx, b.grip[1] + bd.dy];
  const tip = o.tip || b.tip;
  const arms = {};
  if (b.back) arms.back = b.back; if (b.mid) arms.mid = b.mid;
  if (o.arms) Object.assign(arms, o.arms);
  arms.front = o.noFlag ? null : [b.frontShoulder[0], b.frontShoulder[1], grip[0], grip[1]];
  if (o.noFlag && b.frontShoulder) arms.front = [b.frontShoulder[0], b.frontShoulder[1], b.frontShoulder[0] + (b.side > 0 ? 1 : -1) * (dir === 'front' ? 1 : 1), b.frontShoulder[1] + 2];
  return {
    dir, body: bd, legs: b.legs(o.legs || 'stand'), arms,
    flag: o.noFlag ? null : { hx: grip[0], hy: grip[1], tdx: tip[0], tdy: tip[1], side: b.side, cloth: o.cloth || 'a', below: o.below ?? 4 },
    flagBehind: o.flagBehind ?? b.flagBehind, flash: o.flash, noShadow: o.noShadow,
  };
}

// ---------- 동작 ----------
const DIRS = ['front', 'left', 'right', 'back']; // 시트의 줄 순서 (아래, 왼쪽, 오른쪽, 위)
const ANIMS = {
  // 서기: 2칸. 둘째 칸은 몸이 1칸 내려가고 천이 살짝 흔들린다.
  idle: { fps: 3, loop: true, frames: (d) => [pose(d), pose(d, { body: { dx: 0, dy: 1 }, cloth: 'c' })] },
  // 걷기: 4칸. 다리를 번갈아 내딛고, 지나가는 칸에서 몸이 1칸 올라간다.
  walk: {
    fps: 8, loop: true, frames: (d) => [
      pose(d, { legs: 'a', cloth: 'a' }), pose(d, { legs: 'pass', body: { dx: 0, dy: -1 }, cloth: 'b' }),
      pose(d, { legs: 'b', cloth: 'c' }), pose(d, { legs: 'pass', body: { dx: 0, dy: -1 }, cloth: 'b' }),
    ],
  },
  // 기본 공격: 4칸. 깃발을 뒤로 당겼다가(준비) 앞으로 내지르고(맞는 순간 = 2번째 칸) 돌아온다.
  attack: {
    fps: 10, loop: false, hit: 2, frames: (d) => {
      if (d === 'left' || d === 'right') return [
        pose(d, { body: { dx: -1, dy: 0 }, grip: [13, 19], tip: [-2, -19], cloth: 'b' }),
        pose(d, { body: { dx: 1, dy: 0 }, grip: [17, 19], tip: [10, -14], cloth: 'b' }),
        pose(d, { body: { dx: 1, dy: 0 }, grip: [17, 19], tip: [12, -10], cloth: 'c' }),
        pose(d, { cloth: 'a' }),
      ];
      const s = d === 'front' ? -1 : 1, g = BASE[d].grip;
      return [
        pose(d, { body: { dx: 0, dy: 1 }, grip: [g[0], g[1] + 1], tip: [0, -19], cloth: 'b' }),
        pose(d, { body: { dx: 0, dy: -1 }, grip: [g[0] + s, g[1] - 3], tip: [s * 8, -16], cloth: 'b' }),
        pose(d, { body: { dx: 0, dy: -1 }, grip: [g[0] + s, g[1] - 3], tip: [s * 10, -13], cloth: 'c' }),
        pose(d, { cloth: 'a' }),
      ];
    },
  },
  // 스킬 "진격하라!": 6칸. 깃발을 높이 들어 올리고 크게 흔든다.
  skill: {
    fps: 8, loop: false, hit: 2, frames: (d) => {
      const side = d === 'left' || d === 'right';
      const g = side ? [15, 20] : BASE[d].grip, up = side ? [15, 14] : [g[0], g[1] - 6];
      const t = side ? [1, -20] : [BASE[d].side * 1, -20];
      return [
        pose(d, { body: { dx: 0, dy: 1 }, grip: [g[0], g[1] + 1], tip: BASE[d === 'left' ? 'right' : d].tip, cloth: 'a' }),
        pose(d, { grip: [up[0], up[1] + 2], tip: t, cloth: 'b' }),
        pose(d, { body: { dx: 0, dy: -1 }, grip: up, tip: t, cloth: 'c' }),
        pose(d, { body: { dx: 0, dy: -1 }, grip: up, tip: t, cloth: 'b' }),
        pose(d, { body: { dx: 0, dy: -1 }, grip: up, tip: t, cloth: 'a' }),
        pose(d, { cloth: 'a' }),
      ];
    },
  },
  // 맞음: 2칸. 하얗게 번쩍이며 뒤로 1칸 밀린다.
  hurt: {
    fps: 8, loop: false, frames: (d) => {
      const back = d === 'front' ? { dx: 0, dy: -1 } : d === 'back' ? { dx: 0, dy: 1 } : { dx: -1, dy: 0 };
      return [pose(d, { body: back, flash: true, cloth: 'b' }), pose(d, { body: back, cloth: 'c' })];
    },
  },
};

// 쓰러짐: 옆모습 3칸 (무릎 꿇기 → 넘어짐 → 누움). 앞·뒤 방향은 옆모습을 쓴다.
function deathFrames(d) {
  const side = d === 'left' ? 'left' : 'right';
  const f0 = pose(side, { body: { dx: -1, dy: 0 }, flash: true, cloth: 'b' });
  const kneel = pose(side, { body: { dx: -1, dy: 2 }, grip: [15, 22], tip: [9, -16], cloth: 'c' });
  kneel.legs = [{ x: 5, dark: true, lift: -1 }, { x: 10, lift: -1 }].map((l) => ({ ...l, lift: 0 }));
  const lie = (() => { // 몸을 왼쪽으로 90도 돌려 눕힌다 (머리가 뒤쪽). 깃발은 옆 바닥에 떨어진다.
    const s = frame(pose('right', { noFlag: true, noShadow: true }));
    let g = blank();
    stamp(g, ['.ccccccccccccccccccc.', 'cccccccccccccccccccccc', '.cccccccccccccccccccc.'], 23, -4, 0); // 누운 몸 그림자
    // 몸 영역 (칸 좌표 x 15~33, y 23~41) → 돌림
    const x0 = OX + 1, x1 = OX + 17, y0 = 22, y1 = 40;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const ch = s[y][x]; if (ch === '.' || ch === 'c') continue;
      const nx = OX - 3 + (y - y0), ny = 41 - (x - x0); // 반시계로 90도: 위 → 왼쪽
      put(g, nx, ny + 0, ch);
    }
    // 바닥에 떨어진 깃발
    for (let x = OX + 7; x <= OX + 22; x++) put(g, x, 41, 'q');
    const C = blank(); ['..RRRRR', '.RRRRRRS', 'RRRRTSRS', 'SRRTSSS.', '.SS.S...'].forEach((r, i) => [...r].forEach((ch, j) => ch !== '.' && put(C, OX + 13 + j, 36 + i, ch)));
    put(C, OX + 23, 41, 'g'); outline(C); over(g, C);
    return g;
  })();
  const f = [frame(f0), frame(kneel), lie];
  return side === 'left' ? [f[0], f[1], mirror(f[2])] : f;
}

// 사다리 오르기: 뒷모습 2칸. 두 손을 번갈아 올리고, 깃발은 등에 비스듬히 멘다.
function climbFrames() {
  const mk = (k) => {
    let g = blank();
    const F = blank(); // 등의 깃발 (천은 말아 둠)
    for (const [x, y] of line(1, 26, 16, 4)) put(F, x + OX, y + OY, 'q');
    const C = blank(); for (const [x, y] of line(12, 9, 15, 5)) { put(C, x + OX, y + OY, 'R'); put(C, x + 1 + OX, y + OY, 'S'); }
    put(C, 16 + OX, 3 + OY, 'g'); outline(C); over(F, C); over(g, F);
    legs(g, k ? [{ x: 6, dark: true, lift: 1 }, { x: 10 }] : [{ x: 6, dark: true }, { x: 10, lift: 1 }]);
    const B = blank(); stamp(B, BODY.back, 7, 0, k ? 0 : 1); over(g, B);
    arm(g, 4, 19 + (k ? 0 : 1), 3, k ? 14 : 17, 'D', 't');
    arm(g, 13, 19 + (k ? 0 : 1), 14, k ? 17 : 14, 'C', 's');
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
function sheet(rows, name) { // rows: [[grid,...], ...] 줄마다 방향
  const n = Math.max(...rows.map((r) => r.length));
  const W = CW * n, H = CH * rows.length, o = new Uint8Array(W * H * 4);
  rows.forEach((r, j) => r.forEach((g, i) => { const im = toRgba(g); for (let y = 0; y < CH; y++) o.set(im.subarray(y * CW * 4, (y + 1) * CW * 4), ((j * CH + y) * W + i * CW) * 4); }));
  writePng(path.join(OUT, name), W, H, o);
  return { W, H, n };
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
  const S = 16, x0 = OX + 1, y0 = 22; const o = new Uint8Array(S * S * 4);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) { const ch = g[y0 + y][x0 + x]; const c = P[ch]; if (c) o.set(c, (y * S + x) * 4); }
  writePng(path.join(OUT, 'chris_portrait.png'), S, S, o);
}
fs.writeFileSync(path.join(OUT, 'chris_frames.json'), JSON.stringify(info, null, 2));
module.exports = { all, toRgba, CW, CH };
console.log('만듦:', Object.keys(all).join(', '), '→', OUT);
