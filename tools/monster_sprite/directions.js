// 묶음 몬스터(데몬, 블러드 몬스터, 오크 궁수)의 방향별 그림을 만든다. node tools/monster_sprite/directions.js
// 묶음 그림은 오른쪽 옆모습뿐이다. 디펜스는 앞(몬스터가 성벽 쪽 = 화면 아래로 온다), 탐색 전투는 왼쪽이 필요하다.
//  - 오른쪽: 묶음 그림 그대로 (서기, 걷기, 공격1).
//  - 왼쪽: 오른쪽 그림의 칸마다 좌우를 뒤집는다 (발 기준점 x 50 그대로. battle_monster.gd가 뒤집는 것과 같다).
//  - 앞: 새로 그린다. 묶음 그림의 색만 쓰고, 칸 수와 칸마다의 들썩임은 오른쪽 그림에 맞췄다.
// 묶음 그림을 바탕으로 한 그림이라 저장소에 넣지 않고, 묶음 폴더 안 "<몬스터>/<몬스터> directions"에 만든다.
// 파일 이름: <몬스터>_<동작>_<방향>.png (동작 Idle, Walk, Attack01 / 방향 right, left, front). 칸 100x100, 발밑 (50, 57).
const zlib = require('zlib'), fs = require('fs'), path = require('path');
const { writePng } = require('../chris_sprite/png');
const PACK = path.join(__dirname, '..', '..', 'assets', 'Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A', 'Characters(100x100 split)');
const PACK1 = path.join(__dirname, '..', '..', 'assets', 'Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc', 'Characters(100x100 split)');
const C = 100;

function readPng(p) {
  const b = fs.readFileSync(p); let o = 8, w, h, ct, idat = [];
  while (o < b.length) {
    const len = b.readUInt32BE(o), t = b.toString('ascii', o + 4, o + 8), d = b.subarray(o + 8, o + 8 + len);
    if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); ct = d[9]; if (d[8] !== 8 || ct !== 6) throw new Error('RGBA 8비트 PNG만 읽는다: ' + p); }
    if (t === 'IDAT') idat.push(d);
    o += 12 + len;
  }
  const raw = zlib.inflateSync(Buffer.concat(idat)), stride = w * 4, px = Buffer.alloc(h * stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const v = raw[y * (stride + 1) + 1 + x];
      const a = x >= 4 ? px[y * stride + x - 4] : 0, up = y ? px[(y - 1) * stride + x] : 0, c = x >= 4 && y ? px[(y - 1) * stride + x - 4] : 0;
      let r = v;
      if (f === 1) r += a; else if (f === 2) r += up; else if (f === 3) r += (a + up) >> 1;
      else if (f === 4) { const p = a + up - c, pa = Math.abs(p - a), pb = Math.abs(p - up), pc = Math.abs(p - c); r += pa <= pb && pa <= pc ? a : pb <= pc ? up : c; }
      px[y * stride + x] = r & 255;
    }
  }
  return { w, h, rgba: new Uint8Array(px) };
}

// ---------- 앞모습 그리기 도구 ----------
// 칸 하나 = 100x100 글자 격자. 글자는 몬스터 팔레트의 색.
const blank = () => Array.from({ length: C }, () => Array(C).fill('.'));
function stamp(g, rows, x0, y0, dx = 0, dy = 0) {
  rows.forEach((r, i) => [...r].forEach((ch, j) => {
    const X = x0 + j + dx, Y = y0 + i + dy;
    if (ch !== '.' && X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch;
  }));
}
const mirrorRows = (rows) => rows.map((r) => [...r].reverse().join(''));
function toRgba(g, pal) {
  const o = new Uint8Array(C * C * 4);
  g.forEach((r, y) => r.forEach((ch, x) => { if (ch === '.') return; const c = pal[ch]; if (!c) throw new Error('팔레트에 없는 글자 ' + ch); o.set(c, (y * C + x) * 4); }));
  return o;
}
function sheetOf(cells) { // 칸(RGBA 100x100) 목록 → 가로 시트
  const W = C * cells.length, o = new Uint8Array(W * C * 4);
  cells.forEach((im, i) => { for (let y = 0; y < C; y++) o.set(im.subarray(y * C * 4, (y + 1) * C * 4), (y * W + i * C) * 4); });
  return { w: W, h: C, rgba: o };
}
function cellsOf(im) {
  const n = im.w / C, out = [];
  for (let i = 0; i < n; i++) { const o = new Uint8Array(C * C * 4); for (let y = 0; y < C; y++) o.set(im.rgba.subarray((y * im.w + i * C) * 4, (y * im.w + i * C + C) * 4), y * C * 4); out.push(o); }
  return out;
}
// 옆모습 칸을 크게 (디펜스 요청 2026-12-07: 장애물을 비켜 갈 때 옆모습이 앞모습보다 훨씬 작아 보인다).
// 묶음 옆모습은 높이 18칸, 사용자가 그린 앞모습은 30칸이라 옆모습을 5/3배로 키운다.
// EPX로 2배 키워 비스듬한 선을 매끄럽게 한 뒤 f배 자리로 다시 뽑고, 두꺼워진 검은 윤곽을 1칸으로 깎는다.
// (ax, ay): 원래 칸의 기준점 → (tx, ty): 키운 칸에서 그 점이 갈 자리.
function upscaleCell(cell, f, ax, ay, tx, ty) {
  const key = (x, y) => (x < 0 || y < 0 || x >= C || y >= C) ? -1 : (cell[(y*C+x)*4+3] ? ((cell[(y*C+x)*4]<<16)|(cell[(y*C+x)*4+1]<<8)|cell[(y*C+x)*4+2]) : -1);
  const W = C*2, E = new Int32Array(W*W).fill(-1);
  for (let y=0;y<C;y++) for (let x=0;x<C;x++) {
    const P=key(x,y), A=key(x,y-1), B=key(x+1,y), Cc=key(x-1,y), D=key(x,y+1);
    let p1=P,p2=P,p3=P,p4=P;
    if (Cc===A && Cc!==D && A!==B) p1=A;
    if (A===B && A!==Cc && B!==D) p2=B;
    if (D===Cc && D!==B && Cc!==A) p3=Cc;
    if (B===D && B!==A && D!==Cc) p4=D;
    E[(2*y)*W+2*x]=p1; E[(2*y)*W+2*x+1]=p2; E[(2*y+1)*W+2*x]=p3; E[(2*y+1)*W+2*x+1]=p4;
  }
  const g = new Int32Array(C*C).fill(-1);
  for (let Y=0;Y<C;Y++) for (let X=0;X<C;X++) {
    const sx = Math.floor(((X+0.5-tx)/f + ax)*2), sy = Math.floor(((Y+0.5-ty)/f + ay)*2);
    if (sx>=0&&sy>=0&&sx<W&&sy<W) g[Y*C+X]=E[sy*W+sx];
  }
  // 윤곽(검정) 깎기: 빈칸과 닿지 않고 다른 색과 닿은 검정은 그 색으로 
  const OUT = 0;
  for (let pass=0; pass<1; pass++) {
    const ch=[];
    for (let y=1;y<C-1;y++) for (let x=1;x<C-1;x++) {
      if (g[y*C+x]!==OUT) continue;
      const n=[g[y*C+x-1],g[y*C+x+1],g[(y-1)*C+x],g[(y+1)*C+x]];
      if (n.includes(-1)) continue;
      const o=n.filter(v=>v!==OUT); if (o.length>=2) ch.push([y*C+x,o[0]]);
    }
    for (const [i,v] of ch) g[i]=v;
  }
  const o = new Uint8Array(C*C*4);
  for (let i=0;i<C*C;i++) if (g[i]>=0) o.set([g[i]>>16&255,g[i]>>8&255,g[i]&255,255],i*4);
  return o;
}
function mirrorCell(cell) {
  const o = new Uint8Array(C * C * 4);
  for (let y = 0; y < C; y++) for (let x = 0; x < C; x++) o.set(cell.subarray((y * C + x) * 4, (y * C + x) * 4 + 4), (y * C + (C - 1 - x)) * 4);
  return o;
}

// ---------- 데몬 앞모습 ----------
// 사용자가 그린 앞모습(2026-12-07, 받은 그림 demon_front_draft.png에서 도트를 뽑았다)을 그대로 쓴다:
// 두 뿔, 노란 눈, 초록 목도리, 화면 왼쪽으로 가로로 든 큰 칼, 화면 오른쪽 팔.
// 받은 그림은 점 하나가 4.44픽셀이다. 그린 크기 그대로 둔다 (가로 39칸, 높이 46칸. 오른쪽 모습은 21칸이라 옆모습을 키운다).
// 동작은 이 그림을 부위로 나눠 움직인다 (부위: 몸, 칼, 오른팔, 왼다리, 오른다리. 그림자는 그대로).
//  - 서기: 몸·칼·팔이 1칸 내려갔다 올라온다.
//  - 걷기: 몸이 들썩이고, 왼다리 / 오른다리를 번갈아 1칸 든다. 칼은 몸과 함께 움직인다.
//  - 공격: 정면(보는 쪽)을 찌른다 (사용자 요청 2026-12-07: 내려치기가 앞을 때리는 것 같지 않다).
//    칼을 몸 쪽으로 당겼다가(1~2칸) 칼끝을 앞으로 내지른다(3~4칸). 찌를 때는 칼이 보는 쪽을 향해 짧게 줄어 보이고,
//    칼끝에 흰 빛이 터진다. 5칸에 칼을 거두고 6칸에 선다.
//  - 쓰러짐: 블러드 몬스터와 같이 부서진다 (breakFrames).
const DEMON_PAL = {
  a: [0, 0, 0, 255], x: [83, 69, 69, 255], b: [101, 84, 87, 255], d: [123, 106, 107, 255], e: [141, 128, 128, 255], // 윤곽, 뿔 (어두운 → 밝은)
  w: [31, 26, 26, 255], j: [74, 20, 44, 255], f: [111, 26, 41, 255], g: [126, 34, 42, 255], h: [151, 47, 52, 255], i: [166, 72, 58, 255], // 몸 (어두운 → 밝은)
  K: [248, 209, 98, 255], q: [92, 44, 38, 255],                                                                     // 눈, 입·손
  p: [42, 54, 45, 255], P: [58, 75, 59, 255], G: [76, 97, 78, 255],                                                 // 목도리
  n: [68, 83, 75, 255], m: [89, 108, 93, 255], o: [77, 90, 83, 255], r: [126, 136, 129, 255], l: [115, 138, 116, 255], t: [166, 171, 168, 255], // 칼날
  W: [244, 237, 234, 255], X: [210, 206, 204, 255], Y: [177, 169, 166, 255],                                        // 베기 빛
  v: [83, 69, 69, 255],                                                                                             // 그림자
};
const DEMON_X = 26, DEMON_Y = 16; // 격자 첫 칸의 자리 (두 다리 가운데 x 50, 발 아래 윤곽 y 57)
const DEMON_FRONT = [
  '................aa..............aaaa...', // 16
  '................aa..............aaaa...', // 17
  '..............aaeeaa..........aaxbaa...', // 18
  '..............aaeeaa..........aaxbaa...', // 19
  '..............aaeeaa..........aaxbaa...', // 20
  '..............aaeeaa..........aaxxaa...', // 21
  '..............aaddaa.......aaabbxxaa...', // 22
  '..............aaddaa.......aaabbbxaa...', // 23
  '..............aaxxddaa..aaaddebbaa.....', // 24
  '..............aabbddaa..aaaddebbaa.....', // 25
  '................aaaaffaaffaexxaa.......', // 26
  '................aaaaffaaffabbbaa.......', // 27
  '................aaffggggfffaaaaa.......', // 28
  '..............aaaaffgiiggffffaaaaa.....', // 29
  '..............aabbaaaiiggaaafxddaa.....', // 30
  '..............aaaajKKggggKKjffqaa......', // 31
  '................aajKKggggKKjfjaa.......', // 32
  '................aaffgggggggffa.........', // 33
  '................aaffgffggfffwa.........', // 34
  '.................aaagaaggaaaaa.........', // 35
  '..................aaggggjaaaaa.........', // 36
  '..................aaaggjaaaPPPa........', // 37
  '................aanpaaaappPPGGpaa......', // 38
  '................appGpaaaGGpGGppaa......', // 39
  '...............aapppGGGGGppppGGGaa.....', // 40
  '...............aaapppppppppapGGGnaba...', // 41
  '..aaaaaa.......aqfaapGGGPaaaaaaaaaaha..', // 42
  '..aarraa......aajfafaaaaafffafffaaaham.', // 43
  '..aarrlaaaaaaaaaaaaaaaaaaagfaagggaahha.', // 44
  '..aattrrronnnnnnnnnnnnnnnagfaahhgaahha.', // 45
  '..aattrrrnnnnnnnnnnnnnnnnaaaaahhaaaaga.', // 46
  '..aattttlrrrrnnnnnnnrrrrnaqqqahhaqqaga.', // 47
  '...attttrrrrrnnnnnnnrrrroaaaaaaaaaaaaa.', // 48
  '....aatttttrrrrrrrrrrrrraafffjaafhfqaa.', // 49
  '......aaaattttttrrrrrrrraagggjjafffaa..', // 50
  '......aaaattttttrrrrrrrraagggffajjaa...', // 51
  '..........aaaaaaaaaaaaaaaajffffaaa.....', // 52
  '..........aaaaaaaaaaaaaaaoaqfffa.......', // 53
  '...............vaffaavvvvvvajffa.......', // 54
  '..............vaaffavvvvvvvvaffjav.....', // 55
  '............vvvaffjavvvvvvvvafhhavv....', // 56
  '...........vvvvaaaaavvvvvvvvaaaaavvv...', // 57
  '...........vvvvvvvvvvvvvvvvvvvvvvvvv...', // 58
  '............vvvvvvvvvvvvvvvvvvvvvvvv...', // 59
  '..............vvvvvvvvvvvvvvvvvvvv.....', // 60
  '................vvvvvvvvvvvvvv.........', // 61
];
// 부위: 칼은 칼날(28~37줄, 24칸까지)과 칼끝(26~37줄, 8칸까지). 오른팔은 25~36줄 33칸부터. 다리는 38줄부터.
function demonPart(r, c) {
  if ((r >= 28 && r <= 37 && c <= 24) || (r >= 26 && r <= 37 && c <= 8)) return 'sword';
  if (r >= 25 && r <= 36 && c >= 33) return 'armR';
  if (r >= 38 && c <= 22) return 'legL';
  if (r >= 38) return 'legR';
  return 'body';
}
// 그림자: 받은 그림의 그림자 칸에, 다리에 가린 곳(그림자 줄의 왼끝~오른끝)을 채운다.
const DEMON_SHADOW = (() => {
  const cells = [];
  DEMON_FRONT.forEach((r, y) => {
    const xs = [...r].map((ch, x) => (ch === 'v' ? x : -1)).filter((x) => x >= 0);
    if (!xs.length) return;
    for (let x = Math.min(...xs); x <= Math.max(...xs); x++) cells.push([x, y]);
  });
  return cells;
})();
// 칼에 가려 그림에 없는 몸통 (칼을 들어 올리면 보인다): 칼날 뒤 15~24칸, 28~37줄. [임시] 받은 그림에 없는 곳이라 몸 색으로 메운다.
function demonHidden(put, dy) {
  for (let y = 28; y <= 37; y++) for (let x = 15; x <= 24; x++) put(x, y + dy, x === 15 || y === 37 ? 'a' : y >= 34 ? 'f' : 'g');
}
// off: 부위별로 내려가는 칸 수 (음수는 위로)
function demonFront(off, slash) {
  const g = blank();
  const put = (x, y, ch) => { const X = DEMON_X + x, Y = DEMON_Y + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
  for (const [x, y] of DEMON_SHADOW) put(x, y, 'v');
  // 몸이 올라가도 다리와 몸 사이가 비지 않게, 다리 바로 위 몸 줄을 제자리에 한 번 깐다.
  DEMON_FRONT.forEach((r, y) => { if (y >= 35 && y < 38) [...r].forEach((ch, x) => { if (ch !== '.' && ch !== 'v' && demonPart(y, x) === 'body') put(x, y, ch); }); });
  const dyOf = (v) => (Array.isArray(v) ? v[1] : v || 0), dxOf = (v) => (Array.isArray(v) ? v[0] : 0);
  if (off.sword === null || dyOf(off.sword) !== dyOf(off.body) || dxOf(off.sword)) demonHidden(put, dyOf(off.body));
  for (const part of ['legL', 'legR', 'body', 'armR', 'sword']) {
    if (off[part] === null) continue;
    DEMON_FRONT.forEach((r, y) => [...r].forEach((ch, x) => {
      if (ch === '.' || ch === 'v' || demonPart(y, x) !== part) return;
      put(x + dxOf(off[part]), y + dyOf(off[part]), ch);
    }));
  }
  if (typeof slash === 'function') slash(put);
  else if (slash) slash.forEach((r, i) => { const x0 = Math.floor((39 - r.length) / 2) - 4; [...r].forEach((ch, j) => { if (ch !== '.') put(x0 + j, 39 + i, ch); }); });
  return g;
}
const DEMON_SLASH = [
  ['WX..................................XW', '.WWX..............................XWW.', '..XWWWWXXXXXXXXXXXXXXXXXXXXXXXXXWWWWX..', '....XXWWWWWWWWWWWWWWWWWWWWWWWWWWXX....', '.........YYYYYYYYYYYYYYYYYYYY.........'],
  ['X.................................X', '.XXX...........................XXX.', '....XXXXYYYYYYYYYYYYYYYYYYYXXXX....'],
  ['.Y...............................Y.', '....YYYY.....................YYYY..'],
];
// 정면 찌르기 칼: 손잡이(x 23, y 27)에서 아래(보는 쪽)로 뻗은 칼. 몸 앞을 가린다. 보는 쪽을 향하니 칼날이 짧고 넓게 보인다.
// len 칼날 길이, hw 칼날 반너비, flash 칼끝 빛 (0 없음, 1 작게, 2 크게)
function demonThrust(len, hw0, flash) {
  return (put) => {
    const cx = 23, y0 = 27;
    const S = blank(); const sp = (x, y, ch) => { if (y >= 0 && y < C && x >= 0 && x < C) S[y][x] = ch; };
    sp(cx, y0, 'q'); sp(cx, y0 + 1, 'q');                                       // 손잡이
    for (let x = cx - hw0 - 2; x <= cx + hw0 + 2; x++) sp(x, y0 + 2, Math.abs(x - cx) >= hw0 + 1 ? 'n' : 'o'); // 날밑
    for (let i = 0; i < len; i++) {                                              // 칼날: 가운데 밝고 가장자리 어둡다
      const y = y0 + 3 + i, hw = Math.min(hw0, len - 1 - i);
      for (let x = cx - hw; x <= cx + hw; x++) { const d = x - cx; sp(x, y, d === 0 || d === -1 ? 't' : d < 0 && d >= -hw + 1 ? 'r' : d === hw ? 'n' : 'l'); }
    }
    // 윤곽을 두르고 그림에 얹는다
    const add = [];
    for (let y = 1; y < C - 1; y++) for (let x = 1; x < C - 1; x++) if (S[y][x] === '.' && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => S[y + b][x + a] !== '.')) add.push([x, y]);
    for (const [x, y] of add) S[y][x] = 'a';
    for (let y = 0; y < C; y++) for (let x = 0; x < C; x++) if (S[y][x] !== '.') put(x, y, S[y][x]);
    const tip = y0 + 3 + len;
    if (flash >= 1) { put(cx, tip, 'W'); for (const [a, b] of [[1, 0], [-1, 0], [0, 1]]) put(cx + a, tip + b, 'X'); }
    if (flash >= 2) {
      for (const [a, b, ch] of [[2, 0, 'X'], [-2, 0, 'X'], [0, 2, 'X'], [3, 0, 'Y'], [-3, 0, 'Y'], [0, 3, 'Y'], [2, 2, 'Y'], [-2, 2, 'Y'], [2, -2, 'Y'], [-2, -2, 'Y']]) put(cx + a, tip + b, ch);
      for (const x of [cx - 6, cx + 6]) for (let y = tip - 6; y <= tip - 3; y++) put(x, y, 'Y'); // 내지르는 빠르기 줄
    }
  };
}
function demonFrames() {
  const all = (d, extra = {}) => ({ body: d, sword: d, armR: d, ...extra });
  const idle = [0, 0, 1, 1, 0, 0].map((d) => demonFront(all(d)));
  const walk = [[0, ''], [-1, 'A'], [0, ''], [1, ''], [0, ''], [-1, 'B'], [0, ''], [1, '']].map(([d, s]) => demonFront(all(d,
    s === 'A' ? { legL: -1 } : s === 'B' ? { legR: -1 } : {})));
  const attack = [
    demonFront(all(0)),
    demonFront(all(-1, { sword: [3, -2], armR: -1 })),          // 칼을 몸 쪽으로 당긴다
    demonFront(all(-1, { sword: [5, -3], armR: -2 })),
    demonFront(all(1, { sword: null }), demonThrust(9, 3, 1)),       // 찌른다: 칼끝이 앞으로
    demonFront(all(1, { sword: null }), demonThrust(13, 4, 2)),       // 가장 깊이, 칼끝 빛이 터진다
    demonFront(all(0, { sword: null }), demonThrust(7, 2, 0)),       // 칼을 거둔다
    demonFront(all(0)),
  ];
  const death = breakFrames({
    art: DEMON_FRONT, shadow: DEMON_SHADOW, X: DEMON_X, Y: DEMON_Y, ground: 41, cx: 24, cy: 24,
    seeds: [[17, 4], [33, 4], [20, 12], [29, 12], [24, 18], [20, 24], [29, 24], [5, 31], [17, 32], [35, 31], [29, 35], [17, 39], [30, 39]],
    shine: 'a', lift: 0.2, puddle: ['j', 'f'], keep: 'rtlnxbdeK', bits: ['f', 'j'], bitsY: [8, 28], center: [24],
  });
  return { Idle: idle, Walk: walk, Attack01: attack, Death: death };
}

// ---------- 블러드 몬스터 앞모습 ----------
// 사용자가 그린 앞모습(2026-12-07, 받은 그림 blood_monster_front_draft.png에서 도트를 뽑았다)을 그대로 쓴다: 위쪽 가득 이빨이 난 입, 양옆으로 늘어진 팔, 가운데 두 다리.
// 오른쪽 그림보다 크다 (가로 36칸, 오른쪽 모습은 20칸). 그린 크기 그대로 둔다.
// 동작은 이 그림을 부위로 나눠 움직인다 (부위: 몸, 왼팔, 오른팔, 왼다리, 오른다리. 그림자는 그대로).
//  - 서기: 몸과 두 팔이 1칸 내려갔다 올라온다 (오른쪽 그림과 같은 박자).
//  - 걷기: 몸이 들썩이고, 왼다리+오른팔 / 오른다리+왼팔이 번갈아 1칸 든다.
//  - 공격: 몸을 일으키며 두 팔을 들었다가(1~3칸) 앞(화면 아래)으로 내리찍고 흰 베기 빛(4칸), 할퀸 자국(5~6칸)이 남는다.
const BLOOD_PAL = {
  a: [0, 0, 0, 255], e: [110, 20, 56, 255], g: [162, 43, 75, 255], k: [207, 69, 84, 255], // 윤곽, 몸 (어두운 → 밝은)
  f: [217, 216, 216, 255], i: [192, 191, 191, 255],                                      // 이빨
  h: [49, 19, 57, 255],                                                                  // 입 속
  W: [244, 237, 234, 255], X: [210, 206, 204, 255], Y: [177, 169, 166, 255],             // 베기 빛
  v: [83, 69, 69, 255],                                                                  // 그림자
};
const BLOOD_X = 32, BLOOD_Y = 32; // 격자 첫 칸의 자리 (가운데 x 50, 다리 아래 윤곽 y 57)
const BLOOD_FRONT = [
  '.............aaaaaaaaaa.............', // 32
  '............aeiffhhffiha............', // 33
  '............agffhhhhffgae...........', // 34
  '..........aaeehhhhhhhhegha..........', // 35
  '..........aaiifffhhfffiiea..........', // 36
  '..........aaifiihhhhiifiea..........', // 37
  '..........aaeehhhhhhhheeea..........', // 38
  '..........aaehhhhhhhhhiiea..........', // 39
  '.........aaaiihhhhhhfffieaa.........', // 40
  '.........aaaifffhhhhhheeehaa........', // 41
  '........aeaaeiihhhhhhhheeheea.......', // 42
  '.......aaeeeahhhhhhhhiihheeeaa......', // 43
  '......aaeeeehaifhhhhfiheeeegeaa.....', // 44
  '.....aheggaaeeaffhhhhhegeagggeea....', // 45
  '....aegggeaageekkeeeegggeaaggggea...', // 46
  '...aaeggeaaaggegggeegggghaaagggeaa..', // 47
  '..aaegggaaaeggggggggggggeeaaagekaa..', // 48
  '.aaaggggaaaeggggggggggggeeaaaggggga.', // 49
  '.aggeggga.agggggggggggggggavageegga.', // 50
  '.aggeega..aggggeeeeeggggggavageegga.', // 51
  '.aeeeega..agggeeeeeeeggggga.ageeega.', // 52
  '.aeeaega..aaggeaaaaaaeegeaa.ageaeea.', // 53
  '.aea.aaa..aaeeeavvvvvaheea..aav.aea.', // 54
  '..aa.aa...aaeeaavvvvvaheeav.vav.aa..', // 55
  '........vvaaeeavvvvvvaeeeavv........', // 56
  '.......vvvaaaaavvvvvvaaaaavvv.......', // 57
  '.......vvvvvvvvvvvvvvvvvvvvvv.......', // 58
  '........vvvvvvvvvvvvvvvvvvvv........', // 59
  '...........vvvvvvvvvvvvvvv..........', // 60
  '...........vvvvvvvvvvvvvvv..........', // 61
];
// 부위: 줄(격자 번호)과 칸으로 나눈다. 다리는 20줄부터, 팔은 13줄부터 바깥 칸.
function bloodPart(r, c) {
  if (r >= 13 && c <= 8) return 'armL';
  if (r >= 13 && c >= 28) return 'armR';
  if (r >= 20 && c <= 17) return 'legL';
  if (r >= 20) return 'legR';
  return 'body';
}
// 그림자: 받은 그림의 그림자 칸에, 다리에 가린 곳(그림자 줄의 왼끝~오른끝)을 채운다.
const BLOOD_SHADOW = (() => {
  const cells = [];
  BLOOD_FRONT.forEach((r, y) => {
    const xs = [...r].map((ch, x) => (ch === 'v' ? x : -1)).filter((x) => x >= 0);
    if (!xs.length) return;
    const fill = y >= 24;
    for (let x = fill ? Math.min(...xs) : 0; x <= (fill ? Math.max(...xs) : r.length - 1); x++) if (fill || r[x] === 'v') cells.push([x, y]);
  });
  return cells;
})();
// off: 부위별로 내려가는 칸 수 (음수는 위로)
function bloodFront(off, slash) {
  const g = blank();
  const put = (x, y, ch) => { const X = BLOOD_X + x, Y = BLOOD_Y + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
  for (const [x, y] of BLOOD_SHADOW) put(x, y, 'v');
  // 몸이 올라가도 다리와 몸 사이가 비지 않게, 다리 바로 위 몸 줄을 제자리에 한 번 깐다.
  BLOOD_FRONT.forEach((r, y) => { if (y >= 17 && y < 20) [...r].forEach((ch, x) => { if (ch !== '.' && ch !== 'v' && bloodPart(y, x) === 'body') put(x, y, ch); }); });
  for (const part of ['legL', 'legR', 'body', 'armL', 'armR']) {
    BLOOD_FRONT.forEach((r, y) => [...r].forEach((ch, x) => {
      if (ch === '.' || ch === 'v' || bloodPart(y, x) !== part) return;
      put(x, y + (off[part] || 0), ch);
    }));
  }
  if (slash) slash.forEach((r, i) => { const x0 = Math.floor((36 - r.length) / 2); [...r].forEach((ch, j) => { if (ch !== '.') put(x0 + j, 27 + i, ch); }); });
  return g;
}
const BLOOD_SLASH = [
  ['WX..........................XW', '.WWX......................XWW.', '..XWWWWXXXXXXXXXXXXXXXXWWWWX..', '....XXWWWWWWWWWWWWWWWWWWXX....', '........YYYYYYYYYYYYYY........'],
  ['X.....X......X......X.....X', '.X.....X.....X.....X.....X.', '.Y.....Y.....Y.....Y.....Y.'],
  ['Y......Y.....Y.....Y......Y'],
];
function bloodFrames() {
  const all = (d, extra = {}) => ({ body: d, armL: d, armR: d, ...extra });
  const idle = [0, 0, 1, 1, 0, 0].map((d) => bloodFront(all(d)));
  const walk = [[0, ''], [-1, 'A'], [0, ''], [1, ''], [0, ''], [-1, 'B'], [0, ''], [1, '']].map(([d, s]) => bloodFront(all(d,
    s === 'A' ? { legL: -1, armR: d - 1 } : s === 'B' ? { legR: -1, armL: d - 1 } : {})));
  const attack = [
    bloodFront(all(0)),
    bloodFront(all(-1, { armL: -2, armR: -2 })),
    bloodFront(all(-2, { armL: -4, armR: -4 })),
    bloodFront(all(-2, { armL: -4, armR: -4 })),
    bloodFront(all(1), BLOOD_SLASH[0]),
    bloodFront(all(0), BLOOD_SLASH[1]),
    bloodFront(all(0), BLOOD_SLASH[2]),
    bloodFront(all(0)),
  ];
  return { Idle: idle, Walk: walk, Attack01: attack, Death: breakFrames({
    art: BLOOD_FRONT, shadow: BLOOD_SHADOW, X: BLOOD_X, Y: BLOOD_Y, ground: 25, cx: 17.5, cy: 13, seeds: BLOOD_SEEDS,
    shine: 'e', puddle: ['e', 'g'], keep: 'fi', bits: ['e', 'g'], bitsY: [6, 16], center: [17],
  }) };
}

// 쓰러짐 (사용자 요청: 뿅 사라지지 않고 부서지며 없어진다). 7칸, 한 번. 블러드 몬스터와 데몬이 함께 쓴다.
//  0: 몸에 금이 간다 (조각 사이 경계가 검게 갈라진다)
//  1: 조각이 1칸씩 벌어진다
//  2: 조각이 둘레로 튄다 (위 조각은 살짝 솟는다). 조각마다 윤곽을 둘러 따로 보이게 한다
//  3: 조각이 떨어지며 납작해진다
//  4: 땅(발 높이)에 떨어져 돌무더기처럼 쌓인다
//  5: 무더기가 반쯤 부스러지고 피가 고인다
//  6: 피 웅덩이와 부스러기 몇 개만 남는다
// 조각: 그림 위에 씨앗 점을 두고 가장 가까운 씨앗끼리 묶는다 (모양은 [임시], 씨앗 자리를 바꾸면 깨지는 모양이 바뀐다).
// o: art 그림, shadow 그림자 칸, X·Y 격자 자리, ground 발 아래 윤곽 줄, cx·cy 가운데, seeds 씨앗 [x, y],
//    shine 떨어진 조각의 검은 금을 메울 글자, puddle 웅덩이 [윗줄, 아랫줄], keep 부스러져도 제 색을 두는 글자, bits 부스러기 글자,
//    lift 2칸에서 위아래로 튀는 정도 (없으면 0.35), bitsY 튀는 부스러기 높이 [시작, 너비], center 가운데 씨앗의 x (좌우로 갈라 튄다)
const BLOOD_SEEDS = [[17, 2], [12, 7], [23, 7], [17, 12], [10, 15], [25, 15], [4, 19], [31, 19], [14, 20], [21, 20], [17, 24]]; // [x, y]
function breakFrames(o) {
  const SEEDS = o.seeds, ART = o.art, GROUND = o.ground;
  const seedOf = (x, y) => { let b = 0, bd = 1e9; SEEDS.forEach(([sx, sy], i) => { const d = (x - sx) ** 2 + (y - sy) ** 2; if (d < bd) { bd = d; b = i; } }); return b; };
  const cells = []; // [x, y, ch, 조각]
  ART.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && ch !== 'v') cells.push([x, y, ch, seedOf(x, y)]); }));
  const owner = new Map(cells.map(([x, y, , p]) => [x + ',' + y, p]));
  const isCrack = (x, y, p) => [[1, 0], [0, 1]].some(([a, b]) => { const q = owner.get((x + a) + ',' + (y + b)); return q !== undefined && q !== p; });
  const pieces = SEEDS.map((_, p) => cells.filter((c) => c[3] === p).map(([x, y, ch]) => [x, y, ch]));
  const top = pieces.map((pc) => Math.min(...pc.map((c) => c[1])));
  const bottom = pieces.map((pc) => Math.max(...pc.map((c) => c[1])));
  const hash = (x, y, k) => { let h = (x * 73856093) ^ (y * 19349663) ^ (k * 83492791); h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
  const shine = (ch) => (ch === 'a' ? o.shine : ch); // 떨어져 나간 조각 안의 검은 금은 어두운 살로 메운다
  // 조각 하나를 따로 그려 윤곽을 두른 뒤 덮는다
  const drawPiece = (g, pts) => {
    const P = blank();
    for (const [x, y, ch] of pts) { const X = o.X + x, Y = o.Y + y; if (X >= 1 && Y >= 1 && X < C - 1 && Y < C - 1) P[Y][X] = ch; }
    const add = [];
    for (let y = 1; y < C - 1; y++) for (let x = 1; x < C - 1; x++) if (P[y][x] === '.' && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => P[y + b][x + a] !== '.' && P[y + b][x + a] !== 'a')) add.push([x, y]);
    for (const [x, y] of add) P[y][x] = 'a';
    for (let y = 0; y < C; y++) for (let x = 0; x < C; x++) if (P[y][x] !== '.') g[y][x] = P[y][x];
  };
  const frame = (k) => {
    const g = blank();
    const put = (x, y, ch) => { const X = o.X + x, Y = o.Y + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
    const shadowKeep = [1, 1, 0.8, 0.5, 0.25, 0, 0][k];
    for (const [x, y] of o.shadow) if (hash(x, y, 9) < shadowKeep) put(x, y, 'v');
    if (k >= 5) { // 피 웅덩이
      const w = Math.round((k === 5 ? 7 : 10) * o.cx / 17.5);
      for (let x = Math.floor(o.cx) + 1 - w; x <= Math.floor(o.cx) + w; x++) { put(x, GROUND, o.puddle[0]); if (Math.abs(x - o.cx) < w - 2) put(x, GROUND + 1, o.puddle[1]); }
    }
    if (k <= 1) { // 한 덩어리: 금이 가거나 1칸씩 벌어진다
      for (const [x, y, ch, p] of cells) {
        const [sx, sy] = SEEDS[p];
        const ox = k === 1 ? Math.sign(Math.round((sx - o.cx) / 4)) : 0, oy = k === 1 && sy < o.cy - 3 ? -1 : 0;
        let c = ch;
        if (k === 0 && isCrack(x, y, p) && c !== 'a' && hash(x, y, 1) < 0.8) c = 'a';
        put(x + ox, y + oy, c);
      }
      return g;
    }
    // 아래 조각부터 그려 위 조각이 앞에 오게 한다
    const order = SEEDS.map((_, p) => p).sort((p, q) => bottom[q] - bottom[p]);
    for (const p of order) {
      const [sx, sy] = SEEDS[p];
      const spread = [0, 0, 0.5, 0.6, 0.65, 0.7, 0.7][k];
      const ox = Math.round((sx - o.cx) * spread) + (o.center.includes(sx) ? (p % 2 ? 2 : -2) * (k - 1) / 2 | 0 : 0);
      const h = bottom[p] - top[p] + 1;
      let pts;
      // 2칸: 가운데에서 둘레로 튄다
      if (k === 2) { const oy = Math.min(Math.round((sy - o.cy) * (o.lift ?? 0.35)) - 1, GROUND - 1 - bottom[p]); pts = pieces[p].map(([x, y, ch]) => [x + ox, y + oy, shine(ch)]); }
      else {
        // 떨어지며 납작해진다: 조각 높이를 줄여 바닥(GROUND - 1)에 붙인다
        const H = k === 3 ? Math.max(3, Math.round(h * 0.6)) : Math.min(h, 4);
        const base = k === 3 ? Math.round(bottom[p] + (GROUND - 1 - bottom[p]) * 0.6) : GROUND - 1;
        pts = pieces[p].map(([x, y, ch]) => [x + ox, base - Math.floor((bottom[p] - y) * H / h), shine(ch)]);
        if (k >= 5) pts = pts.filter(([x, y]) => hash(x, y, k + p) < (k === 5 ? 0.45 : 0.1));
      }
      if (k >= 5) for (const [x, y, ch] of pts) put(x, y, o.keep.includes(ch) ? ch : hash(x, y, 3) < 0.5 ? o.puddle[0] : o.puddle[1]);
      else drawPiece(g, pts);
    }
    // 튀는 부스러기
    if (k >= 2 && k <= 4) for (let i = 0; i < 10; i++) {
      const x = Math.round(o.cx + (hash(i, 1, 7) - 0.5) * (14 + k * 8) * o.cx / 17.5), y = k === 4 ? GROUND - (i % 2) : Math.round(o.bitsY[0] + hash(i, 2, k) * o.bitsY[1] + (k - 2) * 6);
      put(x, Math.min(y, GROUND), i % 3 ? o.bits[0] : o.bits[1]);
    }
    return g;
  };
  return [0, 1, 2, 3, 4, 5, 6].map(frame);
}

// ---------- 성채 보스 (튜토리얼 성채 보스 스테이지) ----------
// 사용자가 그린 오른쪽 모습과 앞모습(2026-12-07, 받은 그림 fortress_boss_right_draft.png, fortress_boss_front_draft.png)에서 도트를 뽑았다.
// 검은 돌 몸에 주황 금이 간 골렘. 어깨와 주먹이 몸에서 떨어져 떠 있다. 이름 fortress_boss는 [임시].
// 앞모습 머리의 주황 눈 두 개는 사용자 요청으로 덧그렸다 (오른쪽 모습의 눈과 같은 모양: 위 o, 아래 O).
// 묶음 그림이 아니라서 오른쪽·왼쪽·앞 모두 여기서 만든다 (왼쪽은 오른쪽을 뒤집는다). 그린 크기 그대로 둔다 (높이 30칸 남짓).
// 동작은 그림을 부위로 나눠 움직인다 (그림자는 그대로):
//  - 서기: 몸이 1칸 오르내리고, 떠 있는 주먹이 한 박자 늦게 따라 오르내린다.
//  - 걷기: 두 다리를 번갈아 들고, 주먹이 다리와 엇갈려 흔들린다.
//  - 공격: 앞모습은 두 주먹을 들어 올렸다가(1~2칸) 땅을 내리친다(3~5칸, 주황 불똥과 먼지).
//          옆모습은 앞쪽 주먹을 뒤로 당겼다가 앞으로 내지른다(3~5칸, 주먹 앞에 불똥).
//  - 쓰러짐: 블러드 몬스터·데몬과 같이 부서진다 (breakFrames). 웅덩이 대신 돌가루가 쌓이고 주황 불씨가 남는다.
const BOSS_PAL = {
  a: [0, 0, 0, 255], d: [36, 28, 33, 255], b: [50, 39, 46, 255], m: [68, 55, 61, 255], l: [91, 75, 83, 255], p: [88, 63, 76, 255], // 윤곽, 돌 (어두운 → 밝은), 보랏빛
  r: [167, 46, 40, 255], o: [190, 81, 47, 255], O: [201, 125, 63, 255], y: [221, 144, 74, 255],                                     // 주황 금·눈·손톱 (어두운 → 밝은)
  v: [83, 69, 69, 255],                                                                                                              // 그림자
};
const BOSS_FRONT = [
  '.................ava.................', // 0
  '.................apaa................', // 1
  '.................avaa................', // 2
  '................aapma................', // 3
  '...............abbvmaa...............', // 4
  '.......aaa....aabbmvmba....aaa.......', // 5
  '......avmba..aaldbbpmbba...amla......', // 6
  '.....avvmba..arldbmmmbma...amppaa....', // 7
  '....avvvmba.abrbodmmopmra..ampppa....', // 8
  '....amvvmda.abrdOmdaOvbra.abbvpma....', // 9
  '....abmmmda.aporbmmmpbropaabdvmba....', // 10
  '....abmmdbaamvvorbbbbrOppaabbdmba....', // 11
  '....ammdabaabmmmooooOompmaabbbvma....', // 12
  '....aabbbdaabmmbbmmpppbbba.abbbaa....', // 13
  '......aaaa.aabbbvmmmppbda.araaaa.....', // 14
  '.......ara..aaabvmmmbbda..aboa.......', // 15
  '.......aba...addbmmmbba...abma.......', // 16
  '.......ama....aabbmmbba...aama.......', // 17
  '.....aaada....abaabmba.....aaaaa.....', // 18
  '....admmaa....abbbaaaa.....aabmma....', // 19
  '...abdmpba...a.abbbma..aa..abmmpba...', // 20
  '...abpppba..ava.abbma.ala..abmppba...', // 21
  '...apppvva.amva..aaa..avpa.ammppva...', // 22
  '..aoaoboaa.ampa.......abpa.aaomoaoa..', // 23
  '..aOaOaoa..abma.......abma..aoaOaOa..', // 24
  '...a.a.a..avbmpavvvvvambmla..a.a.a...', // 25
  '.........vabbmpavvvvvabbmpav.........', // 26
  '........vvvvvvvvvvvvvvvvvvvvv........', // 27
  '.........vvvvvvvvvvvvvvvvvvv.........', // 28
  '...........vvvvvvvvvvvvvvv...........', // 29
];
const BOSS_RIGHT = [
  '....................aa.............', // 0
  '....................aa.............', // 1
  '...................ama.............', // 2
  '...................ala.............', // 3
  '................aaamla.............', // 4
  '..............aaabblla.............', // 5
  '..aa........bdmbbmmlma.............', // 6
  '..amp.......ardpbbmmba...aaa.......', // 7
  '.amvlvaa...alrdpmmbdma...amla......', // 8
  '.amvllla...alodpmldoba...amllaa....', // 9
  '.abplvba..ablrbbmpdOba...amllla....', // 10
  '.abbmmba..abbrOdmmlbma..abbllma....', // 11
  '.abbdmba..dllloObmldma..abdpmba....', // 12
  '.abbdmma.amllmmooaaaara.abbdmba....', // 13
  '..dbbdaa.abmmmbmmoooopa.abbbpma....', // 14
  '...aaaa..abmmbbmmlllbba..abbbaa....', // 15
  '..arr....aabbbpmmmllbaa.araaaa.....', // 16
  '..abb.....aadbpmmmbbaa..aboa.......', // 17
  '..abm......addbmmmbba...abma.......', // 18
  '...aaaaa....adbbmmbba...aama.......', // 19
  '...abbmba...abadbmba.....aaaaa.....', // 20
  '...abbmvba..abbbaaaa.....aabmma....', // 21
  '...abmmvba.a.abbbma..aa..abmmlba...', // 22
  '...ammmllaala.abbma.ala..abmllba...', // 23
  '...aarbrarala..aaa..alla.ammllla...', // 24
  '...aararaoala.......abla.aaomoaoa..', // 25
  '.......a.abma.......abma..aoaOaOa..', // 26
  '........avbmlavvvvvambmla..a.a.a...', // 27
  '.......bambmlavvvvvabbmlav.........', // 28
  '......vvvvvvvvvvvvvvvvvvvvv........', // 29
  '.......vvvvvvvvvvvvvvvvvvv.........', // 30
  '..........vvvvvvvvvvvvvv...........', // 31
];
const BOSS_FX = 32, BOSS_FY = 28; // 앞모습 격자 첫 칸 (가운데 x 50, 다리 아래 y 57 언저리)
const BOSS_RX = 33, BOSS_RY = 29; // 오른쪽 모습 격자 첫 칸
// 부위 나누기
function bossFrontPart(r, c) {
  if (c <= 9) return r <= 13 ? 'shA' : 'fiA';  // 화면 왼쪽 어깨, 주먹
  if (c >= 27) return r <= 13 ? 'shB' : 'fiB'; // 화면 오른쪽 어깨, 주먹
  if (r >= 20 && c <= 15) return 'legA';
  if (r >= 20 && c >= 21) return 'legB';
  return 'body';
}
function bossRightPart(r, c) {
  if (c <= 8) return r <= 15 ? 'shA' : 'fiA';  // 뒤쪽(화면 왼쪽) 어깨, 주먹
  if (c >= 24) return r <= 15 ? 'shB' : 'fiB'; // 앞쪽(화면 오른쪽) 어깨, 주먹
  if (r >= 22 && c <= 13) return 'legA';
  if (r >= 22 && c >= 19) return 'legB';
  return 'body';
}
const shadowOf = (art) => { const cells = []; art.forEach((r, y) => [...r].forEach((ch, x) => { if (ch === 'v') cells.push([x, y]); })); return cells; };
// off: 부위 → 내려가는 칸 수, 또는 [오른쪽 칸 수, 내려가는 칸 수]. fx: [x, y, 글자] 덧그림 (격자 좌표)
function partFrame(art, X0, Y0, partOf, order, off, fx) {
  const g = blank();
  const put = (x, y, ch) => { const X = X0 + x, Y = Y0 + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
  for (const [x, y] of shadowOf(art)) put(x, y, 'v');
  if (fx) for (const [x, y, ch, under] of fx) if (under) put(x, y, ch); // 땅에 깔리는 것(충격파 고리)은 몸 밑에
  for (const part of order) {
    const o = off[part] || 0, dx = Array.isArray(o) ? o[0] : 0, dy = Array.isArray(o) ? o[1] : o;
    art.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && ch !== 'v' && partOf(y, x) === part) put(x + dx, y + dy, ch); }));
  }
  if (fx) for (const [x, y, ch, under] of fx) if (!under) put(x, y, ch);
  return g;
}
const ORDER = ['legA', 'legB', 'shA', 'fiA', 'body', 'shB', 'fiB'];
// 땅 내리치기 불똥 (주먹 아래 둘레). 큰 것 / 작은 것 / 먼지
function slamFx(cx, y, k) {
  const pts = [];
  if (k === 0) for (const [dx, dy, ch] of [[-4, 0, 'y'], [-3, -1, 'O'], [-5, -2, 'o'], [4, 0, 'y'], [3, -1, 'O'], [5, -2, 'o'], [0, -3, 'y'], [-2, -4, 'O'], [2, -4, 'o'], [-6, 1, 'l'], [6, 1, 'l']]) pts.push([cx + dx, y + dy, ch]);
  if (k === 1) for (const [dx, dy, ch] of [[-5, -1, 'o'], [5, -1, 'o'], [-1, -5, 'O'], [2, -6, 'o'], [-7, 0, 'l'], [7, 0, 'l'], [-6, 1, 'm'], [6, 1, 'm']]) pts.push([cx + dx, y + dy, ch]);
  if (k === 2) for (const [dx, dy, ch] of [[-8, 0, 'm'], [8, 0, 'm'], [-7, 1, 'l'], [7, 1, 'l'], [0, -7, 'r']]) pts.push([cx + dx, y + dy, ch]);
  return pts;
}
// 근접 공격 '양손 내려치기' (Attack02, 사용자 요청 2026-12-07): 두 주먹을 머리 위로 모아 들었다가 땅을 내려친다.
// 보스 둘레의 영웅·성벽이 피해를 입는 공격이다 (피해는 디펜스 코드가 맡는다). 내려치는 칸은 4번(0부터)이다.
//  0 섬 / 1~2 두 주먹을 들어 머리 위로 모은다 / 3 힘을 모아 떤다 / 4 내려침 (불똥) / 5~6 땅을 타고 퍼지는 주황 충격파 / 7 먼지 / 8 섬
// 충격파 고리는 보스 발밑(칸 y 57)을 가운데로 한 원이다 (반지름 14 → 22 → 28칸). 땅에 깔리므로 몸 밑에 그린다.
// 마지막 고리(28칸)가 피해 반경이다: 디펜스는 sprite_scale 2.0으로 그려 약 56px, BossData.slam_radius [임시]. 반경을 바꾸면 여기 28도 함께 바꾼다.
const SLAM_ORDER = ['legA', 'legB', 'shA', 'body', 'shB', 'fiA', 'fiB'];
function shockRing(cx, cy, rx, ry, chs, gap) {
  const pts = [];
  for (let t = 0; t < 360; t += gap) {
    const a = t * Math.PI / 180, x = Math.round(cx + Math.cos(a) * rx), y = Math.round(cy + Math.sin(a) * ry);
    pts.push([x, y, chs[Math.round(t / gap) % chs.length], true]);
  }
  return pts;
}
function bossSlam(F0, up, inA, inB, landA, landB, cx, gy, top, ry) { // ry: 발밑(칸 y 57)의 격자 줄
  const F = (off, fx) => F0(off, fx, SLAM_ORDER); // 두 주먹을 몸 앞에 그린다
  // inA/inB: 들어 올릴 때 주먹이 가운데로 모이는 칸 수, landA/landB: 내려칠 때 주먹이 놓이는 [dx, dy]
  return [
    F(up(0, 0)),
    F({ ...up(-1, 0), fiA: [Math.round(inA / 2), Math.round(top / 2)], fiB: [Math.round(inB / 2), Math.round(top / 2)], shA: [0, -1], shB: [0, -1] }),
    F({ ...up(-1, 0), fiA: [inA, top], fiB: [inB, top], shA: [0, -2], shB: [0, -2] }),
    F({ ...up(-2, 0), fiA: [inA, top - 1], fiB: [inB, top - 1], shA: [0, -2], shB: [0, -2] }),
    F({ ...up(1, 0), fiA: landA, fiB: landB }, [...slamFx(cx - 6, gy, 0), ...slamFx(cx + 6, gy, 0)]),
    F({ ...up(1, 0), fiA: landA, fiB: landB }, [...shockRing(cx, ry, 14, 14, ['y', 'O', 'o'], 8), ...slamFx(cx, gy, 1)]),
    F({ ...up(0, 0), fiA: [landA[0], landA[1] - 1], fiB: [landB[0], landB[1] - 1] }, shockRing(cx, ry, 22, 22, ['O', 'o', 'y'], 5)),
    F(up(0, 0), [...shockRing(cx, ry, 28, 28, ['o', 'r', 'O', 'r'], 4), ...slamFx(cx, gy, 2)]),
    F(up(0, 0)),
  ];
}

function bossFrontFrames() {
  const F = (off, fx, order = ORDER) => partFrame(BOSS_FRONT, BOSS_FX, BOSS_FY, bossFrontPart, order, off, fx);
  const up = (d, fist) => ({ body: d, shA: d, shB: d, fiA: fist, fiB: fist });
  const idle = [[0, 0], [0, 0], [1, 0], [1, 1], [0, 1], [0, 0]].map(([d, f]) => F(up(d, f)));
  const walk = [[0, ''], [-1, 'A'], [0, ''], [1, ''], [0, ''], [-1, 'B'], [0, ''], [1, '']].map(([d, s]) => F({
    ...up(d, d), legA: s === 'A' ? -1 : 0, legB: s === 'B' ? -1 : 0, fiA: s === 'B' ? d - 1 : d, fiB: s === 'A' ? d - 1 : d,
  }));
  const both = (fx) => [...slamFx(6, 25, fx), ...slamFx(30, 25, fx)];
  const attack = [
    F(up(0, 0)),
    F(up(-1, -3)),
    F(up(-1, -6)),
    F(up(1, 2), both(0)),
    F(up(1, 1), both(1)),
    F(up(0, 0), both(2)),
    F(up(0, 0)),
  ];
  const death = breakFrames({
    art: BOSS_FRONT, shadow: shadowOf(BOSS_FRONT), X: BOSS_FX, Y: BOSS_FY, ground: 26, cx: 18, cy: 13, lift: 0.25,
    seeds: [[18, 3], [15, 9], [22, 9], [18, 15], [7, 9], [30, 9], [6, 21], [31, 21], [12, 23], [24, 23], [18, 20]],
    shine: 'a', puddle: ['b', 'd'], keep: 'roOy', bits: ['m', 'o'], bitsY: [6, 16], center: [18],
  });
  const slam = bossSlam(F, up, 6, -6, [5, 2], [-5, 2], 18, 26, -21, 57 - BOSS_FY);
  return { Idle: idle, Walk: walk, Attack01: attack, Attack02: slam, Death: death };
}
function bossRightFrames() {
  const F = (off, fx, order = ORDER) => partFrame(BOSS_RIGHT, BOSS_RX, BOSS_RY, bossRightPart, order, off, fx);
  const up = (d, fist) => ({ body: d, shA: d, shB: d, fiA: fist, fiB: fist });
  const idle = [[0, 0], [0, 0], [1, 0], [1, 1], [0, 1], [0, 0]].map(([d, f]) => F(up(d, f)));
  const walk = [[0, ''], [-1, 'A'], [0, ''], [1, ''], [0, ''], [-1, 'B'], [0, ''], [1, '']].map(([d, s]) => F({
    ...up(d, d), legA: s === 'A' ? -1 : 0, legB: s === 'B' ? -1 : 0,
    fiA: [s === 'A' ? 1 : s === 'B' ? -1 : 0, d], fiB: [s === 'A' ? -1 : s === 'B' ? 1 : 0, d],
  }));
  // 앞쪽 주먹 내지르기: 주먹 앞(오른쪽 끝 x 33 언저리, y 24)에 불똥
  const hit = (dx, k) => {
    const x = 33 + dx, y = 24;
    if (k === 0) return [[x + 1, y, 'y'], [x + 2, y - 1, 'O'], [x + 2, y + 1, 'O'], [x + 3, y - 2, 'o'], [x + 3, y + 2, 'o'], [x + 3, y, 'y']];
    if (k === 1) return [[x + 3, y - 2, 'o'], [x + 3, y + 2, 'o'], [x + 4, y, 'O']];
    return [[x + 5, y, 'r']];
  };
  const attack = [
    F(up(0, 0)),
    F({ ...up(0, 0), fiB: [-2, -1], shB: [-1, 0] }),
    F({ ...up(0, 0), fiB: [-3, -1], shB: [-1, 0] }),
    F({ ...up(0, 0), fiB: [5, 0], shB: [1, 0], body: [1, 0] }, hit(5, 0)),
    F({ ...up(0, 0), fiB: [5, 0], shB: [1, 0] }, hit(5, 1)),
    F({ ...up(0, 0), fiB: [2, 0] }, hit(2, 2)),
    F(up(0, 0)),
  ];
  const death = breakFrames({
    art: BOSS_RIGHT, shadow: shadowOf(BOSS_RIGHT), X: BOSS_RX, Y: BOSS_RY, ground: 28, cx: 17, cy: 14, lift: 0.25,
    seeds: [[20, 2], [15, 9], [20, 10], [16, 16], [4, 10], [28, 10], [6, 22], [28, 22], [11, 25], [21, 25], [16, 21]],
    shine: 'a', puddle: ['b', 'd'], keep: 'roOy', bits: ['m', 'o'], bitsY: [6, 16], center: [16],
  });
  const slam = bossSlam(F, up, 6, -5, [8, 2], [3, 2], 19, 28, -20, 57 - BOSS_RY);
  return { Idle: idle, Walk: walk, Attack01: attack, Attack02: slam, Death: death };
}

// ---------- 오크 궁수 (디펜스 원거리 몬스터, 2026-12-07 사용자 결정: 묶음의 오크·솔저 그림을 쓴다) ----------
// 옆모습은 묶음 1의 솔저(활 쏘기) 몸에 오크 얼굴을 칠한 그림(orc_archer.js가 만든 "Soldier/Orc face with shadows")이다.
// 앞모습은 묶음에 없어서 새로 그렸다 ([임시]): 둥근 쇠 투구(코 가리개), 초록 얼굴에 붉은 눈과 엄니, 붉은 옷과 가죽띠,
// 왼손(보는 쪽 오른쪽)에 활, 오른 어깨 위로 화살통 깃이 보인다. 크기는 옆모습과 같다 (발밑 y 57).
//  - 서기 6칸: 몸이 1칸 내려앉았다 오른다. 걷기 8칸: 다리를 번갈아 들고 몸이 오르내린다.
//  - 쏘기 9칸 (옆모습과 같은 박자): 활을 들어(1) 가슴 앞에 가로로 겨누고(2) 화살을 메겨 당긴다(3~6, 화살촉이 밝게). 7칸에서 쏘고(번쩍임) 8칸에서 거둔다.
//  - 쓰러짐: 앞모습은 블러드 몬스터처럼 부서진다(breakFrames), 옆모습은 묶음의 쓰러짐 그대로.
// 색: 묶음 그림과 이 앞모습 모두 orcTone으로 채도와 밝기를 낮춘다 (docs/art/defense_battlefield.md 3절. 검은 윤곽은 어두운 남보라로).
const ORC_PAL = {
  a: [0, 0, 0, 255],
  b: [66, 92, 107, 255], c: [96, 117, 129, 255], f: [111, 130, 141, 255], g: [127, 144, 154, 255], e: [155, 173, 183, 255], d: [197, 208, 213, 255], // 쇠 (어두운 → 밝은)
  o: [93, 119, 45, 255], m: [163, 190, 113, 255], // 얼굴 (오크 초록)
  i: [123, 8, 8, 255], k: [255, 255, 255, 255],    // 눈, 엄니
  n: [177, 158, 154, 255], h: [201, 192, 190, 255], // 장갑, 화살 깃·활시위
  y: [76, 26, 26, 255], s: [103, 32, 32, 255], u: [143, 56, 56, 255], // 옷 (어두운 → 밝은)
  r: [123, 78, 22, 255], q: [141, 101, 52, 255], w: [183, 140, 97, 255], // 가죽·활 나무, 띠 고리
  t: [67, 26, 11, 255], j: [31, 26, 26, 255],      // 바지, 신
  v: [83, 69, 69, 255],                            // 그림자 (묶음 그림의 그림자 색)
};
const ORC_X = 43, ORC_Y = 41; // 격자 첫 칸 (가운데 칸 7 → x 50, 신 아랫줄 15 → y 56)
const ORC_BODY = [
  '......aaa........', // 0 투구 끝
  '.....adeca.......',
  '....adeegca......',
  '...adeggfcba.....',
  '...aegffccba.....',
  '..abbbbbbbbba....', // 5 투구 테
  '...amimcmioa.....', // 6 눈, 코 가리개
  '...ammmmmmoa.....',
  '...aokmmmkoa.....', // 8 엄니
  '....aaoooaa......',
  '..aecsuuuscba....', // 10 어깨
  '..anssuuussna....',
  '..ahsqrwrqsha....', // 12 띠
  '...asuyyyusa.....',
  '...atta.atta.....', // 14 다리
  '...ajja.ajja.....',
  '...vvvvvvvvv.....', // 16 그림자
  '..vvvvvvvvvvv....',
  '....vvvvvvv......',
];
// 활 (손에 든 옆모습): [칸, 줄, 글자]. 시위는 끝과 끝을 곧게 잇는다.
const ORC_BOW_SIDE = [[12, 6, 'q'], [13, 7, 'q'], [13, 8, 'r'], [14, 9, 'r'], [14, 10, 'r'], [14, 11, 'r'], [14, 12, 'r'], [13, 13, 'r'], [13, 14, 'q'], [12, 15, 'q'],
  [12, 7, 'h'], [12, 8, 'h'], [13, 9, 'h'], [13, 10, 'h'], [13, 11, 'h'], [13, 12, 'h'], [12, 13, 'h'], [12, 14, 'h'], [12, 11, 'j']];
// 몸 앞에 겨눈 활: 보는 쪽으로 겨눠 활이 가슴 앞에 가로로 휜 모양으로 보인다 (세로 막대는 옷에 묻혀 안 보였다). 몸 위에서도 윤곽을 두른다.
const ORC_BOW_AIM = [[2, 9, 'q'], [3, 10, 'q'], [4, 11, 'q'], [5, 11, 'r'], [6, 12, 'r'], [7, 12, 'j'], [8, 12, 'r'], [9, 11, 'r'], [10, 11, 'r'], [11, 10, 'r'], [12, 9, 'q']];
const ORC_QUIVER = [[2, 8, 'k'], [3, 8, 'h'], [2, 9, 'h']]; // 오른 어깨 위 화살 깃
function orcPart(r, c) { if (r >= 14 && r <= 15) return c <= 7 ? 'legL' : 'legR'; if (r >= 16) return 'shadow'; return 'body'; }
// off: 부위별로 내려가는 칸 수. bow: 'side' | 'raise' | 'aim'. fx: [칸, 줄, 글자] (몸과 함께 움직인다)
function orcFront(off, bow = 'side', fx = []) {
  const g = blank();
  const put = (x, y, ch) => { const X = ORC_X + x, Y = ORC_Y + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
  const parts = (want, d) => ORC_BODY.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && orcPart(y, x) === want) put(x, y + d, ch); }));
  parts('shadow', 0);
  // 몸이 올라가도 다리 위가 비지 않게 몸 아랫줄을 제자리에 한 번 깐다
  [...ORC_BODY[13]].forEach((ch, x) => { if (ch !== '.') put(x, 13, ch); });
  parts('legL', off.legL || 0); parts('legR', off.legR || 0);
  const d = off.body || 0;
  parts('body', d);
  // 활·화살통·효과는 따로 윤곽을 두른다
  const extra = [...ORC_QUIVER, ...(bow === 'aim' ? ORC_BOW_AIM : ORC_BOW_SIDE.map(([x, y, ch]) => (bow === 'raise' ? [x - 1, y - 1, ch] : [x, y, ch])))];
  const lay = blank();
  for (const [x, y, ch] of extra) { const X = ORC_X + x, Y = ORC_Y + y + d; if (X > 0 && Y > 0 && X < C - 1 && Y < C - 1) lay[Y][X] = ch; }
  const over = bow === 'aim'; // 겨눈 활은 몸 위라 몸 쪽에도 윤곽
  for (let y = 1; y < C - 1; y++) for (let x = 1; x < C - 1; x++) if (lay[y][x] !== '.' && lay[y][x] !== 'a') for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (lay[y + b][x + a] === '.' && (over || g[y + b][x + a] === '.' || g[y + b][x + a] === 'v')) g[y + b][x + a] = 'a';
  for (let y = 0; y < C; y++) for (let x = 0; x < C; x++) if (lay[y][x] !== '.') g[y][x] = lay[y][x];
  for (const [x, y, ch] of fx) put(x, y + d, ch);
  return g;
}
// 겨눈 활에 메긴 화살 (보는 쪽으로 향해 화살촉 점만 보인다), 쏘는 번쩍임
const ORC_ARROW = [[7, 13, 'e']];
const ORC_ARROW_DRAWN = [[7, 13, 'k'], [7, 14, 'd']]; // 당기면 화살촉이 활 앞으로 밝게 나온다
const ORC_SHOT = [[7, 14, 'k'], [6, 13, 'd'], [8, 13, 'd'], [6, 15, 'd'], [8, 15, 'd'], [5, 14, 'h'], [9, 14, 'h'], [7, 16, 'h'], [7, 17, 'd']];
function orcFrames() {
  const all = (d, extra = {}) => ({ body: d, ...extra });
  const idle = [0, 0, 1, 1, 0, 0].map((d) => orcFront(all(d)));
  const walk = [[0, ''], [-1, 'A'], [0, ''], [1, ''], [0, ''], [-1, 'B'], [0, ''], [1, '']].map(([d, s]) => orcFront(all(d, s === 'A' ? { legL: -1 } : s === 'B' ? { legR: -1 } : {})));
  const attack = [
    orcFront(all(0)),
    orcFront(all(0), 'raise'),
    orcFront(all(0), 'aim'),
    orcFront(all(0), 'aim', ORC_ARROW),
    orcFront(all(-1), 'aim', ORC_ARROW_DRAWN),
    orcFront(all(-1), 'aim', ORC_ARROW_DRAWN),
    orcFront(all(-1), 'aim', ORC_ARROW_DRAWN),
    orcFront(all(1), 'aim', ORC_SHOT),
    orcFront(all(0), 'aim'),
  ];
  // 쓰러짐 그림: 서 있는 앞모습(활 포함)을 글자 줄로 뽑아 부순다
  const still = orcFront(all(0));
  const art = [], shadow = [];
  for (let y = 0; y < 20; y++) { let r = ''; for (let x = 0; x < 18; x++) { const ch = still[ORC_Y + y][ORC_X + x]; r += ch; if (ch === 'v') shadow.push([x, y]); } art.push(r); }
  const death = breakFrames({
    art, shadow, X: ORC_X, Y: ORC_Y, ground: 16, cx: 7.5, cy: 8, lift: 0.3,
    seeds: [[7, 1], [5, 4], [9, 4], [7, 7], [4, 11], [10, 11], [7, 11], [5, 14], [9, 14], [14, 10]],
    shine: 'b', puddle: ['y', 's'], keep: 'kdh', bits: ['b', 'u'], bitsY: [2, 8], center: [7],
  });
  return { Idle: idle, Walk: walk, Attack01: attack, Death: death };
}
// 색 낮추기: 채도 60%, 밝기 90%. 아주 어두운 곳(윤곽)은 검정 대신 남보라 #1c1722 쪽으로.
function orcTone(cell) {
  const o = new Uint8Array(cell);
  for (let i = 0; i < o.length; i += 4) {
    if (!o[i + 3]) continue;
    let [r, g, b] = [o[i], o[i + 1], o[i + 2]];
    const l = (Math.max(r, g, b) + Math.min(r, g, b)) / 2;
    [r, g, b] = [r, g, b].map((c) => (l + (c - l) * 0.6) * 0.9);
    const dark = Math.max(0, 1 - l / 40); // 윤곽에 가까울수록 남보라를 섞는다
    [r, g, b] = [[r, 28], [g, 23], [b, 34]].map(([c, t]) => Math.round(c + (t - c) * dark));
    o[i] = r; o[i + 1] = g; o[i + 2] = b;
  }
  return o;
}

// ---------- 만들기 ----------
const MONSTERS = {
  'Demon_A': { pal: DEMON_PAL, front: demonFrames, side: [2.1, 50, 59, 50, 58] }, // 옆모습: 발 아래 윤곽(y 58)의 아래 끝을 y 58에 두고 2.1배 → 높이 46칸 (앞모습과 같다)
  // 묶음 그림이 아닌 몬스터: right로 오른쪽 모습도 만들고, out 폴더(assets/monsters/<이름>/)에 바로 쓴다. 방향 없는 그림(탐색 전투용)은 오른쪽과 같다.
  'Fortress_Boss': { pal: BOSS_PAL, front: bossFrontFrames, right: bossRightFrames, out: path.join(__dirname, '..', '..', 'assets', 'monsters', 'fortress_boss') },
  'Blood Monster_A': { pal: BLOOD_PAL, front: bloodFrames, side: [5 / 3, 50, 57, 50, 58] }, // 옆모습: 그림자 윗줄(y 57)을 y 58에 두고 5/3배 → 발 y 57, 높이 30칸 (앞모습과 같다)
  // 묶음 1의 오크 얼굴 솔저. src: 읽을 옆모습 폴더, read: 옆모습 파일 이름 (공격은 활 쏘기 Attack03), tone: 모든 방향의 색 낮추기, base: 방향 없는 그림도 쓴다
  'Orc_Archer': { pal: ORC_PAL, front: orcFrames, tone: orcTone, base: true, src: path.join(PACK1, 'Soldier', 'Orc face with shadows'), out: path.join(PACK1, 'Soldier', 'Orc archer directions'),
    read: { Idle: 'Soldier_Idle', Walk: 'Soldier_Walk', Attack01: 'Soldier_Attack03', Death: 'Soldier_Death' } },
};
for (const [m, spec] of Object.entries(MONSTERS)) {
  const src = spec.src || path.join(PACK, m, `${m} with shadows`);
  const out = spec.out || path.join(PACK, m, `${m} directions`);
  fs.mkdirSync(out, { recursive: true });
  const front = spec.front();
  const own = spec.right && spec.right();
  for (const anim of ['Idle', 'Walk', 'Attack01', 'Death', ...(own && own.Attack02 ? ['Attack02'] : [])]) {
    let right = own ? own[anim].map((g) => toRgba(g, spec.pal)) : cellsOf(readPng(path.join(src, `${spec.read ? spec.read[anim] : m + '_' + anim}.png`)));
    const tone = spec.tone || ((c) => c);
    right = right.map(tone);
    if (spec.side) right = right.map((c) => upscaleCell(c, ...spec.side));
    const save = (dir, cells) => { const s = sheetOf(cells); writePng(path.join(out, `${m}_${anim}_${dir}.png`), s.w, s.h, s.rgba); };
    save('right', right);
    if (own || spec.base) { const sh = sheetOf(right); writePng(path.join(out, `${m}_${anim}.png`), sh.w, sh.h, sh.rgba); }
    save('left', right.map(mirrorCell));
    // 쓰러짐 앞모습은 칸 수가 옆모습과 다르다 (부서지는 7칸, 옆모습 4칸)
    if (anim !== 'Death' && !own && front[anim].length !== right.length) throw new Error(`${m} ${anim} 앞모습 칸 수 ${front[anim].length} != ${right.length}`);
    save('front', front[anim].map((g) => tone(toRgba(g, spec.pal))));
    console.log(m, anim, right.length + '칸');
  }
}
