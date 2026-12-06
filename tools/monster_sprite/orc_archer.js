// 활 쏘는 병사(묶음의 Soldier) 얼굴을 오크로 바꾼 그림을 만든다. node tools/monster_sprite/orc_archer.js
// 투구 아래 보이는 얼굴 피부를 오크의 초록으로, 눈을 오크의 붉은 눈으로 칠하고, 입가에 하얀 엄니 한 칸을 단다.
// 손은 장갑이라 그대로다. 묶음 그림을 바탕으로 한 그림이라 저장소에 넣지 않고, 묶음 폴더 안
// "Soldier/Orc face with shadows"에 만든다 (tres.js의 soldier가 이 자리를 가리킨다).
const zlib = require('zlib'), fs = require('fs'), path = require('path');
const { writePng } = require('../chris_sprite/png');
const PACK = path.join(__dirname, '..', '..', 'assets', 'Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc', 'Characters(100x100 split)', 'Soldier');
const SRC = path.join(PACK, 'Soldier with shadows');
const OUT = path.join(PACK, 'Orc face with shadows');
function readPng(p) {
  const b = fs.readFileSync(p); let o = 8, w, h, ct, idat = [], plte;
  while (o < b.length) {
    const len = b.readUInt32BE(o), t = b.toString('ascii', o + 4, o + 8), d = b.subarray(o + 8, o + 8 + len);
    if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); ct = d[9]; if (d[8] !== 8) throw 'bitdepth ' + d[8]; }
    if (t === 'PLTE') plte = d;
    if (t === 'IDAT') idat.push(d);
    o += 12 + len;
  }
  const bpp = { 2: 3, 6: 4, 3: 1, 0: 1, 4: 2 }[ct];
  const raw = zlib.inflateSync(Buffer.concat(idat)), stride = w * bpp, px = Buffer.alloc(h * stride);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const v = raw[y * (stride + 1) + 1 + x];
      const a = x >= bpp ? px[y * stride + x - bpp] : 0, up = y ? px[(y - 1) * stride + x] : 0, c = x >= bpp && y ? px[(y - 1) * stride + x - bpp] : 0;
      let r = v;
      if (f === 1) r += a; else if (f === 2) r += up; else if (f === 3) r += (a + up) >> 1;
      else if (f === 4) { const p = a + up - c, pa = Math.abs(p - a), pb = Math.abs(p - up), pc = Math.abs(p - c); r += pa <= pb && pa <= pc ? a : pb <= pc ? up : c; }
      px[y * stride + x] = r & 255;
    }
  }
  const rgba = new Uint8Array(w * h * 4);
  for (let i = 0; i < w * h; i++) {
    if (ct === 6) rgba.set(px.subarray(i * 4, i * 4 + 4), i * 4);
    else if (ct === 2) { rgba.set(px.subarray(i * 3, i * 3 + 3), i * 4); rgba[i * 4 + 3] = 255; }
    else if (ct === 3) { rgba.set(plte.subarray(px[i] * 3, px[i] * 3 + 3), i * 4); rgba[i * 4 + 3] = 255; }
    else { rgba.fill(px[i * bpp], i * 4, i * 4 + 3); rgba[i * 4 + 3] = 255; }
  }
  return { w, h, rgba };
}

// 병사 얼굴 색 → 오크 색 (오크 그림에서 뽑은 색)
const SKIN = '242,218,210', SKIN_SHADE = '190,155,151', EYE = '45,7,4';
const MAP = {
  [SKIN]: [163, 190, 113],      // 오크 피부 밝은
  [SKIN_SHADE]: [93, 119, 45],  // 오크 피부 그늘
  [EYE]: [123, 8, 8],           // 오크 붉은 눈
};
const TUSK = [244, 237, 234];   // 오크 엄니

fs.mkdirSync(OUT, { recursive: true });
for (const f of fs.readdirSync(SRC).filter((n) => n.endsWith('.png'))) {
  const im = readPng(path.join(SRC, f));
  const key = (i) => `${im.rgba[i]},${im.rgba[i + 1]},${im.rgba[i + 2]}`;
  const n = Math.floor(im.w / 100);
  for (let c = 0; c < n; c++) {
    // 엄니: 칸마다 얼굴 피부의 가장 아래 줄에서 오른쪽(바라보는 쪽) 두 번째 칸
    let by = -1;
    for (let y = 0; y < im.h; y++) for (let x = c * 100; x < c * 100 + 100; x++) if (im.rgba[(y * im.w + x) * 4 + 3] && key((y * im.w + x) * 4) === SKIN) by = Math.max(by, y);
    if (by >= 0) {
      const xs = [];
      for (let x = c * 100; x < c * 100 + 100; x++) if (key((by * im.w + x) * 4) === SKIN) xs.push(x);
      if (xs.length >= 3) im.rgba.set(TUSK, (by * im.w + xs[xs.length - 2]) * 4);
    }
  }
  for (let i = 0; i < im.w * im.h * 4; i += 4) { if (!im.rgba[i + 3]) continue; const to = MAP[key(i)]; if (to) im.rgba.set(to, i); }
  writePng(path.join(OUT, f), im.w, im.h, im.rgba);
  console.log(f);
}
