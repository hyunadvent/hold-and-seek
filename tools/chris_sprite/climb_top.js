// 사다리 오르내리기 그림 (영웅 5명이 함께 쓰는 틀): 위에서 내려다본 모습.
// 정수리(머리카락·모자·투구)와 어깨가 보이고, 두 손을 머리 위로 뻗어 사다리를 잡는다. 다리는 가려진다.
// 2칸: 왼손이 위 / 오른손이 위로 번갈아 올라간다. 무기는 등에 멘다 (영웅마다 weapon 함수로 그린다).
// 칸 좌표(64x48)로 그린다. 기준점(발) x 32, y 41. 몸 가운데 x 31.5.
// 글자는 역할 이름이다. 영웅마다 map으로 자기 팔레트 글자에 맞춘다:
//   O 윤곽 / A B C 머리 위 (밝은 → 어두운) / D E F 옷 (밝은 → 어두운) / K L 손 (밝은, 그늘) / S 소매
const CW = 64, CH = 48;
const X0 = 23; // 틀의 첫 칸 x

// 어깨와 등 (머리 밑에 깔린다). 머리 아래로 등이 조금 보인다.
const BACK = [
  '...OOOOOOOOOOOO...', // 29
  '..ODDDDEEEEEEEEO..', // 30
  '.ODDDEEEEEEEEEEFO.', // 31
  '.ODDEEEEEEEEEEEFO.', // 32
  '.ODEEEEEEEEEEEEFO.', // 33
  '.ODEEEEEEEEEEEFFO.', // 34
  '.OEEEEEEEEEEEEFFO.', // 35
  '.OEEEEEEEEEEEFFFO.', // 36
  '..OEEEEEEEEEFFFO..', // 37
  '...OFFEEEEEFFFO...', // 38
  '....OOOOOOOOOO....', // 39
];
// 정수리: 위에서 본 머리. 빛은 왼쪽 위, 그늘은 오른쪽 아래.
const HEAD = [
  '......OOOOOO......', // 24
  '....OOBAAABBOO....', // 25
  '...OBAAAABBBBBO...', // 26
  '...OBAABBBBBBCO...', // 27
  '...OBABBBCBBBCO...', // 28
  '...OBBBBCCBBCCO...', // 29
  '...OBBBBBBBBCCO...', // 30
  '...OCBBBBBBBCCO...', // 31
  '...OCCBBBBBCCCO...', // 32
  '....OCCCCCCCCO....', // 33
  '.....OOCCCCOO.....', // 34
];

const blank = () => Array.from({ length: CH }, () => Array(CW).fill('.'));
const inside = (x, y) => x >= 0 && y >= 0 && x < CW && y < CH;
function put(g, x, y, ch) { if (inside(x, y)) g[y][x] = ch; }
function stampRows(g, rows, y0, map, dy = 0) {
  rows.forEach((r, i) => [...r].forEach((ch, c) => { if (ch !== '.') put(g, X0 + c, y0 + i + dy, map[ch] ?? ch); }));
}
function over(dst, src) { for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (src[y][x] !== '.') dst[y][x] = src[y][x]; return dst; }
function outline(g, o) {
  const add = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    if (g[y][x] !== '.') continue;
    for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const X = x + a, Y = y + b;
      if (inside(X, Y) && g[Y][X] !== '.' && g[Y][X] !== o) { add.push([x, y]); break; }
    }
  }
  for (const [x, y] of add) g[y][x] = o;
  return g;
}
function line(x0, y0, x1, y1) {
  const pts = []; const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx + dy, x = x0, y = y0;
  for (;;) { pts.push([x, y]); if (x === x1 && y === y1) break; const e2 = 2 * err; if (e2 >= dy) { err += dy; x += sx; } if (e2 <= dx) { err += dx; y += sy; } }
  return pts;
}

// spec:
//   map: 역할 글자 → 팔레트 글자 (O A B C D E F K L S)
//   head: 머리 위 그림을 바꿀 때 (HEAD와 같은 크기, 24줄부터). 없으면 HEAD.
//   headExtra(g, put): 머리 위에 덧그리기 (투구 깃털, 모자 십자 등)
//   weapon(g, put, line): 등에 멘 무기. 어깨 위, 머리 아래에 그린다 (윤곽은 따로 두른다).
//   weaponOver: 무기가 머리보다 위에 보일 칸 (예: 머리 위로 솟은 손잡이)
function climbTopFrames(spec) {
  const m = spec.map;
  const O = m.O;
  const mk = (k) => {
    const g = blank();
    stampRows(g, BACK, 29, m);
    if (spec.weapon) { const W = blank(); spec.weapon(W, put, line, k); over(g, outline(W, O)); }
    const H = blank(); stampRows(H, spec.head || HEAD, 24, m); if (spec.headExtra) spec.headExtra(H, put, k); over(g, H);
    if (spec.weaponOver) { const W = blank(); spec.weaponOver(W, put, line, k); over(g, outline(W, O)); }
    // 팔: 어깨에서 머리 옆을 지나 위로 곧게 뻗는다. 손(2x2)이 사다리를 잡는다.
    const arm = (x, hy) => {
      const A = blank();
      for (let y = hy + 2; y <= 31; y++) { put(A, x, y, m.S); put(A, x + 1, y, m.E); }
      put(A, x, hy, m.K); put(A, x + 1, hy, m.K); put(A, x, hy + 1, m.K); put(A, x + 1, hy + 1, m.L);
      over(g, outline(A, O));
    };
    arm(24, k ? 22 : 19); // 왼손
    arm(38, k ? 19 : 22); // 오른손
    return g;
  };
  return [mk(0), mk(1)];
}

module.exports = { climbTopFrames, HEAD };
