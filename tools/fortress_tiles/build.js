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
//   탑 깃발  (138, 0) 12x18  탑 위 깃대와 깃발 (펄럭임 2장: (138,0), (150,0)) [임시].
//   모서리 탑 (0, 92)  48x58  사각형 성채 네 귀퉁이의 탑 (위에서 본 꼭대기 48x48 + 남쪽 면 10px).
//   서쪽 성벽 (48, 92) 32x16  세로로 이어 붙인다 (바깥 = 왼쪽 흉벽). 동쪽 성벽 (80, 92)은 좌우를 뒤집은 것.
//   남쪽 성벽 (112, 92) 16x66 가로로 이어 붙인다 (안쪽 가장자리, 통로, 바깥 흉벽, 바깥 벽돌 면 10px).
//   성문 탑  (128, 92) 28x40  남쪽 성문 양옆의 작은 탑.
//   성       (0, 160) 288x184 안뜰 가운데의 성 (지붕, 앞면, 문, 앞쪽 둥근 탑 둘) [임시].
// 사다리는 위에서 보면 성벽 위로 나온 꼭지 둘만 보인다: fortress_art.gd가 원으로 그린다.
'use strict';
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = path.join(__dirname, '../../assets/tiles/fortress/sheet.png');
const W = 288;
const H = 344;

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
	A: hex('7a8aa8'), // 밝은 지붕 (슬레이트) [임시]
	B: hex('5a6a8a'), // 지붕
	Z: hex('3c4660'), // 어두운 지붕
	X: hex('1d2a33'), // 창·문 안쪽 어둠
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

// ---------- 사각형 성채 조각 ----------
const at = (x, y, ch) => { if (y >= 0 && y < H && x >= 0 && x < W) img[y][x] = ch; };
const box = (x0, y0, w, h, ch) => { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) at(x, y, ch); };
const frame = (x0, y0, w, h, ch) => {
	for (let x = x0; x < x0 + w; x++) { at(x, y0, ch); at(x, y0 + h - 1, ch); }
	for (let y = y0; y < y0 + h; y++) { at(x0, y, ch); at(x0 + w - 1, y, ch); }
};
// 판석 바닥: 돌 너비 sw, 줄 높이 sh, 줄마다 반 칸씩 엇갈림
function flagstones(x0, y0, w, h, sw, sh, tones) {
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const row = Math.floor(y / sh);
		const sx = x + (row % 2) * Math.floor(sw / 2) + sw;
		const dy = y % sh, dx = sx % sw;
		let ch = tones[(row + Math.floor(sx / sw)) % tones.length];
		if (dy === sh - 1 || dx === sw - 1) ch = 'N';
		else if (dy === 0 || dx === 0) ch = 'K';
		at(x0 + x, y0 + y, ch);
	}
}
// 벽돌 면 (어두운 돌): 줄 높이 4, 벽돌 너비 bw
function brickFace(x0, y0, w, h, bw) {
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const row = Math.floor(y / 4);
		const dx = (x + (row % 2) * Math.floor(bw / 2)) % bw;
		let ch = (y % 4 === 0) ? 'N' : 'D';
		if (y % 4 === 3 || dx === bw - 1) ch = 'O';
		at(x0 + x, y0 + y, ch);
	}
}
// 위에서 본 탑 꼭대기: 둘레 흉벽(돌출부와 틈), 판석 바닥, 뚜껑문. 아래에 남쪽 면.
function towerTop(x0, y0, size, face, hatch) {
	box(x0, y0, size, size, 'M');
	flagstones(x0 + 7, y0 + 7, size - 14, size - 14, 10, 8, ['M', 'N']);
	for (let i = 0; i < size; i++) for (let t = 0; t < 7; t++) {
		const merlon = Math.floor((i + 2) / 6) % 2 === 0;
		const lit = t === 6 ? 'D' : (merlon ? (t <= 1 ? 'L' : 'K') : (t <= 3 ? 'E' : 'D'));
		const shade = t === 6 ? 'D' : (merlon ? (t <= 1 ? 'N' : 'K') : 'E');
		at(x0 + i, y0 + t, lit); // 북
		at(x0 + i, y0 + size - 1 - t, shade); // 남
		at(x0 + t, y0 + i, lit); // 서
		at(x0 + size - 1 - t, y0 + i, shade); // 동
	}
	frame(x0, y0, size, size, 'O');
	frame(x0 + 6, y0 + 6, size - 12, size - 12, 'O');
	if (hatch) {
		const hx = x0 + Math.floor(size / 2) - 5, hy = y0 + Math.floor(size / 2) - 3;
		box(hx, hy, 10, 7, 'W'); frame(hx, hy, 10, 7, 'O');
		for (let x = hx + 1; x < hx + 9; x++) at(x, hy + 1, 'Y');
		for (let x = hx + 3; x < hx + 9; x += 3) for (let y = hy + 1; y < hy + 6; y++) at(x, y, 'V');
	}
	if (face > 0) {
		brickFace(x0, y0 + size, size, face - 1, 8);
		for (let x = x0; x < x0 + size; x++) at(x, y0 + size + face - 1, 'O');
		for (let y = y0 + size; y < y0 + size + face; y++) { at(x0, y, 'O'); at(x0 + size - 1, y, 'O'); }
	}
}

// 모서리 탑 (0, 92)
towerTop(0, 92, 48, 10, true);

// 서쪽 성벽 (48, 92) 32x16: 바깥(왼쪽) 흉벽 8px, 통로 20px, 안쪽 가장자리 4px
{
	const X0 = 48, Y0 = 92;
	flagstones(X0 + 8, Y0, 20, 16, 10, 8, ['M', 'K', 'M']);
	for (let y = 0; y < 16; y++) {
		const merlon = y < 10;
		for (let t = 0; t < 8; t++) {
			let ch = merlon ? (t <= 1 ? 'L' : 'K') : (t <= 4 ? 'E' : 'D');
			if (t === 0 || t === 7) ch = 'O';
			at(X0 + t, Y0 + y, ch);
		}
		if (y === 10 || y === 15) for (let t = 1; t < 7; t++) at(X0 + t, Y0 + y, 'O');
		at(X0 + 28, Y0 + y, 'N'); at(X0 + 29, Y0 + y, 'D'); at(X0 + 30, Y0 + y, 'D'); at(X0 + 31, Y0 + y, 'O');
	}
	// 동쪽 성벽 = 좌우 뒤집기 (80, 92)
	for (let y = 0; y < 16; y++) for (let x = 0; x < 32; x++) img[Y0 + y][80 + x] = img[Y0 + y][X0 + 31 - x];
}

// 남쪽 성벽 (112, 92) 16x66: 안쪽 가장자리 4 → 통로 34 → 바깥 흉벽 18(돌출부 위 면 + 남쪽 면) → 바깥 벽돌 면 10
{
	const X0 = 112, Y0 = 92;
	for (let x = 0; x < 16; x++) { at(X0 + x, Y0, 'O'); at(X0 + x, Y0 + 1, 'D'); at(X0 + x, Y0 + 2, 'D'); at(X0 + x, Y0 + 3, 'N'); }
	flagstones(X0, Y0 + 4, 16, 34, 16, 9, ['M', 'K', 'M']);
	const P = Y0 + 38;
	for (let x = 0; x < 16; x++) {
		const merlon = x < 10;
		for (let t = 0; t < 18; t++) {
			let ch;
			if (merlon) ch = t === 0 ? 'O' : (t <= 2 ? 'L' : (t <= 9 ? 'K' : (t === 10 ? 'O' : 'D')));
			else ch = t === 0 ? 'O' : (t <= 5 ? 'E' : (t === 6 ? 'O' : 'D'));
			if (x === 0 || x === 9) ch = 'O';
			at(X0 + x, P + t, ch);
		}
	}
	brickFace(X0, P + 18, 16, 9, 8);
	for (let x = 0; x < 16; x++) at(X0 + x, P + 27, 'O');
}

// 성문 탑 (128, 92) 28x40
towerTop(128, 92, 28, 12, false);

// 성 (0, 160) 288x184 [임시]: 가운데 본채(지붕 + 앞면 + 문), 앞쪽 양 끝에 둥근 탑.
{
	const X0 = 0, Y0 = 160;
	// 본채 지붕: x 40..248, y 0..120. 위쪽(북쪽 비탈)은 밝고, 용마루 아래(남쪽 비탈)는 기와 줄이 보인다.
	const RX = X0 + 40, RW = 208, RH = 120;
	const inset = (y) => Math.max(0, 14 - y); // 위쪽 귀퉁이를 비스듬히 (모임지붕)
	for (let y = 0; y < RH; y++) for (let x = 0; x < RW; x++) {
		if (x < inset(y) || x >= RW - inset(y)) continue;
		let ch;
		if (y < 40) ch = (y % 6 === 5) ? 'B' : 'A';
		else ch = (y % 6 === 5) ? 'Z' : (((x + (Math.floor(y / 6) % 2) * 3) % 6 === 0) ? 'Z' : 'B');
		if (y === 40) ch = 'L'; // 용마루
		at(RX + x, Y0 + y, ch);
	}
	for (let y = 0; y < RH; y++) { at(RX + inset(y), Y0 + y, 'O'); at(RX + RW - 1 - inset(y), Y0 + y, 'O'); }
	for (let x = 14; x < RW - 14; x++) at(RX + x, Y0, 'O');
	for (let x = 0; x < RW; x++) at(RX + x, Y0 + RH - 1, 'O');
	// 지붕 위 작은 창 둘
	for (const cx of [70, 126]) { box(RX + cx, Y0 + 56, 12, 14, 'M'); frame(RX + cx, Y0 + 56, 12, 14, 'O'); box(RX + cx + 3, Y0 + 60, 6, 7, 'X'); }
	// 본채 앞면: y 120..176, 돌벽
	const FY = Y0 + 120, FH = 56;
	box(RX, FY, RW, FH, 'M');
	for (let y = 0; y < FH; y++) for (let x = 0; x < RW; x++) {
		const row = Math.floor(y / 7);
		const dx = (x + (row % 2) * 8) % 16;
		if (y % 7 === 6 || dx === 15) at(RX + x, FY + y, 'N');
		else if (y % 7 === 0) at(RX + x, FY + y, 'K');
	}
	frame(RX, FY, RW, FH, 'O');
	for (let x = 1; x < RW - 1; x++) at(RX + x, FY + 1, 'D'); // 처마 그늘
	// 창: 좁은 창과 밝은 창턱
	for (const wx of [40, 66, 134, 160]) {
		box(RX + wx, FY + 12, 8, 16, 'X'); frame(RX + wx - 1, FY + 11, 10, 18, 'O');
		for (let x = wx - 1; x < wx + 9; x++) at(RX + x, FY + 29, 'L');
	}
	// 문: 가운데 위가 둥근 나무문
	const DW = 28, DH = 40, DX = RX + RW / 2 - DW / 2, DY = FY + FH - DH;
	const inDoor = (x, y) => {
		if (x < 0 || x >= DW || y < 0 || y >= DH) return false;
		return !(y < 14 && Math.hypot(x - (DW - 1) / 2, 14 - y) > 14);
	};
	for (let y = 0; y < DH; y++) for (let x = 0; x < DW; x++) {
		if (!inDoor(x, y)) continue;
		let ch = (x % 7 === 0) ? 'V' : 'W';
		if (y === 22 || y === 23) ch = 'D';
		at(DX + x, DY + y, ch);
	}
	for (let y = -1; y <= DH; y++) for (let x = -1; x <= DW; x++) {
		if (!inDoor(x, y) && (inDoor(x - 1, y) || inDoor(x + 1, y) || inDoor(x, y + 1) || inDoor(x, y - 1))) at(DX + x, DY + y, 'O');
	}
	at(DX + 20, DY + 27, 'F'); // 문고리
	// 앞쪽 둥근 탑 둘: 원통 앞면 + 위에서 본 원뿔 지붕(원)
	for (const cx of [32, 256]) {
		const R = 30, CY = 100;
		for (let y = CY; y < CY + 84; y++) for (let x = -R; x <= R; x++) {
			const bottom = CY + 74 + Math.round(Math.sqrt(Math.max(0, R * R - x * x)) * 0.3);
			if (y > bottom) continue;
			const band = Math.floor((y - CY) / 8);
			let ch = (Math.abs(x) > R - 6) ? 'N' : 'M';
			if ((y - CY) % 8 === 7 || (x + 60 + (band % 2) * 6) % 12 === 0) ch = 'N';
			if (y === bottom || Math.abs(x) === R) ch = 'O';
			at(X0 + cx + x, Y0 + y, ch);
		}
		box(X0 + cx - 3, Y0 + CY + 40, 6, 14, 'X'); frame(X0 + cx - 4, Y0 + CY + 39, 8, 16, 'O');
		for (let y = -R; y <= R; y++) for (let x = -R; x <= R; x++) {
			const d = Math.hypot(x, y);
			if (d > R + 0.5) continue;
			const ang = Math.atan2(y, x) + Math.PI;
			let ch = (Math.floor(ang / (Math.PI / 8)) % 2 === 0) ? 'B' : (y < 0 ? 'A' : 'Z');
			if (d > R - 1) ch = 'O';
			if (d < 4) ch = 'A';
			at(X0 + cx + x, Y0 + CY + y, ch);
		}
		at(X0 + cx, Y0 + CY, 'O');
	}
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
