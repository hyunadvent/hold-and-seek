// 묶음 몬스터(데몬, 블러드 몬스터)의 방향별 그림을 만든다. node tools/monster_sprite/directions.js
// 묶음 그림은 오른쪽 옆모습뿐이다. 디펜스는 앞(몬스터가 성벽 쪽 = 화면 아래로 온다), 탐색 전투는 왼쪽이 필요하다.
//  - 오른쪽: 묶음 그림 그대로 (서기, 걷기, 공격1).
//  - 왼쪽: 오른쪽 그림의 칸마다 좌우를 뒤집는다 (발 기준점 x 50 그대로. battle_monster.gd가 뒤집는 것과 같다).
//  - 앞: 새로 그린다. 묶음 그림의 색만 쓰고, 칸 수와 칸마다의 들썩임은 오른쪽 그림에 맞췄다.
// 묶음 그림을 바탕으로 한 그림이라 저장소에 넣지 않고, 묶음 폴더 안 "<몬스터>/<몬스터> directions"에 만든다.
// 파일 이름: <몬스터>_<동작>_<방향>.png (동작 Idle, Walk, Attack01 / 방향 right, left, front). 칸 100x100, 발밑 (50, 57).
const zlib = require('zlib'), fs = require('fs'), path = require('path');
const { writePng } = require('../chris_sprite/png');
const PACK = path.join(__dirname, '..', '..', 'assets', 'Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A', 'Characters(100x100 split)');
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
// 뿔 둘, 주황 눈 둘, 붉은 몸. 큰 낫(초승달 칼날)을 화면 왼쪽 손에 세워 든다. 꼬리는 화면 오른쪽 뒤로 보인다.
// 공격: 낫을 머리 위로 들었다가(1~3칸) 앞(화면 아래)으로 내리찍고 흰 베기 빛이 남는다(4~6칸).
const DEMON_PAL = {
  a: [0, 0, 0, 255], b: [101, 84, 87, 255], d: [123, 106, 107, 255], e: [141, 128, 128, 255], c: [154, 145, 143, 255], // 윤곽, 뿔
  j: [74, 20, 44, 255], f: [111, 26, 41, 255], g: [126, 34, 42, 255], h: [151, 47, 52, 255], i: [166, 72, 58, 255],  // 몸 (어두운 → 밝은)
  k: [215, 153, 112, 255],                                                                                           // 눈
  s: [117, 75, 56, 255], q: [92, 44, 38, 255],                                                                       // 낫 자루
  o: [77, 90, 83, 255], r: [126, 136, 129, 255], u: [146, 152, 148, 255], t: [166, 171, 168, 255],                   // 낫 칼날
  W: [244, 237, 234, 255], X: [210, 206, 204, 255], Y: [177, 169, 166, 255],                                         // 베기 빛
  v: [83, 69, 69, 255],                                                                                              // 그림자
};
const DX = 40; // 앞모습 격자의 첫 칸 x (가운데 = 50)
const DEMON_HEAD = [
  '...aa..........aa...', // 38
  '..aca..........aca..', // 39
  '..abea........aeba..', // 40
  '...abda......adba...', // 41
  '....abdaaaaaadba....', // 42
  '.....aghhhhhhga.....', // 43
  '....aghiihhiihga....', // 44
  '....aghkkhhkkhga....', // 45
  '....afhhhjjhhhfa....', // 46
  '.....afggggggfa.....', // 47
  '......aaffffaa......', // 48
];
const DEMON_BODY = [
  '......agghhhhgga....', // 49
  '.....agfhhiihhfga...', // 50
  '.....afghhhhhhgfa...', // 51  꼬리는 따로
  '.....aafghhhhgfaa...', // 52
  '......aagffffgaa....', // 53
];
const DEMON_TAIL = [
  '................aa..', // 49
  '...............ahfa.', // 50
  '...............afa..', // 51
  '..............afa...', // 52
];
const DEMON_HANDS = [ // 낫을 쥔 화면 왼쪽 손, 늘어뜨린 화면 오른쪽 손
  '....ahga....aghga...', // 51
  '....aaa......aaa....', // 52
];
// 다리: [왼다리, 오른다리] 각각 들었는지(위로 1칸)
function demonLegs(g, dy, lift) {
  const leg = ['afga', 'afga', 'aaaa'];
  stamp(g, lift[0] ? leg.slice(0, 2).concat(['aaaa']) : leg, DX + 6, 54 + dy - (lift[0] ? 1 : 0));
  stamp(g, lift[1] ? leg.slice(0, 2).concat(['aaaa']) : leg, DX + 10, 54 + dy - (lift[1] ? 1 : 0));
}
// 세워 든 낫: 칼날이 화면 왼쪽으로 굽는다. y0은 칼날 맨 위.
const SCYTHE_UP = [
  '.aa...', // 0
  'atra..', // 1
  'aurta.', // 2
  'aourta', // 3
  'aourta', // 4
  '.aoura', // 5
  '..aoua', // 6
  '...aqa', // 7  자루
  '...asa', // 8
  '...aqa', // 9
  '....a.', // 10
];
// 앞으로 내리찍은 낫: 칼날이 가로로 눕는다.
const SCYTHE_DOWN = [
  '..aaaaaaaaaaaa......',
  '.atttuuurrrrooaaaa..',
  'aattuuurrroooaasqa..',
  '.aaaaaaaaaaaaa.aa...',
];
const SLASH = [
  ['.WWWWWWWWWWWWWWWW...', '..XXXWWWWWWWWXXX....', '.....YYYXXXYYY......'],
  ['..XXXWWWWWWWXXX.....', '.....YYYYYYYY.......'],
  ['......YYYYYY........'],
];
const SHADOW = [
  '...vvvvvvvvvvvvvv...',
  '..vvvvvvvvvvvvvvvv..',
  '...vvvvvvvvvvvvvv...',
  '.....vvvvvvvvvv.....',
];
function demonFront(dy, lift, pose) {
  const g = blank();
  stamp(g, SHADOW, DX, 56);
  stamp(g, DEMON_TAIL, DX, 49, 0, dy);
  demonLegs(g, dy, lift);
  stamp(g, DEMON_BODY, DX, 49, 0, dy);
  stamp(g, DEMON_HEAD, DX, 38, 0, dy);
  if (pose === 'down') {
    stamp(g, ['.....agga.....agga..', '......aa.......aa...'], DX, 51 + dy); // 두 손을 앞으로
  } else {
    stamp(g, DEMON_HANDS, DX, 51, 0, dy);
  }
  if (pose === 'hold') stamp(g, SCYTHE_UP, DX - 1, 43, 0, dy);
  else if (pose === 'raise1') stamp(g, SCYTHE_UP, DX - 1, 39, 0, dy);
  else if (pose === 'raise2') stamp(g, SCYTHE_UP, DX - 1, 35, 0, dy);
  else if (pose === 'down') stamp(g, SCYTHE_DOWN, DX - 1, 53, 0, dy);
  return g;
}
function demonFrames() {
  const idle = [0, 0, -1, -1, 0, 0].map((dy) => demonFront(dy, [0, 0], 'hold'));
  const walk = [[0, [0, 0]], [-1, [1, 0]], [0, [0, 0]], [1, [0, 0]], [0, [0, 0]], [-1, [0, 1]], [0, [0, 0]], [1, [0, 0]]]
    .map(([dy, lift]) => demonFront(dy, lift, 'hold'));
  const attack = [
    demonFront(0, [0, 0], 'hold'),
    demonFront(1, [0, 0], 'raise1'),
    demonFront(2, [0, 0], 'raise2'),
    demonFront(2, [0, 0], 'raise2'),
  ];
  for (let k = 0; k < 3; k++) { const g = demonFront(0, [0, 0], 'down'); stamp(g, SLASH[k], DX - 1, 58); attack.push(g); }
  return { Idle: idle, Walk: walk, Attack01: attack };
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
  return { Idle: idle, Walk: walk, Attack01: attack, Death: bloodDeathFrames() };
}

// 쓰러짐 (사용자 요청: 뿅 사라지지 않고 부서지며 없어진다). 7칸, 한 번.
//  0: 몸에 금이 간다 (조각 사이 경계가 검게 갈라진다)
//  1: 조각이 1칸씩 벌어진다
//  2: 조각이 둘레로 튄다 (위 조각은 살짝 솟는다). 조각마다 윤곽을 둘러 따로 보이게 한다
//  3: 조각이 떨어지며 납작해진다
//  4: 땅(발 높이)에 떨어져 돌무더기처럼 쌓인다
//  5: 무더기가 반쯤 부스러지고 피가 고인다
//  6: 피 웅덩이와 부스러기 몇 개만 남는다
// 조각: 그림 위에 씨앗 점 11개를 두고 가장 가까운 씨앗끼리 묶는다 (모양은 [임시], 씨앗 자리를 바꾸면 깨지는 모양이 바뀐다).
const BLOOD_SEEDS = [[17, 2], [12, 7], [23, 7], [17, 12], [10, 15], [25, 15], [4, 19], [31, 19], [14, 20], [21, 20], [17, 24]]; // [x, y]
function bloodDeathFrames() {
  const seedOf = (x, y) => { let b = 0, bd = 1e9; BLOOD_SEEDS.forEach(([sx, sy], i) => { const d = (x - sx) ** 2 + (y - sy) ** 2; if (d < bd) { bd = d; b = i; } }); return b; };
  const cells = []; // [x, y, ch, 조각]
  BLOOD_FRONT.forEach((r, y) => [...r].forEach((ch, x) => { if (ch !== '.' && ch !== 'v') cells.push([x, y, ch, seedOf(x, y)]); }));
  const owner = new Map(cells.map(([x, y, , p]) => [x + ',' + y, p]));
  const isCrack = (x, y, p) => [[1, 0], [0, 1]].some(([a, b]) => { const q = owner.get((x + a) + ',' + (y + b)); return q !== undefined && q !== p; });
  const pieces = BLOOD_SEEDS.map((_, p) => cells.filter((c) => c[3] === p).map(([x, y, ch]) => [x, y, ch]));
  const top = pieces.map((pc) => Math.min(...pc.map((c) => c[1])));
  const bottom = pieces.map((pc) => Math.max(...pc.map((c) => c[1])));
  const hash = (x, y, k) => { let h = (x * 73856093) ^ (y * 19349663) ^ (k * 83492791); h = (h ^ (h >>> 13)) * 1274126177; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
  const GROUND = 25; // 다리 아래 윤곽 줄 (y 57)
  const shine = (ch) => (ch === 'a' ? 'e' : ch); // 떨어져 나간 조각 안의 검은 금은 어두운 살로 메운다
  // 조각 하나를 따로 그려 윤곽을 두른 뒤 덮는다
  const drawPiece = (g, pts) => {
    const P = blank();
    for (const [x, y, ch] of pts) { const X = BLOOD_X + x, Y = BLOOD_Y + y; if (X >= 1 && Y >= 1 && X < C - 1 && Y < C - 1) P[Y][X] = ch; }
    const add = [];
    for (let y = 1; y < C - 1; y++) for (let x = 1; x < C - 1; x++) if (P[y][x] === '.' && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => P[y + b][x + a] !== '.' && P[y + b][x + a] !== 'a')) add.push([x, y]);
    for (const [x, y] of add) P[y][x] = 'a';
    for (let y = 0; y < C; y++) for (let x = 0; x < C; x++) if (P[y][x] !== '.') g[y][x] = P[y][x];
  };
  const frame = (k) => {
    const g = blank();
    const put = (x, y, ch) => { const X = BLOOD_X + x, Y = BLOOD_Y + y; if (X >= 0 && Y >= 0 && X < C && Y < C) g[Y][X] = ch; };
    const shadowKeep = [1, 1, 0.8, 0.5, 0.25, 0, 0][k];
    for (const [x, y] of BLOOD_SHADOW) if (hash(x, y, 9) < shadowKeep) put(x, y, 'v');
    if (k >= 5) { // 피 웅덩이
      const w = k === 5 ? 7 : 10;
      for (let x = 18 - w; x <= 17 + w; x++) { put(x, GROUND, 'e'); if (Math.abs(x - 17.5) < w - 2) put(x, GROUND + 1, 'g'); }
    }
    if (k <= 1) { // 한 덩어리: 금이 가거나 1칸씩 벌어진다
      for (const [x, y, ch, p] of cells) {
        const [sx, sy] = BLOOD_SEEDS[p];
        const ox = k === 1 ? Math.sign(Math.round((sx - 17.5) / 4)) : 0, oy = k === 1 && sy < 10 ? -1 : 0;
        let c = ch;
        if (k === 0 && isCrack(x, y, p) && c !== 'a' && hash(x, y, 1) < 0.8) c = 'a';
        put(x + ox, y + oy, c);
      }
      return g;
    }
    // 아래 조각부터 그려 위 조각이 앞에 오게 한다
    const order = BLOOD_SEEDS.map((_, p) => p).sort((p, q) => bottom[q] - bottom[p]);
    for (const p of order) {
      const [sx, sy] = BLOOD_SEEDS[p];
      const spread = [0, 0, 0.5, 0.6, 0.65, 0.7, 0.7][k];
      const ox = Math.round((sx - 17.5) * spread) + (sx === 17 ? (p % 2 ? 2 : -2) * (k - 1) / 2 | 0 : 0);
      const h = bottom[p] - top[p] + 1;
      let pts;
      // 2칸: 가운데에서 둘레로 튄다
      if (k === 2) { const oy = Math.min(Math.round((sy - 13) * 0.35) - 1, GROUND - 1 - bottom[p]); pts = pieces[p].map(([x, y, ch]) => [x + ox, y + oy, shine(ch)]); }
      else {
        // 떨어지며 납작해진다: 조각 높이를 줄여 바닥(GROUND - 1)에 붙인다
        const H = k === 3 ? Math.max(3, Math.round(h * 0.6)) : Math.min(h, 4);
        const base = k === 3 ? Math.round(bottom[p] + (GROUND - 1 - bottom[p]) * 0.6) : GROUND - 1;
        pts = pieces[p].map(([x, y, ch]) => [x + ox, base - Math.floor((bottom[p] - y) * H / h), shine(ch)]);
        if (k >= 5) pts = pts.filter(([x, y]) => hash(x, y, k + p) < (k === 5 ? 0.45 : 0.1));
      }
      if (k >= 5) for (const [x, y, ch] of pts) put(x, y, ch === 'f' || ch === 'i' ? ch : hash(x, y, 3) < 0.5 ? 'e' : 'g');
      else drawPiece(g, pts);
    }
    // 튀는 부스러기
    if (k >= 2 && k <= 4) for (let i = 0; i < 10; i++) {
      const x = Math.round(17.5 + (hash(i, 1, 7) - 0.5) * (14 + k * 8)), y = k === 4 ? GROUND - (i % 2) : Math.round(6 + hash(i, 2, k) * 16 + (k - 2) * 6);
      put(x, Math.min(y, GROUND), i % 3 ? 'e' : 'g');
    }
    return g;
  };
  return [0, 1, 2, 3, 4, 5, 6].map(frame);
}

// ---------- 만들기 ----------
const MONSTERS = {
  'Demon_A': { pal: DEMON_PAL, front: demonFrames },
  'Blood Monster_A': { pal: BLOOD_PAL, front: bloodFrames, side: [5 / 3, 50, 57, 50, 58] }, // 옆모습: 그림자 윗줄(y 57)을 y 58에 두고 5/3배 → 발 y 57, 높이 30칸 (앞모습과 같다)
};
for (const [m, spec] of Object.entries(MONSTERS)) {
  const src = path.join(PACK, m, `${m} with shadows`);
  const out = path.join(PACK, m, `${m} directions`);
  fs.mkdirSync(out, { recursive: true });
  const front = spec.front();
  for (const anim of ['Idle', 'Walk', 'Attack01', 'Death']) {
    const im = readPng(path.join(src, `${m}_${anim}.png`));
    let right = cellsOf(im);
    if (spec.side) right = right.map((c) => upscaleCell(c, ...spec.side));
    const save = (dir, cells) => { const s = sheetOf(cells); writePng(path.join(out, `${m}_${anim}_${dir}.png`), s.w, s.h, s.rgba); };
    save('right', right);
    save('left', right.map(mirrorCell));
    if (!front[anim]) { console.log(m, anim, '앞모습 없음'); continue; } // 데몬 쓰러짐 앞모습은 아직 없다
    // 쓰러짐 앞모습은 칸 수가 옆모습과 다르다 (부서지는 7칸, 옆모습 4칸)
    if (anim !== 'Death' && front[anim].length !== right.length) throw new Error(`${m} ${anim} 앞모습 칸 수 ${front[anim].length} != ${right.length}`);
    save('front', front[anim].map((g) => toRgba(g, spec.pal)));
    console.log(m, anim, right.length + '칸');
  }
}
