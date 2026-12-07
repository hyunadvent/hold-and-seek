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
  return { Idle: idle, Walk: walk, Attack01: attack };
}

// ---------- 만들기 ----------
const MONSTERS = {
  'Demon_A': { pal: DEMON_PAL, front: demonFrames },
  'Blood Monster_A': { pal: BLOOD_PAL, front: bloodFrames },
};
for (const [m, spec] of Object.entries(MONSTERS)) {
  const src = path.join(PACK, m, `${m} with shadows`);
  const out = path.join(PACK, m, `${m} directions`);
  fs.mkdirSync(out, { recursive: true });
  const front = spec.front();
  for (const anim of ['Idle', 'Walk', 'Attack01']) {
    const im = readPng(path.join(src, `${m}_${anim}.png`));
    const right = cellsOf(im);
    const save = (dir, cells) => { const s = sheetOf(cells); writePng(path.join(out, `${m}_${anim}_${dir}.png`), s.w, s.h, s.rgba); };
    save('right', right);
    save('left', right.map(mirrorCell));
    if (front[anim].length !== right.length) throw new Error(`${m} ${anim} 앞모습 칸 수 ${front[anim].length} != ${right.length}`);
    save('front', front[anim].map((g) => toRgba(g, spec.pal)));
    console.log(m, anim, right.length + '칸');
  }
}
