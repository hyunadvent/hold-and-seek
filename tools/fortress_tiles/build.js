// 성채(디펜스 장소) 타일 그림을 만든다: assets/tiles/fortress/sheet.png
//
//   node tools/fortress_tiles/build.js [미리보기 파일]
//
// 색은 docs/art/defense_battlefield.md 3절의 경사를 쓴다 (2026-12-07 "실제 전장" 작업: 밝은 회색 장난감 블록 → 오래 버틴 무거운 회갈색 돌).
// 외곽선은 검정 대신 가장 어두운 돌빛. 빛은 왼쪽 위. 그린 뒤 weather()로 이끼, 그을음, 금, 떨어져 나간 돌을 군데군데 넣는다.
// 지붕·물·건초처럼 문서에 경사가 없는 색은 채도를 낮춘 [임시] 색이다.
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
//   무너진 성 (288, 160) 288x184 튜토리얼 성채의 낡고 부서진 성 (지붕 구멍, 무너진 탑, 금, 돌 더미) [임시].
//   낡은 성벽 (344줄) 튜토리얼 성채의 낡고 부서진 성벽 조각들 [임시]: 흉벽 3장 (0/16/32), 통로 2장 (48/80), 안쪽 벽 2장 (112/128),
//            서쪽 성벽 2장 (144/176), 동쪽 성벽 2장 (208/240), 남쪽 성벽 2장 (272/288), 모서리 탑 (304), 성문 탑 (352), 찢어진 깃발 (380).
//   안뜰 물건 (410줄) [임시]: 수레, 물통, 누운 통, 물 여물통, 무기대, 나무 상자, 부서진 상자, 자루 더미, 건초 더미, 돌 더미 둘.
// 사다리는 위에서 보면 성벽 위로 나온 꼭지 둘만 보인다: fortress_art.gd가 원으로 그린다.
// 긴 육각형 성채의 북쪽 성벽을 뺀 성벽·탑·안뜰은 따로 한 장씩 그린다: outline.png, outline_ruined.png (맨 아래 참고).
// (서·동·남쪽 성벽 조각 (48~128, 92)과 그 낡은 조각 (144~288, 344)은 육각형으로 바꾼 뒤 쓰지 않는다.)
'use strict';
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const OUT = path.join(__dirname, '../../assets/tiles/fortress/sheet.png');
const W = 576;
const H = 430;

const hex = (s) => [parseInt(s.slice(0, 2), 16), parseInt(s.slice(2, 4), 16), parseInt(s.slice(4, 6), 16), 255];
const PALETTE = {
	'.': [0, 0, 0, 0],
	O: hex('1f1e22'), // 테두리 = 가장 어두운 돌 (성벽 돌 경사)
	L: hex('9a9284'), // 밝은 돌 (빛 받는 위·왼쪽 면)
	K: hex('7d776f'), // 조금 밝은 돌
	M: hex('625e63'), // 돌
	N: hex('4a4750'), // 조금 어두운 돌
	D: hex('3c3a42'), // 어두운 돌 (경사 #33313a와 #4a4750 사이) [임시]
	E: hex('33313a'), // 그늘진 돌
	Y: hex('7a5c3b'), // 밝은 나무 (목재 경사)
	A: hex('56596a'), // 밝은 지붕 (슬레이트, 채도 낮춤) [임시]
	B: hex('3f4150'), // 지붕 [임시]
	Z: hex('2a2a36'), // 어두운 지붕 [임시]
	X: hex('141216'), // 창·문 안쪽 어둠
	W: hex('5e452c'), // 나무
	V: hex('43301f'), // 어두운 나무
	G: hex('56603a'), // 이끼 (밝은)
	g: hex('3f4a29'), // 이끼
	F: hex('ffe08a'), // 불꽃 밝은 곳
	R: hex('e2672a'), // 불꽃
	r: hex('a8381a'), // 불꽃 어두운 곳
	C: hex('80221f'), // 깃발 천 (피 경사, 바랜 붉은 천)
	c: hex('5c1517'), // 깃발 그늘
	Q: hex('b08a52'), // 깃발 무늬 (바랜 금실) [임시]
	b: hex('3d4a52'), // 물 [임시]
	w: hex('6f7f84'), // 물 반짝임 [임시]
	s: hex('7e6a4e'), // 자루
	S: hex('64503a'), // 자루 그늘
	h: hex('8a7a45'), // 건초 [임시]
	H: hex('64583a'), // 건초 그늘 [임시]
	u: hex('64503a'), // 안뜰 다진 흙
	U: hex('4a3a2b'), // 안뜰 흙 얼룩
	1: [0xf5, 0xa5, 0x47, 110], // 횃불 빛 번짐 (가운데)
	2: [0xe2, 0x67, 0x2a, 70],  // 횃불 빛 번짐
	3: [0xa8, 0x38, 0x1a, 38],  // 횃불 빛 번짐 (가장자리)
	k: [0x0c, 0x0a, 0x14, 115], // 보루 땅 그림자 (전장 그림자와 같은 색)
	i: hex('2e2a33'), // 쇠 밝은 곳 (UI 쇠 경사)
	I: hex('1e1b22'), // 쇠
	T: hex('4a3620'), // 청동 어두운 곳 (UI 청동 경사)
	J: hex('7a5a32'), // 청동
	P: hex('d8b878'), // 청동 빛나는 곳
	n: hex('6a3b36'), // 바랜 깃발 천 [임시]
	m: hex('4a2a28'), // 바랜 깃발 그늘 [임시]
};

const img = Array.from({ length: H }, () => Array(W).fill('.'));
function put(x0, y0, rows) {
	rows.forEach((row, y) => [...row].forEach((ch, x) => { if (ch !== ' ') img[y0 + y][x0 + x] = ch; }));
}

// 흉벽: 돌출부 위 면(밝음) → 남쪽 면(어두움) → 통로에 지는 그늘. 틈은 낮은 벽 위 면.
put(0, 0, [
	'OOOOOOOOOOOOOOOO',
	'OLLLLLLLKOEEEEEE',
	'OLKKKKKKMOEEDDDD',
	'OLKMMMMMMOEENNNN',
	'OLKMMMMMNOEDMMMN',
	'OKMMMMMMNOEDNNNN',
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
					if (dy === h - 1 || dx === 15) ch = 'D'; // 이음매 (아래·오른쪽). 무거운 돌이라 깊게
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
for (const [x0, flame] of [[76, ['..F...', '.FRF..', '.RFRr.']], [82, ['...F..', '..RF..', 'rRFR..']]]) {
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

// 무너진 성 (288, 160) 288x184: 튜토리얼 성채(잃어버린 수도, 함락되어 버려진 옛 성)의 성 [임시].
// 멀쩡한 성을 복사한 뒤 지붕에 구멍(드러난 서까래와 잔해), 오른쪽 탑 지붕이 무너져 깨진 벽 테두리만,
// 앞면에 금과 빠진 돌·그을음·이끼, 부서진 문, 둘레에 무너진 돌 더미를 만든다.
{
	const SX = 0, DX0 = 288, Y0 = 160, CW = 288, CH = 184;
	let rs = 58;
	const rnd = () => { rs = (rs * 1103515245 + 12345) >>> 0; return (rs >>> 8) / 16777216; };
	for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) img[Y0 + y][DX0 + x] = img[Y0 + y][SX + x];
	const get = (x, y) => (x >= 0 && y >= 0 && x < CW && y < CH ? img[Y0 + y][DX0 + x] : '.');
	const put1 = (x, y, ch) => { if (x >= 0 && y >= 0 && x < CW && y < CH) img[Y0 + y][DX0 + x] = ch; };
	const isRoof = (ch) => ch === 'A' || ch === 'B' || ch === 'Z' || ch === 'L';
	const isStone = (ch) => ch === 'M' || ch === 'N' || ch === 'K';

	// 1. 바랜 지붕: 밝은 기와 일부를 어둡게
	for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
		const ch = get(x, y);
		const patch = Math.sin(x * 0.09 + 1) * Math.sin(y * 0.21) + 0.6 * Math.sin((x + y * 2) * 0.04) > 0.75; if (ch === 'A' && patch) put1(x, y, 'B');
		else if (ch === 'B' && patch && (x + y) % 2 === 0) put1(x, y, 'Z');
	}
	// 2. 지붕 구멍: 들쭉날쭉한 덩어리. 안은 어둠, 서까래(나무)와 잔해.
	const holes = [[78, 30, 22], [150, 70, 26], [205, 22, 14], [110, 92, 12]];
	const inHole = (x, y) => {
		for (const [cx, cy, r] of holes) {
			const a = Math.atan2(y - cy, x - cx);
			const rr = r * (0.85 + 0.1 * Math.sin(a * 3 + cx) + 0.06 * Math.sin(a * 7 + cy));
			if (Math.hypot(x - cx, (y - cy) * 1.2) < rr) return true;
		}
		return false;
	};
	for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
		if (!isRoof(get(x, y)) || !inHole(x, y)) continue;
		let ch = 'X';
		if ((x + y * 2) % 9 === 0 || (x - y) % 13 === 0) ch = 'V'; // 서까래
		if (rnd() < 0.02) ch = 'E';
		if (rnd() < 0.01) ch = 'D';
		put1(x, y, ch);
	}
	for (let y = 1; y < CH - 1; y++) for (let x = 1; x < CW - 1; x++) {
		const ch = get(x, y);
		if (!isRoof(ch)) continue;
		if (inHole(x + 1, y) || inHole(x - 1, y) || inHole(x, y + 1) || inHole(x, y - 1)) put1(x, y, 'O');
	}
	// 지붕 오른쪽 위 귀퉁이가 무너져 없다 (투명 → 안뜰이 보인다), 경계는 테두리
	for (let y = 0; y < 34; y++) for (let x = 200; x < 248; x++) {
		const edge = 200 + (34 - y) * 0.9 + 4 * Math.sin(y * 0.9);
		if (x > edge && isRoof(get(x, y)) || (x > edge && get(x, y) === 'O' && y < 33)) put1(x, y, '.');
	}
	for (let y = 0; y < 34; y++) for (let x = 200; x < 248; x++) {
		if (get(x, y) !== '.' && (get(x + 1, y) === '.' || get(x, y - 1) === '.') && isRoof(get(x, y))) put1(x, y, 'O');
	}
	// 3. 오른쪽 둥근 탑: 원뿔 지붕이 무너져 깨진 벽 테두리와 안쪽 잔해만
	{
		const cx = 256, cy = 100, R = 30;
		for (let y = -R; y <= R; y++) for (let x = -R; x <= R; x++) {
			const d = Math.hypot(x, y);
			if (d > R + 0.5) continue;
			const ang = Math.atan2(y, x);
			const broken = 3 * Math.sin(ang * 4) + 2 * Math.sin(ang * 9 + 1);
			let ch;
			if (d > R - 1) ch = 'O';
			else if (d > R - 7 + broken * 0.5) ch = (d > R - 3 ? 'K' : 'N');
			else if (d > R - 8 + broken * 0.5) ch = 'O';
			else { const hb = ((x >> 2) * 31 + (y >> 1) * 17 + ((x >> 2) * (y >> 1))) % 7; ch = hb === 0 ? 'K' : hb < 3 ? 'N' : hb < 4 ? 'E' : 'X'; }
			// 위쪽 벽 일부가 무너져 끊겼다
			if (y < -R + 9 && Math.abs(x) < 9) ch = d > R - 1 ? '.' : (rnd() < 0.5 ? 'D' : 'E');
			put1(cx + x, cy + y, ch);
		}
	}
	// 4. 앞면: 금(지그재그), 빠진 돌, 그을음, 이끼
	const crack = (x, y, len, dir) => {
		for (let i = 0; i < len; i++) {
			if (isStone(get(x, y))) put1(x, y, 'O');
			y += 1; x += (rnd() < 0.5 ? dir : 0);
		}
	};
	crack(60, 122, 22, 1); crack(178, 124, 18, -1); crack(250, 132, 30, 1); crack(20, 140, 20, -1); crack(140, 121, 10, 1);
	for (let k = 0; k < 26; k++) {
		const x = Math.floor(rnd() * CW), y = 120 + Math.floor(rnd() * 56);
		if (!isStone(get(x, y))) continue;
		for (let dy = 0; dy < 3; dy++) for (let dx = 0; dx < 5; dx++) if (isStone(get(x + dx, y + dy))) put1(x + dx, y + dy, dy === 0 ? 'O' : 'E');
	}
	for (let y = 118; y < CH; y++) for (let x = 0; x < CW; x++) {
		const ch = get(x, y);
		if (!isStone(ch)) continue;
		const soot = Math.hypot(x - 150, (y - 132) * 2) < 26 || Math.hypot(x - 60, (y - 128) * 2) < 18;
		if (soot) put1(x, y, ch === 'K' ? 'M' : 'N');
		else if (y > 166 && ((x * 5 + y * 3) % 11 < 2 || y > 178 && (x % 7) < 3)) put1(x, y, 'G');
	}
	// 5. 부서진 문: 판자 일부가 떨어져 안이 어둡다
	for (let y = 136; y < 176; y++) for (let x = 130; x < 160; x++) {
		const ch = get(x, y);
		if ((ch === 'W' || ch === 'V' || ch === 'F') && (x > 146 || (y > 150 && x > 138 && rnd() < 0.6))) put1(x, y, 'X');
	}
	// 6. 둘레의 무너진 돌 더미
	const rubble = (x0, y0, n, spread) => {
		for (let k = 0; k < n; k++) {
			const x = x0 + Math.floor((rnd() - 0.5) * spread * 2), y = y0 + Math.floor((rnd() - 0.5) * spread);
			const w = 3 + Math.floor(rnd() * 4), h = 2 + Math.floor(rnd() * 3);
			for (let dy = -1; dy <= h; dy++) for (let dx = -1; dx <= w; dx++) {
				const edge = dy === -1 || dx === -1 || dy === h || dx === w;
				if (edge && get(x + dx, y + dy) !== '.') continue;
				put1(x + dx, y + dy, edge ? 'O' : (dy === 0 ? 'K' : (rnd() < 0.5 ? 'M' : 'N')));
			}
		}
	};
	rubble(232, 24, 7, 12); // 무너진 지붕 귀퉁이 자리
	rubble(268, 176, 6, 14); // 오른쪽 탑 아래
	rubble(196, 178, 5, 10);
	rubble(100, 179, 4, 10);
	rubble(30, 178, 3, 8);
}

// ---------- 보루 (176, 40) 40x26 (2026-12-07 추가) [임시] ----------
// 북쪽 성벽에서 들판 쪽(위)으로 14px 튀어나온 보루. 칸의 위 14줄이 튀어나온 부분, 아래 12줄은 성벽 흉벽 자리를 덮는다.
// 성벽과 같은 시점(위에서 비스듬히, 윗면과 남쪽 면만 보인다): 들판 쪽 바깥 면은 보이지 않고
// 위 가장자리의 흉벽(돌출부 3개), 좌우의 낮은 옆벽, 가운데 판석 바닥으로 튀어나온 모양을 보인다.
// 빛은 왼쪽 위: 왼쪽 옆벽은 밝고 오른쪽 옆벽은 어둡다. 바닥은 맨 아래 줄에서 통로 판석과 그대로 이어진다.
// 기준점은 칸 왼쪽 위. 놓는 자리: (보루 왼쪽 x, WALL_TOP - 14). 흉벽(16px 반복) 위에 겹쳐 그린다.
// 횃불 자리: 가운데 돌출부, 보루 기준점 + (17, -6) (지금 횃불과 같은 높이 관계).
// 땅 그림자 (296, 40) 44x16: 보루 기준점에 맞춰 보루보다 먼저 그린다 (오른쪽 옆으로 3px 진다).
const BASTION = [176, 40];
const BASTION_RUINED = [[216, 40], [256, 40]];
const BASTION_SHADOW = [296, 40];
{
	const [X0, Y0] = BASTION;
	const P = (x, y) => img[y][x]; // 흉벽 칸 (0, 0) 16x12에서 열 무늬를 가져온다
	// 위 흉벽: 돌출부 10 + 틈 5 + 돌출부 10 + 틈 5 + 돌출부 10
	const cols = [];
	for (let i = 0; i < 10; i++) cols.push(i);
	for (let i = 10; i < 15; i++) cols.push(i);
	for (let i = 0; i < 10; i++) cols.push(i);
	for (let i = 10; i < 15; i++) cols.push(i);
	for (let i = 0; i < 10; i++) cols.push(i);
	cols.forEach((sc, x) => { for (let y = 0; y < 12; y++) at(X0 + x, Y0 + y, P(sc, y)); });
	// 바닥 판석 (12~25줄, 5~34열): 줄 높이 7, 돌 너비 10, 줄마다 5씩 엇갈림
	for (let r = 0; r < 2; r++) {
		const shift = r === 0 ? 0 : 5;
		for (let dy = 0; dy < 7; dy++) for (let x = 5; x < 35; x++) {
			const k = Math.floor((x - 5 + shift) / 10), dx = (x - 5 + shift) % 10;
			const tone = ['M', 'K', 'M'][(k + r * 2) % 3];
			let ch = tone;
			if (dy === 6 || dx === 9) ch = 'D';
			else if (dy === 0 || dx === 0) ch = tone === 'K' ? 'L' : 'K';
			if (dy === 3 && dx === 4 + ((k + r) % 3)) ch = 'N';
			at(X0 + x, Y0 + 12 + r * 7 + dy, ch);
		}
	}
	// 바닥에 지는 그늘: 위 흉벽 밑(12줄)과 왼쪽 옆벽 오른쪽(5열)
	for (let x = 5; x < 35; x++) at(X0 + x, Y0 + 12, 'E');
	for (let y = 12; y < 26; y++) at(X0 + 5, Y0 + y, 'E');
	// 옆벽 (12~25줄): 왼쪽은 밝은 윗면, 오른쪽은 어두운 윗면 + 빛 받는 안쪽 면 한 줄
	const WEST = ['O', 'L', 'K', 'M', 'O'];
	const EAST = ['O', 'K', 'N', 'N', 'D', 'O'];
	for (let y = 12; y < 26; y++) {
		WEST.forEach((ch, i) => at(X0 + i, Y0 + y, ch));
		EAST.forEach((ch, i) => at(X0 + 34 + i, Y0 + y, ch));
	}
	// 옆벽 이음매 (돌 한 덩이 7줄)
	for (const y of [18]) { for (let i = 1; i < 4; i++) at(X0 + i, Y0 + y, 'N'); for (let i = 1; i < 5; i++) at(X0 + 34 + i, Y0 + y, 'E'); }
	// 위 흉벽 돌출부와 옆벽이 만나는 모서리: 옆벽 윗면이 돌출부 남쪽 면 밑에서 시작한다
	for (const x of [1, 2, 3]) at(X0 + x, Y0 + 12, WEST[x] === 'L' ? 'K' : 'N');
	for (const x of [35, 36, 37, 38]) at(X0 + x, Y0 + 12, 'E');
	// 옆벽 아래 끝: 성벽 흉벽과 같은 높이로 남쪽 면을 보이고 통로에 그늘을 진다 (흉벽 6~11줄과 같은 줄)
	for (const [a, b] of [[0, 5], [34, 40]]) for (let x = a; x < b; x++) {
		const edge = x === a || x === b - 1;
		at(X0 + x, Y0 + 20, 'O');
		at(X0 + x, Y0 + 21, edge ? 'O' : 'D');
		at(X0 + x, Y0 + 22, edge ? 'O' : (x % 3 === 0 ? 'E' : 'D'));
		at(X0 + x, Y0 + 23, edge ? 'O' : 'D');
		at(X0 + x, Y0 + 24, 'O');
		at(X0 + x, Y0 + 25, 'E');
	}
	// 땅 그림자: 보루 오른쪽 옆 들판 (튀어나온 부분 3~13줄). 바깥 줄은 디더.
	const [SX, SY] = BASTION_SHADOW;
	for (let y = 3; y < 14; y++) for (let x = 40; x < 43; x++) {
		if (x === 42 && (y & 1)) continue;
		if (y === 3 && x > 40) continue;
		at(SX + x, SY + y, 'k');
	}
}

// ---------- 낡고 부서진 성벽 (튜토리얼 성채) [임시] ----------
// 멀쩡한 조각을 복사한 뒤 금, 떨어져 나간 돌, 이끼, 무너진 돌출부, 통로의 돌 부스러기를 만든다.
// 같은 조각이 되풀이돼 보이지 않게 조각마다 2~3장을 만들고, fortress_art.gd가 칸마다 멀쩡한 것과 섞어 고른다.
{
	let rs = 91;
	const rnd = () => { rs = (rs * 1103515245 + 12345) >>> 0; return (rs >>> 8) / 16777216; };
	const ri = (n) => Math.floor(rnd() * n);
	const g = (x, y) => (y >= 0 && y < H && x >= 0 && x < W ? img[y][x] : '.');
	const stone = (ch) => ch === 'L' || ch === 'K' || ch === 'M' || ch === 'N';
	const copy = (sx, sy, w, h, dx, dy, flip = false) => {
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) img[dy + y][dx + x] = img[sy + y][sx + (flip ? w - 1 - x : x)];
	};
	// 금: 돌 위에 지그재그 테두리 선
	const cracks = (x0, y0, w, h, n, len) => {
		for (let k = 0; k < n; k++) {
			let x = x0 + ri(w), y = y0 + ri(h);
			const dir = rnd() < 0.5 ? -1 : 1;
			for (let i = 0; i < len; i++) {
				if (x < x0 || x >= x0 + w || y < y0 || y >= y0 + h) break;
				if (stone(g(x, y))) at(x, y, 'O');
				if (rnd() < 0.6) y += 1; else x += dir;
			}
		}
	};
	// 떨어져 나간 돌: 위 테두리 + 그늘
	const chips = (x0, y0, w, h, n) => {
		for (let k = 0; k < n; k++) {
			const x = x0 + ri(Math.max(1, w - 3)), y = y0 + ri(Math.max(1, h - 2));
			const cw = 2 + ri(2);
			for (let dx = 0; dx < cw; dx++) {
				if (stone(g(x + dx, y))) at(x + dx, y, 'O');
				if (stone(g(x + dx, y + 1))) at(x + dx, y + 1, 'E');
			}
		}
	};
	// 이끼: 테두리·그늘 옆 돌에 몇 점씩
	const moss = (x0, y0, w, h, rate) => {
		for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
			const ch = g(x, y);
			if (!(stone(ch) || ch === 'D' || ch === 'E')) continue;
			const near = g(x, y + 1) === 'O' || g(x - 1, y) === 'O' || g(x + 1, y) === 'O';
			if (near && rnd() < rate) at(x, y, 'G');
		}
	};
	// 돌 부스러기 몇 개: 작은 돌(밝은 윗면)과 아래·오른쪽 그늘
	const pebbles = (x0, y0, w, h, n) => {
		for (let k = 0; k < n; k++) {
			const x = x0 + ri(Math.max(1, w - 2)), y = y0 + ri(Math.max(1, h - 2));
			const pw = 1 + ri(2);
			for (let dx = 0; dx < pw; dx++) { at(x + dx, y, 'K'); at(x + dx, y + 1, 'O'); }
			at(x + pw, y, 'O');
		}
	};
	// 무너진 돌출부: 위에서부터 들쭉날쭉 깎여 낮아진 그늘진 돌 부스러기, 깎인 가장자리는 테두리 (투명으로 두면 디펜스 화면에서 뒤가 검게 보인다)
	const breakTop = (x0, y0, w, depthMax) => {
		const cut = [];
		for (let x = 0; x < w; x++) cut.push(Math.max(0, Math.round(depthMax * (0.55 + 0.45 * Math.sin((x / w) * Math.PI)) - ri(2))));
		for (let x = 0; x < w; x++) {
			for (let y = 0; y < cut[x]; y++) at(x0 + x, y0 + y, (x + y) % 5 === 0 ? 'D' : 'E');
			at(x0 + x, y0 + cut[x], 'O');
			if (stone(g(x0 + x, y0 + cut[x] + 1))) at(x0 + x, y0 + cut[x] + 1, 'D');
		}
	};
	// 왼쪽에서부터 깎기 (서쪽 성벽의 바깥 흉벽)
	const breakLeft = (x0, y0, h, depthMax) => {
		for (let y = 0; y < h; y++) {
			const d = Math.max(0, Math.round(depthMax * (0.55 + 0.45 * Math.sin((y / h) * Math.PI)) - ri(2)));
			for (let x = 0; x < d; x++) at(x0 + x, y0 + y, (x + y) % 5 === 0 ? 'D' : 'E');
			at(x0 + d, y0 + y, 'O');
		}
	};

	const R = 344;
	// 흉벽 3장 (0,344) (16,344) (32,344): 1 = 돌출부가 무너짐, 2 = 금과 이끼, 3 = 돌출부 반쯤 무너짐 + 금
	for (let i = 0; i < 3; i++) {
		copy(0, 0, 16, 12, i * 16, R);
		cracks(i * 16, R, 16, 12, 1 + (i === 1 ? 2 : 0), 6);
		chips(i * 16, R + 1, 9, 6, 1);
		moss(i * 16, R, 16, 12, 0.15);
	}
	breakTop(1, R, 8, 5);
	breakTop(32 + 4, R, 6, 3);
	pebbles(1, R + 7, 14, 4, 2);
	// 통로 2장 (48,344) (80,344): 금, 깨진 판석, 이끼 낀 틈, 부스러기
	for (let i = 0; i < 2; i++) {
		const X = 48 + i * 32;
		copy(16, 0, 32, 34, X, R);
		cracks(X, R, 32, 34, 3 + i, 9);
		chips(X, R, 32, 34, 3);
		moss(X, R, 32, 34, 0.12);
		pebbles(X, R, 32, 34, 3 + i * 2);
	}
	// 깨져 빠진 판석 하나 (어두운 구멍)
	pebbles(84, R + 16, 10, 8, 4);
	// 안쪽 벽 2장 (112,344) (128,344)
	for (let i = 0; i < 2; i++) {
		const X = 112 + i * 16;
		copy(48, 0, 16, 10, X, R);
		cracks(X, R + 2, 16, 8, 2, 6);
		moss(X, R, 16, 10, 0.3);
	}
	box(118, R + 4, 4, 3, 'X'); frame(117, R + 3, 6, 5, 'O');
	// 서쪽 성벽 2장 (144,344) (176,344), 동쪽은 좌우 뒤집기 (208,344) (240,344)
	for (let i = 0; i < 2; i++) {
		const X = 144 + i * 32;
		copy(48, 92, 32, 16, X, R);
		cracks(X, R, 32, 16, 2, 7);
		chips(X + 8, R, 20, 16, 2);
		moss(X, R, 32, 16, 0.14);
		pebbles(X + 9, R, 18, 16, 2);
	}
	breakLeft(144, R + 1, 9, 5);
	for (let i = 0; i < 2; i++) copy(144 + i * 32, R, 32, 16, 208 + i * 32, R, true);
	// 남쪽 성벽 2장 (272,344) (288,344)
	for (let i = 0; i < 2; i++) {
		const X = 272 + i * 16;
		copy(112, 92, 16, 66, X, R);
		cracks(X, R + 4, 16, 62, 3, 8);
		chips(X, R + 4, 16, 34, 2);
		moss(X, R, 16, 66, 0.15);
		pebbles(X, R + 5, 16, 30, 2);
	}
	breakTop(272 + 1, R + 38, 8, 4);
	// 모서리 탑 (304,344): 흉벽 돌출부 두 곳이 무너지고 금·이끼·부스러기
	copy(0, 92, 48, 58, 304, R);
	cracks(304, R, 48, 58, 6, 9);
	chips(304 + 6, R + 6, 36, 36, 5);
	moss(304, R, 48, 58, 0.12);
	pebbles(304 + 8, R + 8, 32, 32, 5);
	breakTop(304 + 30, R, 12, 4);
	breakLeft(304, R + 26, 12, 4);
	// 성문 탑 (352,344)
	copy(128, 92, 28, 40, 352, R);
	cracks(352, R, 28, 40, 3, 7);
	moss(352, R, 28, 40, 0.15);
	pebbles(352 + 5, R + 5, 18, 18, 2);
	breakTop(352 + 16, R, 9, 3);
	// 찢어진 깃발 (380,344): 천에 구멍, 아래 끝이 찢겨 나갔다
	copy(88, 0, 10, 22, 380, R);
	for (let y = R + 13; y < R + 22; y++) for (let x = 381; x < 389; x++) {
		const cut = R + 13 + ((x * 5) % 7);
		if (y > cut) at(x, y, '.');
		else if (y === cut && g(x, y) !== '.') at(x, y, 'O');
	}
	at(383, R + 7, 'O'); at(384, R + 7, 'O'); at(383, R + 8, '.'); at(385, R + 10, 'O');
	// 낡은 보루 2장 (216,40) (256,40): 하나는 동쪽 돌출부가, 하나는 서쪽 돌출부와 옆벽이 무너졌다. 바깥 모양(판정)은 그대로.
	for (let i = 0; i < 2; i++) {
		const [X, Y] = BASTION_RUINED[i];
		copy(BASTION[0], BASTION[1], 40, 26, X, Y);
		cracks(X, Y, 40, 26, 4, 7);
		chips(X + 6, Y + 12, 28, 12, 3);
		moss(X, Y, 40, 26, 0.14);
		pebbles(X + 7, Y + 13, 26, 11, 4 + i * 2);
	}
	breakTop(216 + 29, 40 + 1, 10, 7);
	breakTop(256 + 1, 40 + 1, 9, 7);
	breakTop(256 + 16, 40 + 1, 8, 3);
	breakLeft(256, 40 + 11, 9, 4);
}

// ---------- 안뜰 물건 (410줄) [임시] ----------
// 위에서 비스듬히 본 모습 (윗면 + 앞면), 성과 같은 시점.
//   수레 (0,410) 28x18, 물통 (28,410) 10x13, 누운 통 (38,410) 14x6, 물 여물통 (52,410) 24x9, 무기대 (76,410) 24x16,
//   나무 상자 (100,410) 12x12, 부서진 상자 (112,410) 12x12, 자루 더미 (124,410) 16x10, 건초 더미 (140,410) 18x11,
//   돌 더미 (158,410) 22x12, 작은 돌 더미 (180,410) 12x7
{
	const P = 410;
	const g2 = (x, y) => (y >= 0 && y < H && x >= 0 && x < W ? img[y][x] : '.');
	// 수레: 짐칸(판자), 바퀴 둘, 앞으로 나온 손잡이 둘. 짐칸에 자루 하나.
	{
		const x0 = 0, y0 = P;
		box(x0 + 1, y0 + 1, 20, 12, 'W'); frame(x0, y0, 22, 14, 'O');
		for (let x = x0 + 1; x < x0 + 21; x++) { at(x, y0 + 1, 'Y'); at(x, y0 + 5, 'V'); at(x, y0 + 9, 'V'); }
		for (let y = y0 + 1; y < y0 + 13; y++) { at(x0 + 1, y, 'Y'); at(x0 + 20, y, 'V'); }
		box(x0 + 1, y0 + 14, 20, 2, 'V'); for (let x = x0; x < x0 + 22; x++) at(x, y0 + 16, 'O'); at(x0, y0 + 14, 'O'); at(x0, y0 + 15, 'O'); at(x0 + 21, y0 + 14, 'O'); at(x0 + 21, y0 + 15, 'O');
		for (const wx of [x0 + 2, x0 + 14]) { frame(wx, y0 + 12, 6, 6, 'O'); box(wx + 1, y0 + 13, 4, 4, 'V'); at(wx + 2, y0 + 14, 'W'); at(wx + 3, y0 + 15, 'W'); }
		for (const sy of [y0 + 3, y0 + 9]) { for (let x = x0 + 22; x < x0 + 28; x++) { at(x, sy - 1, 'O'); at(x, sy, 'W'); at(x, sy + 1, 'O'); } at(x0 + 27, sy, 'O'); }
		box(x0 + 5, y0 + 3, 7, 5, 's'); frame(x0 + 4, y0 + 2, 9, 7, 'O'); at(x0 + 6, y0 + 4, 'S'); at(x0 + 10, y0 + 6, 'S'); box(x0 + 5, y0 + 7, 7, 1, 'S');
	}
	// 물통 (물이 든 나무통)
	put(28, P, [
		'..OOOOOO..',
		'.OYYYYYYO.',
		'OYbbbbbbYO',
		'OYbwbbbbYO',
		'OYbbbbwbYO',
		'.OYYYYYYO.',
		'OOOOOOOOOO',
		'OWWDWWWDWO',
		'OWWDWWWDWO',
		'ODDDDDDDDO',
		'OWWDWWWDWO',
		'OVVDVVVDVO',
		'.OOOOOOOO.',
	]);
	// 누운 통
	put(38, P, [
		'.OOOOOOOOOOOO.',
		'OYYWWDWWWWDWWO',
		'OYYWWDWWWWDWWO',
		'OYYWWDWWWWDWVO',
		'OVYVVDVVVVDVVO',
		'.OOOOOOOOOOOO.',
	]);
	// 물 여물통
	put(52, P, [
		'OOOOOOOOOOOOOOOOOOOOOOOO',
		'OYYYYYYYYYYYYYYYYYYYYYYO',
		'OYbbbbbbbbbbbbbbbbbbbbYO',
		'OYbwwbbbbbbbbbbwbbbbbbYO',
		'OYbbbbbbbbbbbbbbbbbbbbYO',
		'OYYYYYYYYYYYYYYYYYYYYYYO',
		'OWWWWWWWWWWWWWWWWWWWWWWO',
		'OVWWWWWWWWWWWWWWWWWWWWVO',
		'OOOOOOOOOOOOOOOOOOOOOOOO',
	]);
	// 무기대: 기둥 둘과 가로대, 창 셋과 검 둘을 세워 두었다
	{
		const x0 = 76, y0 = P;
		for (const px of [x0 + 1, x0 + 21]) { for (let y = y0 + 4; y < y0 + 16; y++) { at(px - 1, y, 'O'); at(px, y, 'V'); at(px + 1, y, 'O'); } at(px, y0 + 3, 'O'); }
		for (let x = x0 + 1; x < x0 + 22; x++) { at(x, y0 + 6, 'O'); at(x, y0 + 7, 'W'); at(x, y0 + 8, 'O'); at(x, y0 + 13, 'O'); at(x, y0 + 14, 'V'); at(x, y0 + 15, 'O'); }
		const spear = (x) => {
			at(x, y0, 'O'); at(x - 1, y0 + 1, 'O'); at(x, y0 + 1, 'L'); at(x + 1, y0 + 1, 'O'); at(x - 1, y0 + 2, 'O'); at(x, y0 + 2, 'K'); at(x + 1, y0 + 2, 'O');
			for (let y = y0 + 3; y < y0 + 14; y++) { if (g2(x, y) !== 'O' || y === y0 + 3) at(x, y, 'V'); at(x + 1, y, 'O'); }
		};
		const sword = (x) => {
			for (let y = y0 + 1; y < y0 + 10; y++) { at(x - 1, y, 'O'); at(x, y, 'L'); at(x + 1, y, 'O'); }
			at(x, y0, 'O');
			for (let dx = -2; dx <= 2; dx++) { at(x + dx, y0 + 9, 'O'); at(x + dx, y0 + 10, dx === 0 ? 'V' : 'Y'); at(x + dx, y0 + 11, 'O'); }
			at(x, y0 + 12, 'V'); at(x - 1, y0 + 12, 'O'); at(x + 1, y0 + 12, 'O');
		};
		spear(x0 + 5); sword(x0 + 9); spear(x0 + 13); sword(x0 + 16); spear(x0 + 19);
	}
	// 나무 상자
	put(100, P, [
		'OOOOOOOOOOOO',
		'OYYYYYYYYYYO',
		'OYWWWWWWWWYO',
		'OYVVVVVVVVYO',
		'OYWWWWWWWWYO',
		'OYYYYYYYYYYO',
		'OOOOOOOOOOOO',
		'OWVWWWWWWVWO',
		'OWWVWWWWVWWO',
		'OWWWVWWVWWWO',
		'OVVVVVVVVVVO',
		'OOOOOOOOOOOO',
	]);
	// 부서진 상자: 윗판이 빠져 속이 어둡고 판자 하나가 옆에 떨어졌다
	put(112, P, [
		'OOOOOOOO....',
		'OYYYYYYO....',
		'OYXXXXXOOOOO',
		'OYXXVXXXXXYO',
		'OYXXXXXXXXYO',
		'OYYYYYYYYYYO',
		'OOOOOOOOOOOO',
		'OWVWWWWWOWWO',
		'OWWVWWWO.OWO',
		'OWWWVWWWOWWO',
		'OVVVVVVVVVVO',
		'OOOOOOOOOOOO',
	]);
	// 자루 더미
	put(124, P, [
		'.....OOOOO......',
		'....OsssssO.....',
		'..OOOsSssssOOO..',
		'.OsssOsSsSOsssO.',
		'OssssOOsSOssssSO',
		'OsSsssOOOsssSsSO',
		'OssSssSOsssssSSO',
		'OSsssSSOSsssSSSO',
		'.OSSSSO.OSSSSSO.',
		'..OOOO...OOOOO..',
	]);
	// 건초 더미
	put(140, P, [
		'.....OOOOOOO......',
		'...OOhhhhhhhOO....',
		'..OhhHhhhhHhhhO...',
		'.OhhhhhHhhhhhhhOO.',
		'.OhHhhhhhhhHhhhhhO',
		'OhhhhHhhhHhhhhHhhO',
		'OhhhhhhhhhhhhhhhhO',
		'OHhHhhHhhHhhHhhHhO',
		'OHHHHHHHHHHHHHHHHO',
		'.OHHHHHHHHHHHHHHO.',
		'..OOOOOOOOOOOOOO..',
	]);
	// 돌 더미 (무너진 성벽 조각)
	const pile = (x0, y0, w, h, n, seed) => {
		let s = seed;
		const r = () => { s = (s * 1103515245 + 12345) >>> 0; return (s >>> 8) / 16777216; };
		for (let k = 0; k < n; k++) {
			const t = k / n;
			const bw = 3 + Math.floor(r() * 4), bh = 2 + Math.floor(r() * 2);
			const cx = x0 + Math.floor(w / 2 + (r() - 0.5) * (w - bw - 2) * (1 - t * 0.5)) - Math.floor(bw / 2);
			const cy = y0 + Math.floor((h - bh - 2) * (1 - t) * (0.6 + r() * 0.4)) + 1;
			for (let dy = -1; dy <= bh; dy++) for (let dx = -1; dx <= bw; dx++) {
				const x = cx + dx, y = cy + dy;
				if (x < x0 || y < y0 || x >= x0 + w || y >= y0 + h) continue;
				const edge = dy === -1 || dx === -1 || dy === bh || dx === bw;
				at(x, y, edge ? 'O' : (dy === 0 ? 'K' : (dx === bw - 1 ? 'N' : 'M')));
			}
		}
	};
	pile(158, P, 22, 12, 11, 7);
	pile(180, P, 12, 7, 6, 3);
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

// ---------- 횃불 빛 번짐 (100, 0) 32x24 (2026-12-07 추가) ----------
// 횃불 둘레에 깔리는 반투명 빛. 횃불 그림(6x12)의 불꽃 가운데(횃불 칸의 (2, 1))가 이 그림의 (16, 9)에 오게 겹쳐 그린다.
// 계단 모양 고리 셋 + 경계 디더.
{
	const BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
	for (let y = 0; y < 24; y++) for (let x = 0; x < 32; x++) {
		const dx = (x + 0.5 - 16) / 16, dy = (y + 0.5 - 9) / 11, d = Math.sqrt(dx * dx + dy * dy) + (BAY[y & 3][x & 3] / 16 - 0.5) * 0.12;
		const ch = d < 0.33 ? '1' : d < 0.62 ? '2' : d < 0.95 ? '3' : '.';
		if (ch !== '.') img[y][100 + x] = ch;
	}
}

// ---------- 낡음 (weather) ----------
// 돌 칸에 이끼(틈 아래·그늘진 아래쪽), 그을음 얼룩(돌을 한 단 어둡게), 금, 떨어져 나간 돌 조각을 씨앗값으로 넣는다.
// amount: 0~1 (영웅이 서는 통로는 낮게). 칸 자리와 크기는 바꾸지 않는다.
const STONE_DARKER = { L: 'K', K: 'M', M: 'N', N: 'D', D: 'E', E: 'E' };
function weather(g, x0, y0, w, h, seed, amount) {
	let rs = seed >>> 0;
	const rnd = () => { rs = (rs * 1103515245 + 12345) >>> 0; return (rs >>> 8) / 16777216; };
	const hash = (x, y, k) => { let v = (x * 73856093) ^ (y * 19349663) ^ (k * 83492791) ^ seed; v = (v ^ (v >>> 13)) * 1274126177; return ((v ^ (v >>> 16)) >>> 0) / 4294967296; };
	const vn = (x, y, sc, k) => {
		const fx = x / sc, fy = y / sc, ix = Math.floor(fx), iy = Math.floor(fy), tx = fx - ix, ty = fy - iy;
		const a = hash(ix, iy, k), b = hash(ix + 1, iy, k), c = hash(ix, iy + 1, k), d = hash(ix + 1, iy + 1, k);
		return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty;
	};
	const at = (x, y) => (y >= 0 && y < g.length && x >= 0 && x < g[0].length ? g[y][x] : '.');
	const stone = (ch) => 'LKMNDE'.includes(ch);
	for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
		const ch = g[y][x];
		if (!stone(ch)) continue;
		// 그을음: 큰 얼룩
		if (vn(x, y, 7, 1) > 1 - 0.2 * amount) g[y][x] = STONE_DARKER[ch];
		// 이끼: 테두리·그늘 바로 아래 칸 (위에 걸친 돌 밑 습한 곳)
		const up = at(x, y - 1);
		if ((up === 'O' || up === 'E') && ch !== 'E' && vn(x, y, 5, 2) > 0.62 && hash(x, y, 3) < 0.55 * amount + 0.1) {
			g[y][x] = hash(x, y, 4) < 0.6 ? 'g' : 'G';
			if (hash(x, y, 5) < 0.3 && stone(at(x, y + 1))) g[y + 1][x] = 'g';
		}
	}
	// 금: 밝은 면에 짧은 비스듬한 선
	const cracks = Math.round(w * h / 260 * amount);
	for (let n = 0; n < cracks; n++) {
		let x = x0 + Math.floor(rnd() * w), y = y0 + Math.floor(rnd() * h);
		const dir = rnd() < 0.5 ? -1 : 1;
		for (let i = 0; i < 3 + Math.floor(rnd() * 3); i++) {
			if (!'LKM'.includes(at(x, y))) break;
			g[y][x] = 'E';
			y += 1; if (rnd() < 0.6) x += dir;
		}
	}
	// 떨어져 나간 돌 조각: 밝은 칸 하나가 패인다 (안은 그늘, 오른쪽 아래 가장자리는 빛)
	const chips = Math.round(w * h / 500 * amount);
	for (let n = 0; n < chips; n++) {
		const x = x0 + Math.floor(rnd() * (w - 2)), y = y0 + Math.floor(rnd() * (h - 2));
		if (!'LKM'.includes(at(x, y)) || !'LKM'.includes(at(x + 1, y + 1))) continue;
		g[y][x] = 'O'; g[y][x + 1] = 'E'; g[y + 1][x] = 'E'; g[y + 1][x + 1] = 'K';
	}
}
// ---------- 두 성채 갈라 그리기 (2026-12-07 사용자 요청) ----------
// 최후의 성채(멀쩡한 SHEET_* 칸) = 반듯한 마름돌, 밝고 가지런한 줄눈, 또렷한 갓돌, 쇠 띠·리벳과 청동 장식, 짙은 깃발, 정돈된 소품.
// 튜토리얼 성채(*_RUINED 칸) = 더 짙은 이끼·그을음, 무너진 총안, 덧댄 판자와 나무 버팀목, 바랜 깃발.
// 낡은 칸들은 위에서 옛 멀쩡한 그림을 복사해 만들었으므로, 여기서 멀쩡한 칸을 다시 그려도 낡은 칸은 거친 옛 돌 그대로다.
// 칸 자리와 크기는 그대로. 새 칸은 시트 빈 곳에 더한다 [모두 임시]:
//   낡은 흉벽 4·5 (400,344) (416,344) 16x12, 낡은 통로 3 (432,344) 32x34, 낡은 안쪽 벽 3·4 (464,344) (480,344) 16x10,
//   나무 버팀목 (496,344) 12x22, 판자 더미 (508,344) 16x9, 비계 (524,344) 24x28, 바랜 깃발 2 (552,344) 10x22,
//   화살 묶음 (192,410) 10x14, 쌓은 상자 (204,410) 24x20, 늘어선 통 (228,410) 30x14, 화로 (258,410) 12x16, 쇠 보강판 (270,410) 10x10.
//   통로 버팀목 (344,0) 16x36, 꺼진 횃불 (362,0) 6x12, 화로 3장 (370,0) (382,0) (394,0) 12x16, 창걸이 (406,0) 16x22, 방패 줄 (422,0) 26x14, 보루 깃발 (450,0) 12x22.
{
	let rs = 7;
	const rnd = () => { rs = (rs * 1103515245 + 12345) >>> 0; return (rs >>> 8) / 16777216; };
	const g = (x, y) => (y >= 0 && y < H && x >= 0 && x < W ? img[y][x] : '.');
	const copy = (sx, sy, w, h, dx, dy) => { for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) img[dy + y][dx + x] = img[sy + y][sx + x]; };
	const stone = (ch) => 'LKMN'.includes(ch);
	const wood = (ch) => ch === 'Y' || ch === 'W' || ch === 'V';
	// 가로 판자 (덧댄 판자): 판자마다 3줄 (밝음, 나무, 어두움), 양 끝에 못(쇠)
	const planksH = (x0, y0, w, h) => {
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
			const row = y % 3;
			let ch = row === 0 ? 'Y' : row === 1 ? 'W' : 'V';
			if (x === 0 || x === w - 1 || y === h - 1) ch = 'O';
			at(x0 + x, y0 + y, ch);
		}
		for (let y = 1; y < h - 1; y += 3) { at(x0 + 1, y0 + y, 'I'); at(x0 + w - 2, y0 + y, 'I'); }
	};
	// 굵은 막대 (버팀목): a→b, 폭 2 (왼쪽 밝음), 둘레 테두리
	const beam = (ax, ay, bx, by) => {
		const n = Math.max(Math.abs(bx - ax), Math.abs(by - ay));
		const pts = [];
		for (let i = 0; i <= n; i++) pts.push([Math.round(ax + (bx - ax) * i / n), Math.round(ay + (by - ay) * i / n)]);
		for (const [x, y] of pts) for (const [dx, dy] of [[-1, 0], [2, 0], [0, -1], [1, -1], [0, 1], [1, 1]]) if (!wood(g(x + dx, y + dy))) at(x + dx, y + dy, 'O');
		for (const [x, y] of pts) { at(x, y, 'Y'); at(x + 1, y, 'W'); }
	};

	// ===== 1. 튜토리얼 성채: 새 낡은 칸 (옛 그림에서 만든 낡은 칸을 바탕으로) =====
	const R = 344;
	// 낡은 흉벽 4: 무너진 돌출부 자리에 판자를 덧댔다
	copy(0, R, 16, 12, 400, R);
	planksH(401, R + 1, 8, 6);
	// 낡은 흉벽 5: 돌출부가 반쯤 무너지고 그을음이 짙다
	copy(32, R, 16, 12, 416, R);
	for (let y = R + 1; y < R + 10; y++) for (let x = 416; x < 432; x++) if (stone(g(x, y)) && rnd() < 0.35) at(x, y, g(x, y) === 'N' ? 'D' : 'N');
	// 낡은 통로 3: 깨진 판석 자리를 판자로 덮었다
	copy(48, R, 32, 34, 432, R);
	planksH(432 + 6, R + 11, 12, 8);
	// 낡은 안쪽 벽 3: 비스듬한 버팀목이 벽을 받친다 / 4: 판자를 가로로 덧댔다
	copy(112, R, 16, 10, 464, R);
	beam(466, R + 8, 475, R + 1);
	copy(128, R, 16, 10, 480, R);
	planksH(482, R + 2, 11, 6);
	// 나무 버팀목 (496,344) 12x22: 벽에 기대 세운 기둥과 비스듬한 받침, 아래 쐐기돌
	beam(498, R + 20, 505, R + 1);
	beam(503, R + 20, 507, R + 10);
	for (const [x, y, c] of [[497, R + 21, 'O'], [498, R + 21, 'N'], [499, R + 21, 'N'], [500, R + 21, 'O'], [503, R + 21, 'N'], [504, R + 21, 'N'], [505, R + 21, 'O']]) at(x, y, c);
	// 판자 더미 (508,344) 16x9
	planksH(509, R + 4, 14, 5);
	planksH(511, R + 1, 11, 4);
	// 비계 (524,344) 24x28: 기둥 둘, 가로대 둘, 걸친 발판, 비스듬한 받침, 묶은 줄 [임시]
	for (const px of [526, 543]) {
		for (let y = R; y < R + 28; y++) { at(px - 1, y, 'O'); at(px, y, y === R || y === R + 27 ? 'O' : 'Y'); at(px + 1, y, y === R || y === R + 27 ? 'O' : 'V'); at(px + 2, y, 'O'); }
	}
	for (const y of [R + 6, R + 18]) for (let x = 524; x < 548; x++) { if (!wood(g(x, y - 1))) at(x, y - 1, 'O'); at(x, y, 'W'); at(x, y + 1, 'V'); at(x, y + 2, 'O'); }
	planksH(524, R + 9, 24, 4);
	beam(529, R + 25, 539, R + 14);
	for (const [x, y] of [[526, R + 6], [543, R + 6], [526, R + 18], [543, R + 18]]) { at(x, y, 's'); at(x + 1, y + 1, 's'); }
	// 바랜 깃발 2 (552,344): 더 찢기고 구멍 난 천
	copy(380, R, 10, 22, 552, R);
	for (let y = R + 9; y < R + 22; y++) for (let x = 553; x < 561; x++) {
		const cut = R + 9 + ((x * 7) % 5) + (x === 556 ? 6 : 0);
		if (y > cut) at(x, y, '.');
		else if (y === cut && g(x, y) !== '.') at(x, y, 'O');
	}
	at(556, R + 5, 'O'); at(557, R + 5, 'O'); at(556, R + 6, '.');
	// 낡은 깃발들: 천을 바랜 색으로 (짙은 피 색 → 바랜 갈색, 금실 → 흙빛)
	for (const x0 of [380, 552]) for (let y = R; y < R + 22; y++) for (let x = x0; x < x0 + 10; x++) {
		const ch = g(x, y);
		if (ch === 'C') at(x, y, 'n'); else if (ch === 'c') at(x, y, 'm'); else if (ch === 'Q') at(x, y, 'u');
	}

	// ===== 2. 최후의 성채: 멀쩡한 칸을 다시 그린다 =====
	// 흉벽 (0,0) 16x12: 또렷한 갓돌(밝은 윗면 + 그 밑 그늘 줄), 틈의 낮은 벽에도 갓돌
	put(0, 0, [
		'OOOOOOOOOOOOOOOO',
		'OLLLLLLLLOEEEEEE',
		'OLKKKKKKNOEEOOOO',
		'ONNNNNNNNOEELLLK',
		'OKMMMMMMNOEEKKKN',
		'OKMMMMMMNOEDNNNN',
		'OMNNNNNNNOOOOOOO',
		'OOOOOOOOOODDDDDD',
		'ODDDDDDDDOEEEEEE',
		'ODDDDDDDDOOOOOOO',
		'OOOOOOOOOOEEEEEE',
		'EEEEEEEEEEEEEEEE',
	]);
	// 통로 (16,0) 32x34: 반듯한 큰 마름돌. 줄눈은 밝고 가지런하다 (K), 돌은 위·왼쪽 모서리가 빛나고 아래·오른쪽 안쪽이 그늘.
	{
		const rowsH = [9, 8, 9, 8];
		let y = 0;
		rowsH.forEach((h, r) => {
			const shift = r % 2 === 0 ? 0 : 8;
			for (let k = -1; k < 3; k++) {
				const sx = k * 16 + shift;
				const tone = ['M', 'M', 'N', 'M'][(r * 3 + k + 4) % 4];
				for (let dy = 0; dy < h; dy++) for (let dx = 0; dx < 16; dx++) {
					const x = sx + dx;
					if (x < 0 || x >= 32) continue;
					let ch = tone;
					if (dy === h - 1 || dx === 15) ch = 'K';                            // 줄눈
					else if (dy === 0 || dx === 0) ch = tone === 'N' ? 'M' : 'L';       // 빛 받는 모서리
					else if (dy === h - 2 || dx === 14) ch = tone === 'N' ? 'D' : 'N';  // 그늘진 모서리
					img[y + dy][16 + x] = ch;
				}
			}
			y += h;
		});
	}
	// 안쪽 벽 (48,0) 16x10: 위 갓돌, 큰 마름돌 두 줄, 밝은 줄눈 (어두운 면이라 줄눈은 M)
	put(48, 0, [
		'LLLLLLLLLLLLLLLL',
		'OOOOOOOOOOOOOOOO',
		'NNNNNNNMNNNNNNNM',
		'DDDDDDDMDDDDDDDM',
		'MMMMMMMMMMMMMMMM',
		'NNNMNNNNNNNMNNNN',
		'DDDMDDDDDDDMDDDD',
		'MMMMMMMMMMMMMMMM',
		'EEEEEEEEEEEEEEEE',
		'OOOOOOOOOOOOOOOO',
	]);
	// 깃발 (88,0) 10x22: 청동 가로대(끝 장식), 청동 띠 둘, 짙은 붉은 천, 밝은 청동 무늬, 찢기지 않은 제비꼬리 끝
	put(88, 0, [
		'OOOOOOOOOO',
		'PJJJJJJJJT',
		'OOOOOOOOOO',
		'.OQQQQQJO.',
		'.OCCCCCcO.',
		'.OCCPCCcO.',
		'.OCPPPCcO.',
		'.OCCPCCcO.',
		'.OCCPCCcO.',
		'.OCCCCCcO.',
		'.OCCCCCcO.',
		'.OCPCPCcO.',
		'.OCCPCCcO.',
		'.OCCCCCcO.',
		'.OCCCCCcO.',
		'.OCCCCCcO.',
		'.OQQQQQJO.',
		'.OCCCCCcO.',
		'.OCCOCCcO.',
		'.OCO.OccO.',
		'.OO...OOO.',
		'..........',
	]);
	// 탑 깃발 2장: 무늬를 밝은 청동으로, 깃대 끝에 청동 꼭지
	for (const x0 of [138, 150]) {
		for (let y = 0; y < 18; y++) for (let x = x0; x < x0 + 12; x++) if (g(x, y) === 'Q') at(x, y, 'P');
		at(x0 + 1, 0, 'P');
	}
	// 모서리 탑 (0,92): 뚜껑문에 쇠 띠 둘과 청동 리벳, 청동 손잡이
	{
		const hx = 24 - 5, hy = 92 + 24 - 3;
		for (const yy of [hy + 2, hy + 4]) { for (let x = hx + 1; x < hx + 9; x++) at(x, yy, 'I'); at(hx + 2, yy, 'P'); at(hx + 7, yy, 'P'); }
		at(hx + 4, hy + 1, 'J'); at(hx + 5, hy + 1, 'P');
	}
	// 성 (0,160): 문에 쇠 띠 셋과 청동 리벳, 청동 문고리. 둥근 탑 지붕 꼭대기에 청동 꼭지.
	{
		const DX = 130, DY = 296, DW = 28;
		for (let x = DX; x < DX + DW; x++) if (g(x, DY + 23) === 'D') at(x, DY + 23, 'W');
		for (const yy of [DY + 10, DY + 22, DY + 32]) for (let x = DX; x < DX + DW; x++) if ('WVD'.includes(g(x, yy))) at(x, yy, (x - DX) % 5 === 2 ? 'P' : 'I');
		at(DX + 20, DY + 26, 'J'); at(DX + 20, DY + 27, 'P'); at(DX + 19, DY + 28, 'J'); at(DX + 21, DY + 28, 'J');
		for (const cx of [32, 256]) { const ty = 160 + 100; at(cx, ty - 1, 'P'); at(cx - 1, ty, 'J'); at(cx, ty, 'P'); at(cx + 1, ty, 'T'); at(cx, ty + 1, 'T'); }
	}
	// 보루 (176,40): 양쪽 돌출부 남쪽 면에 쇠 띠와 청동 리벳
	for (const x0 of [177, 207]) { for (let x = x0; x < x0 + 8; x++) at(x, 48, 'I'); at(x0 + 1, 48, 'P'); at(x0 + 6, 48, 'P'); }

	// ===== 3. 최후의 성채 안뜰 소품 (410줄) [임시] =====
	const P0 = 410;
	// 화살 묶음 (192,410) 10x14: 끈으로 묶어 세운 화살 다발 (깃은 밝은 돌빛, 아래 쇠 받침)
	put(192, P0, [
		'.L.L.L.L..',
		'.LKLKLKL..',
		'.KLKLKLK..',
		'.OYOYOYO..',
		'.OYOYOYO..',
		'.OsssssO..',
		'.OYOYOYO..',
		'.OYOYOYO..',
		'.OYOYOYO..',
		'.OsssssO..',
		'.OYOYOYO..',
		'..IiIiI...',
		'..OOOOO...',
		'..........',
	]);
	// 쌓은 상자 (204,410) 24x20: 상자(100,410)를 아래 둘, 위 하나로 가지런히 쌓았다
	copy(100, 410, 12, 12, 204, P0 + 8);
	copy(100, 410, 12, 12, 216, P0 + 8);
	for (let y = 0; y < 12; y++) for (let x = 0; x < 12; x++) { const ch = img[410 + y][100 + x]; if (ch !== '.') at(210 + x, P0 + y, ch); }
	// 늘어선 통 (228,410) 30x14: 물통(28,410) 셋을 나란히, 테는 쇠
	for (let i = 0; i < 3; i++) for (let y = 0; y < 13; y++) for (let x = 0; x < 10; x++) {
		const ch = img[410 + y][28 + x];
		if (ch !== '.') at(228 + i * 10 + x, P0 + y, ch === 'V' && (y === 3 || y === 9) ? 'I' : ch);
	}
	// 화로 (258,410) 12x16: 쇠 그릇에 숯불, 세 다리 [임시]
	put(258, P0, [
		'....F.......',
		'...FRF.F....',
		'..RFRRFRF...',
		'.rRRFRRRRr..',
		'OIiiiiiiiIO.',
		'OIIIIIIIIIO.',
		'.OIIPIIPIO..',
		'..OIIIIIO...',
		'...OIIIO....',
		'...O.I.O....',
		'..O..I..O...',
		'..O..I..O...',
		'.O...I...O..',
		'.O...O...O..',
		'OO..OOO..OO.',
		'............',
	]);
	// 쇠 보강판 (270,410) 10x10: 안쪽 벽에 박는 쇠 띠 판과 청동 리벳 (영웅 자리 사이 등에 띄엄띄엄)
	put(270, P0, [
		'OOOOOOOOOO',
		'OiiiiiiiiO',
		'OiPIIIIPIO',
		'OIIIIIIIIO',
		'OIIJPJIIIO',
		'OIIIIIIIIO',
		'OIIIIIIIIO',
		'OiPIIIIPIO',
		'OIIIIIIIIO',
		'OOOOOOOOOO',
	]);
	// ===== 4. 디펜스 세션 요청 그림 (2026-12-07) [모두 임시] =====
	// 통로 버팀목 (344,0) 16x36: 통로 바닥(아래 끝)에서 흉벽 쪽(위)으로 기댄 나무 둘과 흉벽에 댄 널. 튜토리얼 성채.
	planksH(344, 0, 16, 7);
	beam(346, 34, 348, 6);
	beam(356, 34, 353, 6);
	beam(347, 22, 355, 18);
	for (const [x, y, c] of [[345, 35, 'O'], [346, 35, 'N'], [347, 35, 'N'], [348, 35, 'O'], [355, 35, 'O'], [356, 35, 'N'], [357, 35, 'N'], [358, 35, 'O']]) at(x, y, c);
	// 꺼진 횃불 (362,0) 6x12: 횃불(76,0)과 같은 자루, 불꽃 대신 검게 탄 머리와 남은 불씨 하나
	put(362, 0, [
		'......',
		'......',
		'..O...',
		'.OXO..',
		'OXXrO.',
		'.OVO..',
		'.OVO..',
		'.OVO..',
		'.OVO..',
		'.OVO..',
		'..O...',
		'......',
	]);
	// 화로 3장 (370,0) (382,0) (394,0) 12x16: 쇠 그릇과 세 다리는 같고 불꽃만 다르다. 다리 아래 가운데 = 칸의 (5, 14).
	const BRAZIER_BASE = [
		'OIiiiiiiiIO.',
		'OIIIIIIIIIO.',
		'.OIIPIIPIO..',
		'..OIIIIIO...',
		'...OIIIO....',
		'...O.I.O....',
		'..O..I..O...',
		'..O..I..O...',
		'.O...I...O..',
		'.O...O...O..',
		'OO..OOO..OO.',
		'............',
	];
	const BRAZIER_FLAMES = [
		['....F.......', '...FRF.F....', '..RFRRFRF...', '.rRRFRRRRr..'],
		['.....F......', '..F.FRF.....', '..RFRFRRF...', '.rRRRFRRRr..'],
		['...F...F....', '..FRF.FR....', '..RRFRFRF...', '.rRFRRRRRr..'],
	];
	BRAZIER_FLAMES.forEach((fl, i) => put(370 + i * 12, 0, [...fl, ...BRAZIER_BASE]));
	// 창걸이 (406,0) 16x22: 기둥 둘과 가로대 둘, 쇠 촉 창 셋을 세워 걸었다. 최후의 성채 통로.
	put(406, 0, [
		'..O....O....O...',
		'.OiO..OiO..OiO..',
		'.OIO..OIO..OIO..',
		'..O....O....O...',
		'OOYOOOOYOOOOYOOO',
		'OWWWWWWWWWWWWWWO',
		'OVOVOOOVOOOOVOVO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OWOYO..YO..OYOWO',
		'OOOYOOOYOOOOYOOO',
		'OWWWWWWWWWWWWWWO',
		'OVVVVVVVVVVVVVVO',
		'OWOOOOOOOOOOOOWO',
		'OWO..........OWO',
		'OVO..........OVO',
		'OOO..........OOO',
	]);
	// 방패 줄 (422,0) 26x14: 가로대에 둥근 방패 셋 (청동 테, 붉은 바탕, 쇠 돌기)
	{
		for (let x = 422; x < 448; x++) { at(x, 1, 'O'); at(x, 2, 'W'); at(x, 3, 'O'); }
		for (let i = 0; i < 3; i++) {
			const cx = 426 + i * 9, cy = 7;
			for (let y = -5; y <= 5; y++) for (let x = -4; x <= 4; x++) {
				const d = Math.hypot(x * 1.05, y * 0.85);
				if (d > 4.6) continue;
				let ch = d > 3.7 ? 'O' : d > 2.8 ? (x + y < 0 ? 'P' : 'J') : (x + y < -1 ? 'C' : 'c');
				if (d < 1.1) ch = x + y < 0 ? 'i' : 'I';
				at(cx + x, cy + y, ch);
			}
		}
	}
	// 보루 깃발 (450,0) 12x22: 청동 꼭지를 단 깃대와 짙은 붉은 깃발 (청동 띠와 무늬). 깃대 아래 끝 = 칸의 (1, 21).
	put(450, 0, [
		'PJ..........',
		'OO..........',
		'OVOOOOOOOOO.',
		'OVQQQQQQQJO.',
		'OVCCCCCCCcO.',
		'OVCCCPCCCcO.',
		'OVCCPPPCCcO.',
		'OVCCCPCCCcO.',
		'OVCCCPCCCcO.',
		'OVCCCCCCCcO.',
		'OVQQQQQQQJO.',
		'OVCCCCCCcO..',
		'OVCCCCCcO...',
		'OVOOOOOO....',
		'OV..........',
		'OV..........',
		'OV..........',
		'OV..........',
		'OV..........',
		'OV..........',
		'OV..........',
		'OO..........',
	]);
}

// 최후의 성채(멀쩡한 칸: 흉벽, 통로, 안쪽 벽, 탑, 성, 보루)는 정비가 잘된 성이라 낡음을 넣지 않는다 (2026-12-07 사용자 요청).
// 튜토리얼 성채(낡은 칸)는 낡음을 두 번 넣어 이끼·그을음·금을 더 짙게 한다.
weather(img, 288, 160, 288, 184, 17, 1);   // 무너진 성
weather(img, 288, 160, 288, 184, 27, 0.8);
weather(img, 0, 344, 576, 66, 18, 1);      // 낡은 성벽 조각 (새 낡은 칸 포함)
weather(img, 0, 344, 576, 66, 28, 1);
weather(img, 216, 40, 80, 26, 20, 1);      // 낡은 보루
weather(img, 216, 40, 80, 26, 30, 1);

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

// ---------- 긴 육각형 성채 (outline.png, outline_ruined.png) ----------
// 사용자 요청: 직사각형이 어색하다, 긴 육각형처럼 실제 같은 모양으로. 북쪽 성벽(디펜스에서 영웅이 서는 곳, 타일로 그린다)은
// 곧게 두고, 나머지 성벽(서북 → 서 → 서남 → 남(성문) → 동남 → 동 → 동북)을 비스듬한 성벽과 꼭짓점 탑으로 한 장에 그린다.
// 안뜰 흙바닥과 성 문 → 성문 판석 길도 함께 그린다. 좌표는 디펜스 화면 기준이고 그림의 왼쪽 위가 (OUT_X, OUT_Y).
// 성벽 중심선·두께·탑 자리는 scripts/fortress_art.gd의 WALL_LINE, WALL_HALF, WALL_FACE, TOWERS, GATE_TOWERS와 같아야 한다.
{
	const OUT_X = -104, OUT_Y = 236, OW = 848, OH = 440;
	const LINE = [[16, 270], [-76, 440], [44, 630], [596, 630], [716, 440], [624, 270]];
	const GATE_L = 288, GATE_R = 352;
	const HALF = 16, FACE = 10;
	const CENTER = [320, 450];
	const TOWERS = [[-100, 416], [692, 416], [20, 606], [572, 606]]; // 48x58 탑 (왼쪽 위)
	const GATE_TOWERS = [[264, 592], [348, 592]]; // 28x40 성문 탑
	const PATH_TOP = 336 + 184 - 2, PATH_L = 304, PATH_W = 32;
	const segs = [];
	for (let i = 0; i < LINE.length - 1; i++) segs.push([LINE[i], LINE[i + 1]]);
	segs.splice(2, 1, [[44, 630], [GATE_L, 630]], [[GATE_R, 630], [596, 630]]);
	const segInfo = segs.map(([a, b], i) => {
		const len = Math.hypot(b[0] - a[0], b[1] - a[1]);
		const dir = [(b[0] - a[0]) / len, (b[1] - a[1]) / len];
		let n = [-dir[1], dir[0]];
		const mid = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
		if (n[0] * (CENTER[0] - mid[0]) + n[1] * (CENTER[1] - mid[1]) > 0) n = [-n[0], -n[1]];
		// 성문 쪽 끝은 늘이지 않는다 (트인 곳). 나머지 끝은 탑 밑으로 조금 늘여 이음매를 덮는다.
		const gateEnd = (i === 2) ? 'b' : (i === 3 ? 'a' : '');
		return { a, len, dir, n, i, gateEnd };
	});
	const inside = (x, y) => { // 중심선 다각형 안 (북쪽은 y 280에서 닫는다)
		let c = false;
		for (let i = 0, j = LINE.length - 1; i < LINE.length; j = i++) {
			const [xi, yi] = LINE[i], [xj, yj] = LINE[j];
			if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
		}
		return c;
	};
	const hash = (a, b, c) => { let h = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791); h = Math.imul(h ^ (h >>> 13), 1274126177); return (h ^ (h >>> 16)) >>> 0; };

	function buildOutline(ruined) {
		const c = Array.from({ length: OH }, () => Array(OW).fill('.'));
		const kind = Array.from({ length: OH }, () => new Uint8Array(OW)); // 1 흉벽, 2 통로, 3 안쪽 가장자리, 4 면
		const set = (x, y, ch) => { const ix = x - OUT_X, iy = y - OUT_Y; if (ix >= 0 && iy >= 0 && ix < OW && iy < OH) c[iy][ix] = ch; };
		const get = (x, y) => { const ix = x - OUT_X, iy = y - OUT_Y; return ix >= 0 && iy >= 0 && ix < OW && iy < OH ? c[iy][ix] : '.'; };
		// 1. 안뜰 흙바닥 (얼룩 조금)
		for (let y = 280; y < OUT_Y + OH; y++) for (let x = OUT_X; x < OUT_X + OW; x++) {
			if (!inside(x + 0.5, y + 0.5)) continue;
			const h = hash(x >> 4, y >> 4, 23);
			const sx = (x >> 4) * 16 + (h % 11) + 2, sy = (y >> 4) * 16 + ((h >> 4) % 11) + 2;
			set(x, y, (h % 3 === 0 && y === sy && x >= sx && x < sx + 3) ? 'U' : 'u');
		}
		// 성문 통로 바닥 (남쪽 성벽 사이)
		for (let y = 600; y < 656; y++) for (let x = GATE_L; x < GATE_R; x++) set(x, y, 'u');
		// 2. 판석 길 (성 문 아래 → 성문 밖까지)
		for (let y = PATH_TOP; y < 672; y++) for (let x = PATH_L; x < PATH_L + PATH_W; x++) {
			const row = (y - PATH_TOP) >> 3;
			const sx = (x - PATH_L + (row % 2) * 8) % 16;
			set(x, y, ((y - PATH_TOP) % 8 === 7 || sx === 15) ? 'D' : 'M');
		}
		// 3. 성벽 윗면 (비스듬한 성벽: 흉벽 8 → 판석 통로 20 → 안쪽 가장자리 4, 둘레 테두리)
		const top = Array.from({ length: OH }, () => new Uint8Array(OW));
		for (let y = OUT_Y; y < OUT_Y + OH; y++) for (let x = OUT_X; x < OUT_X + OW; x++) {
			const px = x + 0.5, py = y + 0.5;
			for (const s of segInfo) {
				const rx = px - s.a[0], ry = py - s.a[1];
				const u = rx * s.dir[0] + ry * s.dir[1];
				const lo = s.gateEnd === 'a' ? 0 : -12, hi = s.gateEnd === 'b' ? s.len : s.len + 12;
				if (u < lo || u > hi) continue;
				const d = rx * s.n[0] + ry * s.n[1];
				if (Math.abs(d) > HALF) continue;
				const v = HALF - d; // 0 = 바깥 가장자리, 32 = 안쪽 가장자리
				const uu = Math.floor(u), vv = Math.floor(v);
				let ch, k;
				if (v < 1 || v >= 31 || (s.gateEnd === 'a' && u < 1) || (s.gateEnd === 'b' && u > s.len - 1)) { ch = 'O'; k = 1; }
				else if (vv < 8) {
					k = 1;
					const m = ((uu % 16) + 16) % 16;
					if (vv === 7 || m === 0 || m === 10) ch = 'O';
					else if (m < 10) ch = vv < 3 ? 'L' : 'K';
					else ch = vv < 4 ? 'E' : 'D';
				} else if (vv < 28) {
					k = 2;
					const w = vv - 8, row = Math.floor(w / 10);
					const su = uu + row * 8;
					const col = Math.floor(su / 16);
					if (w % 10 === 0 || ((su % 16) + 16) % 16 === 0) ch = 'N';
					else ch = ['M', 'K', 'M', 'M'][hash(col, row, s.i) % 4];
				} else { k = 3; ch = vv < 29 ? 'N' : 'D'; }
				const ix = x - OUT_X, iy = y - OUT_Y;
				c[iy][ix] = ch; kind[iy][ix] = k; top[iy][ix] = 1;
				break;
			}
		}
		// 4. 성벽 앞면: 윗면 아래로 10px 보이는 벽돌 면 (바깥쪽이 아래인 성벽은 바깥 면, 위쪽 성벽은 안뜰 쪽 면)
		for (let iy = 0; iy < OH; iy++) for (let ix = 0; ix < OW; ix++) {
			if (top[iy][ix]) continue;
			let k = 0;
			for (let t = 1; t <= FACE; t++) if (iy - t >= 0 && top[iy - t][ix]) { k = t; break; }
			if (!k) continue;
			let ch;
			if (k === FACE) ch = 'O';
			else if (k % 4 === 0) ch = 'E';
			else ch = ((ix + (Math.floor(k / 4) % 2) * 4) % 8 === 0) ? 'E' : 'D';
			c[iy][ix] = ch; kind[iy][ix] = 4;
		}
		// 5. 낡은 성채: 금, 떨어져 나간 돌, 이끼, 무너져 낮아진 흉벽, 통로의 돌 부스러기
		if (ruined) {
			let rs = 1234;
			const rnd = () => { rs = (rs * 1103515245 + 12345) >>> 0; return (rs >>> 8) / 16777216; };
			const stone = (ch) => ch === 'L' || ch === 'K' || ch === 'M' || ch === 'N';
			const wallPx = [];
			for (let iy = 0; iy < OH; iy++) for (let ix = 0; ix < OW; ix++) if (kind[iy][ix]) wallPx.push([ix, iy]);
			const pick = () => wallPx[Math.floor(rnd() * wallPx.length)];
			for (let n = 0; n < 70; n++) { // 금
				let [ix, iy] = pick();
				const dir = rnd() < 0.5 ? -1 : 1;
				for (let i = 0; i < 6 + Math.floor(rnd() * 6); i++) {
					if (iy >= OH || ix < 0 || ix >= OW || !kind[iy][ix]) break;
					if (stone(c[iy][ix])) c[iy][ix] = 'O';
					if (rnd() < 0.6) iy++; else ix += dir;
				}
			}
			for (let n = 0; n < 90; n++) { // 떨어져 나간 돌
				const [ix, iy] = pick();
				for (let dx = 0; dx < 3; dx++) {
					if (iy + 1 < OH && ix + dx < OW && stone(c[iy][ix + dx])) c[iy][ix + dx] = 'O';
					if (iy + 1 < OH && ix + dx < OW && stone(c[iy + 1][ix + dx])) c[iy + 1][ix + dx] = 'E';
				}
			}
			for (let iy = 1; iy < OH - 1; iy++) for (let ix = 1; ix < OW - 1; ix++) { // 이끼
				const ch = c[iy][ix];
				if (!kind[iy][ix] || !(stone(ch) || ch === 'D' || ch === 'E')) continue;
				const near = c[iy + 1][ix] === 'O' || c[iy][ix - 1] === 'O' || c[iy][ix + 1] === 'O';
				if (near && rnd() < 0.12) c[iy][ix] = 'G';
			}
			// 무너져 낮아진 흉벽 (그늘진 돌 부스러기) 여섯 곳
			for (let n = 0; n < 6; n++) {
				const s = segInfo[Math.floor(rnd() * segInfo.length)];
				const u0 = 20 + rnd() * Math.max(1, s.len - 40);
				for (let y = OUT_Y; y < OUT_Y + OH; y++) for (let x = OUT_X; x < OUT_X + OW; x++) {
					const rx = x + 0.5 - s.a[0], ry = y + 0.5 - s.a[1];
					const u = rx * s.dir[0] + ry * s.dir[1], d = rx * s.n[0] + ry * s.n[1];
					const v = HALF - d;
					if (Math.abs(u - u0) > 7 + 2 * Math.sin(v) || v < 0.5 || v > 10) continue;
					const ix = x - OUT_X, iy = y - OUT_Y;
					if (kind[iy][ix] !== 1 && kind[iy][ix] !== 2) continue;
					c[iy][ix] = (Math.abs(u - u0) > 6 || v > 9) ? 'O' : ((x + y) % 5 === 0 ? 'D' : 'E');
				}
			}
			for (let n = 0; n < 140; n++) { // 통로 돌 부스러기
				const [ix, iy] = pick();
				if (kind[iy][ix] !== 2 || ix + 2 >= OW || iy + 1 >= OH) continue;
				const pw = 1 + Math.floor(rnd() * 2);
				for (let dx = 0; dx < pw; dx++) { c[iy][ix + dx] = 'K'; c[iy + 1][ix + dx] = 'O'; }
				c[iy][ix + pw] = 'O';
			}
		}
		// 6. 탑 (꼭짓점 넷, 성문 탑 둘): 성채 타일 그림에서 복사 (낡은 성채는 낡은 탑)
		const blit = (sx, sy, w, h, dx, dy) => {
			for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const ch = img[sy + y][sx + x]; if (ch !== '.') set(dx + x, dy + y, ch); }
		};
		const tower = ruined ? [304, 344] : [0, 92], gate = ruined ? [352, 344] : [128, 92];
		for (const [tx, ty] of TOWERS) blit(tower[0], tower[1], 48, 58, tx, ty);
		for (const [tx, ty] of GATE_TOWERS) blit(gate[0], gate[1], 28, 40, tx, ty);
		return c;
	}
	for (const [name, ruined] of [['outline.png', false], ['outline_ruined.png', true]]) {
		const c = buildOutline(ruined);
		// 육각형 성벽: 최후의 성채는 낡음 없이, 낡은 성채는 두 번 (2026-12-07 사용자 요청)
		if (ruined) { weather(c, 0, 0, OW, OH, 21, 1); weather(c, 0, 0, OW, OH, 31, 1); }
		const file = path.join(path.dirname(OUT), name);
		writePng(file, OW, OH, (x, y) => PALETTE[c[y][x]]);
		console.log('fortress outline ->', file);
		if (preview) {
			const S = 2;
			writePng(preview.replace(/\.png$/, '_' + name), OW * S, OH * S, (x, y) => {
				const col = PALETTE[c[Math.floor(y / S)][Math.floor(x / S)]];
				return col[3] ? col : [255, 0, 255, 255];
			});
		}
	}
}
