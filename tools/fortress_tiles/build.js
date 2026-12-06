// 성채(디펜스 장소) 타일 그림을 만든다: assets/tiles/fortress/sheet.png
//
//   node tools/fortress_tiles/build.js [미리보기 파일]
//
// 색은 메르카나의 숲 타일 그림(사용자 제공)에서 잰 돌·테두리 색에 맞췄다. 나무 색은 [임시].
// 타일 자리(가로 위치, 크기)는 scripts/fortress_art.gd의 SHEET_* 와 같아야 한다.
//   흉벽     (0, 0)   16x12  성벽 위쪽(몬스터 쪽) 가장자리. 돌출부(10px)와 틈(6px)이 번갈아 있다.
//   통로     (16, 0)  32x34  영웅이 서는 성벽 위 돌바닥. 엇갈려 쌓은 판석.
//   안쪽 벽  (48, 0)  16x10  성벽 아래쪽(성 안쪽)으로 보이는 벽돌 면.
//   사다리   (64, 0)  12x5   사다리 한 칸 (세로로 이어 붙인다). 투명 배경.
//   횃불     (76, 0)  6x12   흉벽 돌출부에 꽂는 횃불 (불꽃 2장: (76,0), (82,0)).
//   깃발     (88, 0)  10x22  안쪽 벽에 거는 깃발 [임시].
//   탑       (98, 0)  40x92  성벽 양 끝의 탑 (위에서 본 돌출 탑. 성벽보다 30px 앞으로 나온다). 통로 높이는 옆이 트여 영웅이 지나간다.
//   탑 깃발  (138, 0) 12x18  탑 위 깃대와 깃발 (펄럭임 2장: (138,0), (150,0)) [임시].
'use strict';
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = path.join(__dirname, '../../assets/tiles/fortress/sheet.png');
const W = 162;
const H = 92;

const hex = (s) => [parseInt(s.slice(0, 2), 16), parseInt(s.slice(2, 4), 16), parseInt(s.slice(4, 6), 16), 255];
const PALETTE = {
	'.': [0, 0, 0, 0],
	O: hex('293d47'), // 테두리 (숲 타일 그림)
	L: hex('ebebd6'), // 밝은 돌
	K: hex('d3cdbf'), // 조금 밝은 돌
	M: hex('b8ada3'), // 돌
	N: hex('a39889'), // 조금 어두운 돌
	D: hex('7a7a66'), // 어두운 돌
	E: hex('5c5f55'), // 그늘진 돌
	Y: hex('c98a4b'), // 밝은 나무 [임시]
	W: hex('8a5a2b'), // 나무
	V: hex('5c3a17'), // 어두운 나무
	G: hex('9cc43a'), // 이끼 (풀 그늘 색)
	F: hex('ffe047'), // 불꽃 밝은 곳
	R: hex('f08c3c'), // 불꽃
	C: hex('b83c3c'), // 깃발 천 [임시]
	c: hex('7a2430'), // 깃발 그늘
	Q: hex('ffe047'), // 깃발 무늬
};

const img = Array.from({ length: H }, () => Array(W).fill('.'));
function put(x0, y0, rows) {
	rows.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== ' ') img[y0 + y][x0 + x] = ch; }));
}

// 흉벽: 돌출부 위 면(밝음) → 남쪽 면(어두움) → 통로에 지는 그늘. 틈은 낮은 벽 위 면.
put(0, 0, [
	'OOOOOOOOOOOOOOOO',
	'OLLLLLLLKOEEEEEE',
	'OLKKKKKKMODDDDDD',
	'OLKMMMMMMONNNNNN',
	'OLKMMMMMNONMMMMN',
	'OKMMMMMMNONNNNNN',
	'OMNNNNNNNOOOOOOO',
	'OOOOOOOOOODDDDDD',
	'ODDDDDDDDOEEEEEE',
	'ODEDDDDEDOOOOOOO',
	'OOOOOOOOOOEEEEEE',
	'EEEEEEEEEEEEEEEE',
]);

// 통로 판석: 줄 높이 [9, 8, 9, 8], 돌 너비 16, 줄마다 8씩 엇갈림.
{
	const rowsH = [9, 8, 9, 8];
	let y = 0;
	rowsH.forEach((h, r) => {
		const shift = r % 2 === 0 ? 0 : 8;
		for (let k = -1; k < 3; k++) {
			const sx = k * 16 + shift;
			const tone = ['M', 'K', 'M', 'M'][(r * 3 + k + 4) % 4];
			for (let dy = 0; dy < h; dy++) {
				for (let dx = 0; dx < 16; dx++) {
					const x = sx + dx;
					if (x < 0 || x >= 32) continue;
					let ch = tone;
					if (dy === h - 1 || dx === 15) ch = 'N'; // 이음매 (아래·오른쪽, 바닥이라 옅게)
					else if (dy === 0 || dx === 0) ch = tone === 'K' ? 'L' : 'K'; // 위·왼쪽 밝은 모서리
					// 돌마다 작은 흠
					if (dy === 3 + ((k + r) & 1) && dx === 5 + ((r * 5 + k * 3) % 6)) ch = 'N';
					img[y + dy][16 + x] = ch;
				}
			}
		}
		y += h;
	});
}

// 안쪽 벽: 위에 통로 끝 돌림띠, 그 아래 엇갈린 벽돌 (어두운 면), 맨 아래 테두리. 군데군데 이끼.
put(48, 0, [
	'DDDDDDDDDDDDDDDD',
	'OOOOOOOOOOOOOOOO',
	'NNNNNNNONNNNNNNO',
	'DDDDDDDODDDDDDDO',
	'OOOOOOOOOOOOOOOO',
	'NNNONNNNNNNONNNN',
	'DDDODDDDDDDODDDD',
	'OOOOOOOOOOOOOOOO',
	'EEEEEEEEEEEEEEEE',
	'OOOOOOOOOOOOOOOO',
]);

// 사다리 한 칸
put(64, 0, [
	'OW........WO',
	'OWYYYYYYYYWO',
	'OVWWWWWWWWVO',
	'OW.OOOOOO.WO',
	'OW........WO',
]);

// 횃불 2장 (불꽃만 다르다)
for (const [x0, flame] of [[76, ['..F...', '.FRF..', '.RFR..']], [82, ['...F..', '..RF..', '.RFR..']]]) {
	put(x0, 0, [
		...flame,
		'.RRR..',
		'OVVVO.',
		'.OWO..',
		'.OWO..',
		'.OVO..',
		'.OVO..',
		'.OVO..',
		'..O...',
		'......',
	]);
}

// 깃발 [임시]: 가로대에 매단 붉은 천과 노란 무늬, 아래는 갈라진 끝.
put(88, 0, [
	'OOOOOOOOOO',
	'OYWWWWWWVO',
	'OOOOOOOOOO',
	'.OCCCCCcO.',
	'.OCCCCCcO.',
	'.OCCQCCcO.',
	'.OCQQQCcO.',
	'.OCCQCCcO.',
	'.OCCQCCcO.',
	'.OCCCCCcO.',
	'.OCCCCCcO.',
	'.OCQCQCcO.',
	'.OCCQCCcO.',
	'.OCCCCCcO.',
	'.OCCCCCcO.',
	'.OCCCCCcO.',
	'.OCCCCCcO.',
	'.OCCOCCcO.',
	'.OCO.OccO.',
	'.OO...OOO.',
	'..........',
	'..........',
]);

// 탑: 북쪽(몬스터 쪽) 흉벽은 흉벽 타일, 양옆 흉벽은 돌출부와 틈이 세로로 번갈아, 안은 판석 바닥, 아래는 안쪽 벽돌 면.
// 탑 y 0 = 성벽 위끝보다 30px 위. 성벽 흉벽은 탑 y 30~41, 통로는 42~75, 안쪽 벽은 76~85 (탑 아래 끝은 6px 더 내려온다).
{
	const TW = 40, TH = 92, X0 = 98;
	const parapet = (x, y) => img[y][x % 16];
	const inner = (x, y) => img[y][48 + (x % 16)];
	const SIDE = 8; // 옆 흉벽 두께 (테두리 포함)
	const DOOR_TOP = 44; // 이 줄부터 옆 흉벽이 트인다 (성벽 통로와 이어진다)
	const FACE_TOP = 82; // 안쪽 벽돌 면
	for (let y = 0; y < TH; y++) {
		for (let x = 0; x < TW; x++) {
			let ch;
			const side = x < SIDE ? x : (x >= TW - SIDE ? TW - 1 - x : -1); // 바깥에서 몇 번째 열인지
			if (y >= FACE_TOP) {
				ch = y === TH - 1 ? 'O' : inner(x, Math.min(9, y - FACE_TOP));
				if (x === 0 || x === TW - 1) ch = 'O';
			} else if (side >= 0 && y < DOOR_TOP) {
				// 옆 흉벽: 돌출부 7줄, 틈 3줄
				const merlon = (y % 10) < 7 || y < 12;
				if (side === 0 || y === 0) ch = 'O';
				else if (side === SIDE - 1) ch = 'O';
				else if (!merlon) ch = (y % 10) === 7 ? 'O' : 'D';
				else ch = side === 1 ? 'L' : (side === SIDE - 2 ? 'N' : 'K');
			} else if (y < 12) {
				ch = parapet(x - SIDE, y);
			} else if (side === 0) {
				ch = 'O';
			} else {
				// 판석 바닥: 줄 높이 10, 돌 너비 12, 줄마다 6씩 엇갈림
				const fy = y - 12;
				const row = Math.floor(fy / 10);
				const sx = x - SIDE + (row % 2) * 6 + 12;
				const dy = fy % 10, dx = sx % 12;
				ch = (row + Math.floor(sx / 12)) % 3 === 0 ? 'M' : 'N';
				if (dy === 9 || dx === 11) ch = 'D';
				else if (dy === 0 || dx === 0) ch = 'K';
				// 흉벽 바로 안쪽 그늘
				if (y === 12 || (y < DOOR_TOP && (side === SIDE || TW - 1 - x === SIDE))) ch = 'D';
			}
			img[y][X0 + x] = ch;
		}
	}
	// 아래층으로 내려가는 나무 뚜껑문 (탑 위라는 표시)
	put(X0 + 14, 20, [
		'OOOOOOOOOOOO',
		'OYYYYYYYYYWO',
		'OWVWWVWWVWVO',
		'OYWWYWWYWWVO',
		'OWVWWVWWVWVO',
		'OYWWYWWYWWVO',
		'OVVVVVVVVVVO',
		'OOOOOOOOOOOO',
	]);
}
// 탑 깃발 2장 [임시]: 깃대(어두운 나무)와 붉은 천
for (const [x0, cloth] of [[138, [
	'OOOOOOOOO..',
	'OCCCCCCCCO.',
	'OCCQQCCCcO.',
	'OCCCCCCcO..',
	'OCCCCCcO...',
	'OOOOOOO....',
]], [150, [
	'OOOOOOO....',
	'OCCCCCCOO..',
	'OCCQQCCCcO.',
	'OCCCCCCCcO.',
	'OCCCCCCcO..',
	'OOOOOOOO...',
]]]) {
	for (let y = 0; y < 18; y++) { img[y][x0] = y < 17 ? 'O' : '.'; img[y][x0 + 1] = y === 0 ? 'Y' : (y < 17 ? 'V' : '.'); }
	img[17][x0] = 'O'; img[17][x0 + 1] = 'O';
	cloth.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== '.' && x0 + 2 + x < x0 + 12) img[1 + y][x0 + 1 + x] = ch === 'O' && x === 0 ? 'V' : ch; }));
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
function writePng(file, w, h, pixel) {
	const raw = Buffer.alloc((w * 4 + 1) * h);
	for (let y = 0; y < h; y++) {
		raw[y * (w * 4 + 1)] = 0;
		for (let x = 0; x < w; x++) {
			const c = pixel(x, y);
			const o = y * (w * 4 + 1) + 1 + x * 4;
			raw[o] = c[0]; raw[o + 1] = c[1]; raw[o + 2] = c[2]; raw[o + 3] = c[3];
		}
	}
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr),
		chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
}

fs.mkdirSync(path.dirname(OUT), { recursive: true });
writePng(OUT, W, H, (x, y) => PALETTE[img[y][x]]);
console.log('fortress tiles ->', OUT);
const preview = process.argv[2];
if (preview) {
	const S = 6;
	writePng(preview, W * S, H * S, (x, y) => {
		const c = PALETTE[img[Math.floor(y / S)][Math.floor(x / S)]];
		return c[3] ? c : [255, 0, 255, 255];
	});
}
