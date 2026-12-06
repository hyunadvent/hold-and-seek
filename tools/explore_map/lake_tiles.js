// 메르카나의 숲 물가 타일 16종을 만든다: assets/tiles/mercana_forest/lake_shore.png (32x32 타일 16개를 가로로, 512x32).
//
//   node tools/explore_map/lake_tiles.js
//
// 타일 하나는 칸 네 개의 가운데에 놓인다 (칸 가운데에서 이웃 칸 가운데까지). 네 모서리가 각각 호수 칸인지로
// 16가지 모양이 정해진다 (번호 = 왼쪽 위 1 + 오른쪽 위 2 + 왼쪽 아래 4 + 오른쪽 아래 8).
// 물가 선은 네 모서리 값(호수 1, 아니면 0)을 부드럽게(smoothstep) 이은 값이 0.5인 곳이다. 그래서 물가가 칸 모양으로
// 계단지지 않고 곡선이 되며, 선은 타일 가장자리의 가운데를 수직으로 지나 이웃 타일과 매끄럽게 이어진다.
// 물 쪽으로 물가에서의 거리에 따라: 풀 그늘 1px, 돌 4px(밝은 윗면과 이음매), 짙은 테두리 1px, 그 안은 물.
// 물이 아닌 쪽은 투명이다 (그 칸의 땅 그림이 그대로 보인다). 색은 타일 그림에서 잰 색 (explore_map.gd와 같다).
'use strict';
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = path.join(__dirname, '../../assets/tiles/mercana_forest/lake_shore.png');
const T = 32;
const SUB = 2; // 거리 계산용 잘게 나눈 점 (1px에 2x2)
const MARGIN = 8; // 타일 밖으로 이만큼 더 보고 거리를 잰다 (가장자리 값은 그대로 이어진다고 본다)

const hex = (s) => [parseInt(s.slice(0, 2), 16), parseInt(s.slice(2, 4), 16), parseInt(s.slice(4, 6), 16), 255];
const GRASS_DARK = hex('9cc43a');
const STONE_MID = hex('b8ada3');
const STONE_LIGHT = hex('ebebd6');
const STONE_DARK = hex('7a7a66');
const OUTLINE = hex('293d47');
const WATER = hex('3db8e0');
const CLEAR = [0, 0, 0, 0];

const smooth = (t) => { t = Math.min(1, Math.max(0, t)); return t * t * (3 - 2 * t); };

function field(c, x, y) {
	const u = smooth(x / T);
	const v = smooth(y / T);
	return (c[0] * (1 - u) + c[1] * u) * (1 - v) + (c[2] * (1 - u) + c[3] * u) * v;
}

function makeTile(index) {
	const c = [index & 1, (index >> 1) & 1, (index >> 2) & 1, (index >> 3) & 1];
	// 물이 아닌 곳의 잘게 나눈 점들
	const land = [];
	for (let sy = -MARGIN * SUB; sy < (T + MARGIN) * SUB; sy++) {
		for (let sx = -MARGIN * SUB; sx < (T + MARGIN) * SUB; sx++) {
			const x = (sx + 0.5) / SUB;
			const y = (sy + 0.5) / SUB;
			if (field(c, x, y) < 0.5) land.push([x, y]);
		}
	}
	const px = [];
	for (let y = 0; y < T; y++) {
		for (let x = 0; x < T; x++) {
			const cx = x + 0.5;
			const cy = y + 0.5;
			if (field(c, cx, cy) < 0.5) { px.push(CLEAR); continue; }
			let best = 1e9;
			for (const [lx, ly] of land) {
				const d = (lx - cx) * (lx - cx) + (ly - cy) * (ly - cy);
				if (d < best) best = d;
			}
			const d = Math.sqrt(best);
			let color = WATER;
			if (d < 1.2) color = GRASS_DARK;
			else if (d < 5.2) {
				color = STONE_MID;
				// 돌 한 개씩: 이음매(짙은 점)와 밝은 윗면. 물가를 따라 돌아가도 끊기지 않게 칸 좌표로 정한다.
				const seam = ((Math.floor((x + 2) / 5) + Math.floor((y + 2) / 5)) % 2) === 0;
				if (d >= 1.8 && d < 3.4 && seam) color = STONE_LIGHT;
				else if (d >= 4.4) color = STONE_DARK;
			} else if (d < 6.2) color = OUTLINE;
			px.push(color);
		}
	}
	return px;
}

const crcTable = new Uint32Array(256).map((_, n) => {
	let c = n;
	for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
	return c >>> 0;
});
const crc32 = (buf) => { let c = 0xffffffff; for (const b of buf) c = crcTable[(c ^ b) & 0xff] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
function chunk(type, data) {
	const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
	const body = Buffer.concat([Buffer.from(type), data]);
	const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(body));
	return Buffer.concat([len, body, crc]);
}

const tiles = [];
for (let i = 0; i < 16; i++) tiles.push(makeTile(i));
const W = T * 16;
const raw = Buffer.alloc((W * 4 + 1) * T);
for (let y = 0; y < T; y++) {
	raw[y * (W * 4 + 1)] = 0;
	for (let x = 0; x < W; x++) {
		const color = tiles[Math.floor(x / T)][y * T + (x % T)];
		const o = y * (W * 4 + 1) + 1 + x * 4;
		raw[o] = color[0]; raw[o + 1] = color[1]; raw[o + 2] = color[2]; raw[o + 3] = color[3];
	}
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(T, 4); ihdr[8] = 8; ihdr[9] = 6;
fs.writeFileSync(OUT, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr),
	chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
console.log('lake shore tiles ->', OUT);
