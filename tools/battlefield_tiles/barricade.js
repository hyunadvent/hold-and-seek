// 디펜스 장애물 그림: 말뚝 방책 (docs/art/defense_battlefield.md 4-1의 4): node tools/battlefield_tiles/barricade.js
// 만드는 것: assets/tiles/battlefield/barricade.png (가로 2칸: 멀쩡한 것 (0,0), 부서진 것 (56,0). 칸마다 56x20).
// 위에서 본 가시 방책: 가운데 통나무(길이 48)에 끝을 깎은 말뚝을 X자로 꿰어, 말뚝 끝이 양쪽으로 비스듬히 솟는다.
// 판은 놓을 때 돌리므로, 어느 쪽으로 돌려도 어색하지 않게 위에서 본 모양으로 그렸다.
// 기준점 (28, 10): 장애물 판의 가운데. 통나무가 판(길이 48, 두께 6) 자리와 같다 (판정은 그림과 상관없이 그대로).
// 색은 문서 3절의 나무 경사. 외곽선은 가장 어두운 나무. 빛은 왼쪽 위 (돌리지 않았을 때). 모양은 [임시].
const path = require('path');
const { writePng } = require('../chris_sprite/png');
const { hex } = require('./build');
const OUT = path.join(__dirname, '..', '..', 'assets', 'tiles', 'battlefield', 'barricade.png');
const WOOD = ['#2a1d15', '#43301f', '#5e452c', '#7a5c3b'].map(hex);
const TIP = hex('#9a9284');  // 깎은 말뚝 끝 (밝은 속나무, 돌 경사의 가장 밝은 색을 빌린다)
const ROPE = hex('#7e6a4e'); // 묶은 줄 (흙 경사)
const SHADOW = [0x0c, 0x0a, 0x14, 115];
const CW = 56, CH = 20, OX = 28, OY = 10;

function cell(broken) {
  const px = Array.from({ length: CW * CH }, () => null);
  const set = (x, y, c) => { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < CW && y < CH && c) px[y * CW + x] = c; };
  const get = (x, y) => (x >= 0 && y >= 0 && x < CW && y < CH ? px[y * CW + x] : null);
  const gapL = OX - 3, gapR = OX + 2; // 부서진 것: 가운데가 부러져 벌어진 자리
  const inGap = (x) => broken && x >= gapL && x <= gapR;
  // 말뚝: 통나무를 X자로 지나는 두 막대. 끝은 깎여 밝다.
  const stake = (cx, lean, missing, fallen) => {
    if (missing) return;
    for (let t = -8; t <= 8; t++) {
      let x = cx + t * lean * 0.55, y = OY + t;
      if (fallen) { x = cx + t * 0.9; y = OY + 3 + t * 0.25; } // 쓰러진 말뚝: 땅에 비스듬히 누움
      const c = Math.abs(t) >= 7 ? TIP : t < 0 ? WOOD[3] : WOOD[2];
      set(x, y, c); if (Math.abs(t) < 7) set(x + 1, y, WOOD[1]); // 오른쪽 면은 그늘
    }
  };
  const xs = [OX - 20, OX - 12, OX - 4, OX + 4, OX + 12, OX + 20];
  xs.forEach((cx, i) => {
    const missing = broken && (i === 2 || i === 3);
    const fallen = broken && i === 4;
    stake(cx, 1, missing, fallen);
    if (!fallen) stake(cx + 1, -1, missing, false);
  });
  // 가운데 통나무 (길이 48, 굵기 4): 위가 밝고 아래가 어둡다. 나이테 끝면은 양 끝에.
  for (let x = OX - 24; x < OX + 24; x++) {
    if (inGap(x)) continue;
    const brokeDrop = broken && x > gapR ? 1 : 0; // 부러진 오른쪽 도막은 1칸 내려앉음
    set(x, OY - 2 + brokeDrop, WOOD[3]); set(x, OY - 1 + brokeDrop, WOOD[2]); set(x, OY + brokeDrop, WOOD[2]); set(x, OY + 1 + brokeDrop, WOOD[1]);
    if ((x * 7) % 11 === 0) set(x, OY + brokeDrop, WOOD[1]); // 나뭇결
  }
  for (const ex of [OX - 24, OX + 23]) { set(ex, OY - 1, WOOD[3]); set(ex, OY, TIP); }
  // 묶은 줄: 말뚝과 통나무가 만나는 곳
  xs.forEach((cx, i) => { if (broken && (i === 2 || i === 3)) return; set(cx, OY - 1, ROPE); set(cx + 1, OY, ROPE); });
  if (broken) {
    // 부러진 끝의 쪼개진 나무와 흩어진 조각
    for (const [x, y, c] of [[gapL - 1, OY - 3, WOOD[3]], [gapL, OY - 2, TIP], [gapL, OY + 1, WOOD[2]], [gapR + 1, OY - 1, TIP], [gapR + 1, OY + 2, WOOD[3]],
      [OX - 1, OY + 4, WOOD[2]], [OX, OY + 5, WOOD[3]], [OX + 2, OY - 6, WOOD[2]], [OX - 2, OY + 7, TIP], [OX + 6, OY + 7, WOOD[2]]]) set(x, y, c);
  }
  // 외곽선 (가장 어두운 나무)
  const add = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (!get(x, y) && [[1, 0], [-1, 0], [0, 1], [0, -1]].some(([a, b]) => get(x + a, y + b))) add.push([x, y]);
  for (const [x, y] of add) set(x, y, WOOD[0]);
  // 바닥 그림자: 오른쪽 아래로 한 칸
  const sh = [];
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) if (get(x, y) && !get(x + 1, y + 1)) sh.push([x + 1, y + 1]);
  for (const [x, y] of sh) set(x, y, SHADOW);
  return px;
}
const W = CW * 2, o = new Uint8Array(W * CH * 4);
[false, true].forEach((b, i) => { const px = cell(b); for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) { const c = px[y * CW + x]; if (c) o.set(c, (y * W + i * CW + x) * 4); } });
writePng(OUT, W, CH, o);
console.log('barricade.png', W + 'x' + CH);
