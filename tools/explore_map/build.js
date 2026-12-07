// 탐색 맵의 지형 그림(data/explore/prologue_terrain.png)을 처음 한 번 만드는 도구.
// 한 칸 = 1px, 색마다 지형 종류다 (색표는 scripts/explore_map_data.gd의 TERRAIN_COLORS와 같아야 한다).
// 만든 뒤에는 그림판 같은 도구로 칸을 칠해 고쳐도 된다. 다시 돌리면 고친 것은 덮어쓴다.
//
//   node tools/explore_map/build.js [미리보기.png]
//
// 미리보기를 주면 전체 맵을 3배로 키우고 성채·근원지·길 같은 위치를 표시한 그림도 만든다.
// 맵 위의 위치(성채, 영웅, 근원지, 숨은 무리, 후퇴 길)는 data/explore/prologue_map.tres에서 읽어
// 그 둘레는 지나갈 수 있게 비워 둔다.
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const ROOT = path.resolve(__dirname, '..', '..');
const MAP_FILE = path.join(ROOT, 'data/explore/prologue_map.tres');
const OUT_FILE = path.join(ROOT, 'data/explore/prologue_terrain.png');

// --- 지형 종류와 색 (explore_map_data.gd와 같다) ---
const T = {
	GROUND: 0, FOREST: 1, LAKE: 2, ROCK: 3, CAVE: 4, ROAD: 5, PAVED: 6, RUIN: 7, WALL_RUIN: 8,
	SCORCHED: 9, DEBRIS: 10, SAND: 11, DUNE: 12, RED_RIVER: 13, BRIDGE: 14, MAGIC: 15, TRAIL: 16,
};
const COLORS = [
	[106, 158, 74], [46, 107, 46], [58, 111, 176], [122, 122, 122], [42, 42, 42], [160, 124, 76],
	[176, 170, 154], [110, 90, 72], [154, 154, 166], [64, 56, 48], [140, 108, 92], [224, 200, 144],
	[200, 168, 104], [160, 30, 30], [192, 128, 64], [122, 42, 160], [200, 150, 110],
];
const BLOCKED = new Set([T.LAKE, T.ROCK, T.CAVE, T.RUIN, T.WALL_RUIN, T.RED_RIVER, T.MAGIC]);

// --- 맵 데이터 읽기 ---
const tres = fs.readFileSync(MAP_FILE, 'utf8');
const num = (key) => +new RegExp(`^${key} = (\\d+)`, 'm').exec(tres)[1];
const vec = (text) => [...text.matchAll(/Vector2i\((\d+), (\d+)\)/g)].map((m) => [+m[1], +m[2]]);
const line = (key) => new RegExp(`^${key} = (.*)$`, 'm').exec(tres)[1];
const W = num('width');
const H = num('height');
const REGION = 150; // 지역 하나의 높이 (헬그림 0~149, 잃어버린 수도 150~299, 메르카나의 숲 300~449)
const firstWall = vec(line('first_wall'))[0];
const lastWall = vec(line('last_wall'))[0];
const tutorialStart = vec(line('tutorial_start'))[0];
const waypoints = vec(line('retreat_waypoints'));
const entityCells = [...tres.matchAll(/^cell = Vector2i\((\d+), (\d+)\)/mg)].map((m) => [+m[1], +m[2]]);
const itemCells = vec(line('placed_item_cells'));
const encounterRects = [...tres.matchAll(/^area = Rect2i\((\d+), (\d+), (\d+), (\d+)\)/mg)].map((m) => m.slice(1).map(Number));
const waterRects = [...line('water').matchAll(/Rect2i\((\d+), (\d+), (\d+), (\d+)\)/g)].map((m) => m.slice(1).map(Number));

// --- 도우미 ---
const grid = new Uint8Array(W * H).fill(T.GROUND);
const keep = new Uint8Array(W * H); // 1이면 지나갈 수 있게 비워 둘 칸
const inside = (x, y) => x >= 0 && y >= 0 && x < W && y < H;
const get = (x, y) => (inside(x, y) ? grid[y * W + x] : -1);
const set = (x, y, t) => { if (inside(x, y)) grid[y * W + x] = t; };
const fillRect = (x0, y0, w, h, t) => { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) set(x, y, t); };
const keepRect = (x0, y0, w, h) => { for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) if (inside(x, y)) keep[y * W + x] = 1; };

let seed = 20261206;
const rand = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296; };
const hash = (x, y, s) => {
	let h = (x * 374761393 + y * 668265263 + s * 2147483647) >>> 0;
	h = Math.imul(h ^ (h >>> 13), 1274126177) >>> 0;
	return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};
const smooth = (t) => t * t * (3 - 2 * t);
const valueNoise = (x, y, s) => {
	const x0 = Math.floor(x), y0 = Math.floor(y);
	const fx = smooth(x - x0), fy = smooth(y - y0);
	const a = hash(x0, y0, s), b = hash(x0 + 1, y0, s), c = hash(x0, y0 + 1, s), d = hash(x0 + 1, y0 + 1, s);
	return (a + (b - a) * fx) + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy;
};
const noise = (x, y, scale, s) => 0.6 * valueNoise(x / scale, y / scale, s) + 0.3 * valueNoise(x / scale * 2, y / scale * 2, s + 1)
	+ 0.1 * valueNoise(x / scale * 4, y / scale * 4, s + 2);
// 가장자리가 울퉁불퉁한 타원 덩어리
const blob = (cx, cy, rx, ry, t, s, rough = 0.35) => {
	for (let y = Math.floor(cy - ry * 1.5); y <= cy + ry * 1.5; y++) {
		for (let x = Math.floor(cx - rx * 1.5); x <= cx + rx * 1.5; x++) {
			const d = Math.hypot((x - cx) / rx, (y - cy) / ry);
			if (d < 1 - rough + rough * 2 * noise(x, y, 6, s)) set(x, y, t);
		}
	}
};

// --- 지나갈 수 있게 비워 둘 곳 ---
function retreatPath() {
	const cells = [];
	let [x, y] = waypoints[0];
	cells.push([x, y]);
	for (const [gx, gy] of waypoints.slice(1)) {
		while (x !== gx || y !== gy) {
			if (x !== gx) x += Math.sign(gx - x); else y += Math.sign(gy - y);
			cells.push([x, y]);
		}
	}
	return cells;
}
const road = retreatPath();
for (const [x, y] of road) keepRect(x - 1, y - 1, 3, 3);
for (const [x, y] of entityCells) keepRect(x - 2, y - 2, 5, 5);
for (const [x, y] of itemCells) keepRect(x - 1, y - 1, 3, 3);
for (const [x, y, w, h] of encounterRects) keepRect(x, y, w, h);
// 성채(디펜스 장소)는 왼쪽 사다리 아래 칸에서 오른쪽 약 13칸, 위 약 6칸을 차지한다. 둘레까지 비운다.
keepRect(firstWall[0] - 3, firstWall[1] - 8, 19, 12);
keepRect(lastWall[0] - 6, lastWall[1] - 9, 26, H - lastWall[1] + 9);
// 튜토리얼: 시작 칸 ~ 멀린 ~ 첫 성채 사이
keepRect(Math.min(firstWall[0], tutorialStart[0]) - 3, tutorialStart[1] - 6, 26, firstWall[1] - tutorialStart[1] + 8);

// 지역 경계: 150줄마다, 가로로 가며 위로 0~10칸 구불구불하다 (explore_map_data.gd의 region_wobble과 같다).
const wobble = (x) => 5 + Math.floor(3 * Math.sin(x * 0.13) + 2 * Math.sin(x * 0.31 + 1) + 0.5);
const regionOf = (x, y) => Math.max(0, Math.min(2, Math.floor((y + wobble(x)) / REGION)));
const forEachIn = (region, fn) => { for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (regionOf(x, y) === region) fn(x, y); };
const F0 = REGION * 2;
const C0 = REGION;
// 한 칸 너비 선을 a에서 b까지 (가로 먼저, 조금씩 흔들리며) 긋는다.
function trail(ax, ay, bx, by, fn, wiggle = 0, s = 0) {
	let x = ax, y = ay;
	fn(x, y);
	while (x !== bx || y !== by) {
		const goX = x !== bx && (y === by || hash(x, y, s) < 0.5 + wiggle * (Math.abs(bx - x) > Math.abs(by - y) ? 0.3 : -0.3));
		if (goX) x += Math.sign(bx - x); else y += Math.sign(by - y);
		fn(x, y);
	}
}
const distToRoad = new Float32Array(W * H).fill(999);
for (const [x, y] of road) for (let dy = -6; dy <= 6; dy++) for (let dx = -6; dx <= 6; dx++) {
	if (inside(x + dx, y + dy)) distToRoad[(y + dy) * W + x + dx] = Math.min(distToRoad[(y + dy) * W + x + dx], Math.hypot(dx, dy));
}

// ===================== 메르카나의 숲 (아래 지역) =====================
// 빽빽한 숲이 기본이고, 보급로와 성채 둘레, 호숫가, 숲 속 빈터는 트여 있다.
forEachIn(2, (x, y) => {
	const deep = noise(x, y, 16, 11);
	const glade = noise(x, y, 9, 12) > 0.72; // 숲 속 빈터
	const nearRoad = distToRoad[y * W + x] < 2.5;
	const edge = Math.min(1, (y + wobble(x) - F0) / 18); // 수도 쪽 가장자리는 성기다
	if (!glade && !nearRoad && deep < 0.25 + 0.45 * edge) set(x, y, T.FOREST);
	else if (!glade && hash(x, y, 13) < 0.12) set(x, y, T.FOREST); // 빈터에도 나무가 드문드문
});
// 호수 [임시]: 서쪽 큰 호수, 동쪽 호수, 성채 북쪽 못, 서남쪽 못. 호숫가 한 칸은 나무 없는 풀밭.
const lakes = [[42, 385, 20, 12, 21], [178, 410, 12, 7, 22], [140, 338, 6, 4, 23], [22, 432, 7, 5, 24], [60, 318, 5, 3, 25]];
for (const [cx, cy, rx, ry, s] of lakes) blob(cx, cy, rx, ry, T.LAKE, s);
for (let y = F0 - 10; y < H; y++) for (let x = 0; x < W; x++) {
	if (get(x, y) === T.FOREST && [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, -1], [1, -1], [-1, 1]].some(([dx, dy]) => get(x + dx, y + dy) === T.LAKE)) set(x, y, T.GROUND);
}
// 바위 언덕과 동굴 입구 [임시]: 동쪽 큰 바위 지대(동굴 셋), 서쪽·가운데 작은 언덕(동굴 하나씩)
function rockHill(cx, cy, rx, ry, s, caves) {
	blob(cx, cy, rx, ry, T.ROCK, s, 0.4);
	const edge = [];
	for (let y = Math.floor(cy - ry * 1.5); y < cy + ry * 1.5; y++) {
		for (let x = Math.floor(cx - rx * 1.5); x <= cx + rx * 1.5; x++) {
			// 동굴은 바위 아래쪽 면(아래 칸이 트인 곳)에 낸다.
			if (get(x, y) === T.ROCK && get(x, y - 1) === T.ROCK && !BLOCKED.has(get(x, y + 1))) edge.push([x, y]);
		}
	}
	const made = [];
	while (made.length < caves && edge.length) {
		const [x, y] = edge.splice(Math.floor(rand() * edge.length), 1)[0];
		if (made.some(([mx, my]) => Math.abs(mx - x) + Math.abs(my - y) < 6)) continue;
		set(x, y, T.CAVE);
		set(x, y + 1, T.GROUND);
		set(x - 1, y + 1, T.GROUND);
		set(x + 1, y + 1, T.GROUND);
		made.push([x, y]);
	}
}
rockHill(188, 345, 15, 10, 31, 3);
rockHill(24, 335, 9, 7, 32, 1);
rockHill(152, 382, 6, 4, 33, 1);
// 숲 곳곳의 바위 무더기 (두세 개씩 모여 있다)
for (let i = 0; i < 45; i++) {
	const x = Math.floor(rand() * W), y = F0 + 5 + Math.floor(rand() * (H - F0 - 10));
	blob(x, y, 1 + rand() * 1.5, 1 + rand(), T.ROCK, 100 + i, 0.5);
}

// ===================== 잃어버린 수도 (가운데 지역) =====================
// 버려진 들판(마른 풀, 성긴 마른 나무 숲) 위에 옛 도시 터, 옛 길, 무너진 마을, 전쟁 흔적이 있다.
forEachIn(1, (x, y) => {
	if (noise(x, y, 11, 41) < 0.2) set(x, y, T.FOREST);
	// 숲과 맞닿은 아래쪽은 숲이 이어 올라온다.
	const toForest = F0 - (y + wobble(x));
	if (toForest < 22 && noise(x, y, 16, 11) < 0.55 * (1 - toForest / 22)) set(x, y, T.FOREST);
});
// --- 옛 도시 [임시: 가운데 동쪽 155,222 둘레] ---
const city = { cx: 155, cy: 222, rx: 44, ry: 38 };
const cityR = (x, y) => {
	const a = Math.atan2((y - city.cy) / city.ry, (x - city.cx) / city.rx);
	return Math.hypot((x - city.cx) / city.rx, (y - city.cy) / city.ry) / (1 + 0.06 * Math.sin(a * 3 + 0.5) + 0.04 * Math.sin(a * 5));
};
const inCity = (x, y) => cityR(x, y) < 0.96;
// 북쪽(헬그림 쪽)일수록 많이 부서졌다: 0(남쪽) ~ 1(북쪽 끝)
const northness = (y) => Math.max(0, Math.min(1, (city.cy + city.ry - y) / (city.ry * 2)));
// 길: 동서·남북 큰길(세 칸), 흔들린 바둑판 골목
const isStreet = new Uint8Array(W * H);
for (let y = city.cy - city.ry - 2; y <= city.cy + city.ry + 2; y++) for (let x = city.cx - city.rx - 2; x <= city.cx + city.rx + 2; x++) {
	if (!inside(x, y) || !inCity(x, y)) continue;
	if (Math.abs(x - city.cx) <= 1 || Math.abs(y - city.cy) <= 1) isStreet[y * W + x] = 1;
}
for (let k = -5; k <= 5; k++) {
	const sx = city.cx + k * 9 + Math.floor(hash(k, 0, 91) * 3) - 1;
	const y0 = city.cy - city.ry + Math.floor(hash(k, 1, 91) * 12), y1 = city.cy + city.ry - Math.floor(hash(k, 2, 91) * 12);
	for (let y = y0; y <= y1; y++) if (inside(sx, y) && inCity(sx, y) && k !== 0) isStreet[y * W + sx] = 1;
	const sy = city.cy + k * 8 + Math.floor(hash(k, 3, 91) * 3) - 1;
	const x0 = city.cx - city.rx + Math.floor(hash(k, 4, 91) * 14), x1 = city.cx + city.rx - Math.floor(hash(k, 5, 91) * 14);
	for (let x = x0; x <= x1; x++) if (inside(x, sy) && inCity(x, sy) && k !== 0) isStreet[sy * W + x] = 1;
}
for (let y = city.cy - city.ry - 3; y <= city.cy + city.ry + 3; y++) for (let x = city.cx - city.rx - 3; x <= city.cx + city.rx + 3; x++) {
	if (!inside(x, y) || !inCity(x, y)) continue;
	const n = northness(y);
	if (isStreet[y * W + x]) {
		// 큰길도 북쪽은 군데군데 부서졌다.
		set(x, y, hash(x, y, 92) < 0.25 * n ? T.DEBRIS : T.PAVED);
		continue;
	}
	// 골목 사이: 빈 땅(풀이 자랐다), 불탄 땅, 부서진 무기 (북쪽일수록 불탄 땅이 많다)
	const r = noise(x, y, 5, 93);
	set(x, y, r < 0.22 + 0.33 * n ? T.SCORCHED : r < 0.3 + 0.22 * n ? T.DEBRIS : T.GROUND);
}
// 건물: 골목으로 나뉜 칸마다 크기가 다른 무너진 집 한두 채 (남쪽은 덜 무너져 크다)
for (let by = city.cy - city.ry; by <= city.cy + city.ry; by += 3) for (let bx = city.cx - city.rx; bx <= city.cx + city.rx; bx += 3) {
	if (hash(bx, by, 94) > 0.85) continue;
	const w = 2 + Math.floor(hash(bx, by, 95) * 3), h = 2 + Math.floor(hash(bx, by, 96) * 2);
	let ok = true;
	for (let y = by - 1; y <= by + h && ok; y++) for (let x = bx - 1; x <= bx + w && ok; x++) {
		// 건물 칸에 길이 없고, 다른 건물과는 한 칸 띄운다 (길에는 바로 붙어도 된다).
		const edge = y < by || y >= by + h || x < bx || x >= bx + w;
		if (!inside(x, y) || !inCity(x, y) || get(x, y) === T.RUIN || (!edge && isStreet[y * W + x])) ok = false;
	}
	if (!ok) continue;
	const n = northness(by);
	for (let y = by; y < by + h; y++) for (let x = bx; x < bx + w; x++) set(x, y, hash(x, y, 97) < 0.35 * n ? T.DEBRIS : T.RUIN);
}
// 가운데: 큰 건물 터와 광장 [임시]
fillRect(city.cx - 10, city.cy - 8, 21, 17, T.PAVED);
fillRect(city.cx - 6, city.cy - 6, 13, 8, T.RUIN);
fillRect(city.cx - 1, city.cy + 1, 3, 1, T.PAVED);
for (const [dx, dy] of [[-9, -7], [9, -7], [-9, 7], [9, 7]]) set(city.cx + dx, city.cy + dy, T.RUIN); // 광장 네 귀의 무너진 기둥
// 성벽: 둘레 두 칸, 동서남북 문 자리, 군데군데 틈, 북쪽에 크게 무너진 곳 (몬스터가 들이닥친 곳 [임시])
for (let y = city.cy - city.ry - 4; y <= city.cy + city.ry + 4; y++) for (let x = city.cx - city.rx - 4; x <= city.cx + city.rx + 4; x++) {
	if (!inside(x, y)) continue;
	const r = cityR(x, y);
	if (r < 0.96 || r > 1.03) continue;
	const gate = Math.abs(x - city.cx) <= 2 || Math.abs(y - city.cy) <= 2;
	const breach = y < city.cy && Math.abs(x - (city.cx + 14)) <= 7; // 북쪽 큰 틈
	if (gate) set(x, y, T.PAVED);
	else if (breach) set(x, y, hash(x, y, 98) < 0.5 ? T.DEBRIS : T.SCORCHED);
	else if (noise(x, y, 4, 53) < 0.22) set(x, y, T.DEBRIS);
	else set(x, y, T.WALL_RUIN);
}
const gates = { n: [city.cx, Math.floor(city.cy - city.ry * 1.03) - 1], s: [city.cx, Math.ceil(city.cy + city.ry * 1.03) + 1],
	w: [Math.floor(city.cx - city.rx * 1.03) - 1, city.cy], e: [Math.ceil(city.cx + city.rx * 1.03) + 1, city.cy] };
// --- 옛 길 [임시]: 서문 → 보급로, 남문 → 보급로(숲 쪽), 북문 → 붉은 강 가운데 다리, 동문 → 동쪽 ---
const oldRoad = (x, y) => {
	if (!inside(x, y) || inCity(x, y)) return;
	set(x, y, hash(x, y, 99) < 0.15 ? T.DEBRIS : T.PAVED);
};
const riverTop = (x) => REGION - wobble(x) - 3; // 붉은 강 윗줄 (헬그림 맨 아래 세 줄)
trail(gates.w[0], gates.w[1], 79, gates.w[1], oldRoad);
trail(gates.s[0], gates.s[1], 88, 292, oldRoad, 0.4, 1);
trail(gates.n[0], gates.n[1], 111, riverTop(111) + 3, oldRoad, 0.4, 2);
trail(gates.e[0], gates.e[1], W - 1, gates.e[1] + 6, oldRoad, 0.6, 3);
// --- 무너진 마을 [임시]: 옛 길가와 서쪽 들판에 무너진 집 몇 채씩 ---
const villages = [[128, 170, 6], [120, 287, 5], [205, 236, 4], [30, 205, 7], [38, 262, 5], [100, 248, 4]];
for (const [vx, vy, count] of villages) {
	for (let i = 0; i < count; i++) {
		const x = vx + Math.floor((rand() - 0.5) * 16), y = vy + Math.floor((rand() - 0.5) * 10);
		const w = 2 + Math.floor(rand() * 2), h = 2;
		fillRect(x - 1, y - 1, w + 2, h + 2, T.GROUND);
		fillRect(x, y, w, h, T.RUIN);
		if (rand() < 0.5) set(x + w, y + h - 1, T.DEBRIS);
	}
	for (let i = 0; i < count * 3; i++) {
		const x = vx + Math.floor((rand() - 0.5) * 18), y = vy + Math.floor((rand() - 0.5) * 12);
		if (get(x, y) !== T.RUIN) set(x, y, rand() < 0.5 ? T.SCORCHED : T.DEBRIS);
	}
}
// --- 전쟁 흔적: 북쪽(붉은 강 쪽) 들판에 가장 많고, 도시 둘레와 튜토리얼 성채 둘레에도 있다 ---
forEachIn(1, (x, y) => {
	if (get(x, y) !== T.GROUND && get(x, y) !== T.FOREST) return;
	const toRiver = (y + wobble(x)) - REGION; // 0이 수도 북쪽 끝
	const byCity = Math.max(0, 1.25 - cityR(x, y)); // 성벽 바로 밖일수록 크다
	const byWall = Math.max(0, 1 - Math.hypot(x - firstWall[0] - 6, y - firstWall[1]) / 30);
	const war = Math.max(Math.max(0, 1 - toRiver / 45), byCity * 1.6, byWall * 0.8);
	const n = noise(x, y, 6, 61);
	if (n > 0.78 - 0.22 * war) set(x, y, T.SCORCHED);
	else if (hash(x, y, 62) < 0.1 * war) set(x, y, T.DEBRIS);
});
// 수도 들판의 바위
forEachIn(1, (x, y) => { if (get(x, y) === T.GROUND && hash(x, y, 63) < 0.003) set(x, y, T.ROCK); });

// ===================== 헬그림 (위 지역) =====================
// 북쪽은 사막, 붉은 강 쪽은 메마른 붉은 땅. 붉은 바위 능선이 동서로 뻗고, 검은 돌길이 다리에서 마법 건물 무리로 이어진다.
forEachIn(0, (x, y) => {
	const dry = Math.max(0, 1 - (REGION - wobble(x) - y) / 40); // 강에 가까울수록 1
	set(x, y, noise(x, y, 18, 71) < 0.3 + 0.55 * dry ? T.GROUND : T.SAND);
	if (get(x, y) === T.SAND && noise(x * 0.6, y * 1.6, 5, 72) > 0.64) set(x, y, T.DUNE); // 동서로 길쭉한 모래 언덕
	if (noise(x * 0.45, y * 1.4, 7, 73) > 0.72) set(x, y, T.ROCK); // 동서로 뻗은 붉은 바위 능선
});
// 붉은 바위 언덕 [임시]
for (const [cx, cy, rx, ry, s] of [[30, 40, 10, 6, 74], [190, 30, 9, 7, 75], [60, 105, 7, 5, 76], [175, 95, 8, 5, 77]]) blob(cx, cy, rx, ry, T.ROCK, s, 0.4);
// 붉은 강: 수도와의 경계(헬그림 맨 아래 세 줄)를 동서로 흐르고, 북쪽에서 한 줄기가 흘러든다 [임시]
// 옆 칸과 높이가 달라도 끊기지 않게 두 칸 사이를 이어서 채운다.
for (let x = 0; x < W; x++) {
	const a = riverTop(x), b = riverTop(Math.min(W - 1, x + 1));
	for (let y = Math.min(a, b); y <= Math.max(a, b) + 2; y++) set(x, y, T.RED_RIVER);
}
const branchX = (y) => Math.round(150 + 7 * Math.sin(y / 13) + 2 * Math.sin(y / 5));
for (let y = 12; y < riverTop(150) + 1; y++) for (let d = 0; d < 2; d++) set(branchX(y) + d, y, T.RED_RIVER);
// 마법 건물 무리와 검은 돌 광장 [임시: 북쪽 가운데 105,30 둘레]
const hub = { cx: 105, cy: 30 };
blob(hub.cx, hub.cy, 24, 14, T.PAVED, 78, 0.2);
const hubBuildings = [[-4, -5, 9, 7], [-18, -10, 5, 4], [-9, -12, 4, 4], [6, -12, 4, 4], [14, -10, 5, 4],
	[-20, 0, 4, 5], [17, 0, 4, 5], [-14, 8, 5, 3], [10, 8, 5, 3]];
for (const [dx, dy, w, h] of hubBuildings) fillRect(hub.cx + dx, hub.cy + dy, w, h, T.MAGIC);
// 검은 돌길: 세 다리에서 광장으로 (북쪽 줄기를 건너는 곳은 다리)
const darkRoad = (x, y) => {
	if (!inside(x, y)) return;
	const t = get(x, y);
	if (t === T.RED_RIVER) set(x, y, T.BRIDGE);
	else if (t !== T.MAGIC) set(x, y, T.PAVED);
};
const bridgesX = [40, 110, 185];
for (const bx of bridgesX) {
	trail(bx, riverTop(bx) - 1, hub.cx + Math.sign(bx - hub.cx) * 6, hub.cy + 13, darkRoad, 0.3, bx);
}
// 경계의 다리 셋 (두 칸 너비)
for (const bx of bridgesX) for (let x = bx; x < bx + 2; x++) for (let y = riverTop(x) - 1; y <= riverTop(x) + 3; y++) {
	set(x, y, get(x, y) === T.RED_RIVER ? T.BRIDGE : (regionOf(x, y) === 0 ? T.PAVED : T.GROUND));
}
// 북쪽 줄기의 다리 둘
for (const by of [48, 100]) for (let x = branchX(by) - 1; x <= branchX(by) + 2; x++) for (let y = by; y < by + 2; y++) {
	set(x, y, get(x, y) === T.RED_RIVER ? T.BRIDGE : T.SAND);
}
// 마법 탑: 검은 돌길 가와 사막 곳곳 [임시]
const towers = [[62, 95], [86, 70], [128, 80], [160, 60], [40, 20], [200, 70], [18, 85], [140, 15], [70, 45], [196, 120]];
for (const [x, y] of towers) {
	fillRect(x - 1, y - 1, 4, 4, T.PAVED);
	fillRect(x, y, 2, 2, T.MAGIC);
}
// 광장 둘레의 불탄 땅
forEachIn(0, (x, y) => {
	if ((get(x, y) === T.SAND || get(x, y) === T.GROUND) && Math.hypot(x - hub.cx, (y - hub.cy) * 1.5) < 36 && noise(x, y, 4, 81) > 0.66) set(x, y, T.SCORCHED);
});

// ===================== 보급로와 비워 둘 곳 =====================
for (let i = 0; i < W * H; i++) {
	if (keep[i] && BLOCKED.has(grid[i])) grid[i] = T.GROUND;
}
// 성채 앞 들판과 긴 육각형 성채 자리: 디펜스 화면의 들판(나무 없음)과 같게 트인 땅으로 둔다 (탐색 맵은 성채 그림만 그리고 들판은 맵 칸이 보인다).
// 디펜스 화면 좌표(Battlefield: 사다리 x 52, 영웅 발 246, 들판 88~248, 너비 -8~648)를 place_scale배로 줄여 칸으로 바꾼다.
// 성채는 바깥 둘레(탑 바깥 끝을 잇는 육각형, scripts/fortress_art.gd의 WALL_SEGMENTS·OUTLINE_TOWERS를 감싼다) 안의 칸만 비운다.
{
	const scale = +/^place_scale = ([0-9.]+)/m.exec(tres)[1];
	const CELL = 32;
	const HULL = [[-8, 236], [-104, 440], [20, 672], [620, 672], [744, 440], [648, 236]];
	const inHull = (x, y) => {
		let c = false;
		for (let i = 0, j = HULL.length - 1; i < HULL.length; j = i++) {
			const [xi, yi] = HULL[i], [xj, yj] = HULL[j];
			if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c;
		}
		return c;
	};
	for (const wall of [firstWall, lastWall]) {
		const ox = wall[0] * CELL + CELL / 2 - 52 * scale;
		const oy = wall[1] * CELL + CELL / 2 - 246 * scale;
		for (let y = 0; y < H; y++) {
			const cy = y * CELL + CELL / 2;
			for (let x = 0; x < W; x++) {
				const cx = x * CELL + CELL / 2;
				const lx = (cx - ox) / scale, ly = (cy - oy) / scale;
				if ((ly >= 88 && ly <= 248 && lx >= -8 && lx <= 648) || inHull(lx, ly)) set(x, y, T.GROUND);
			}
		}
	}
}
// 후퇴 길 = 옛 보급로 (튜토리얼 성채 ~ 최후의 성채)
for (const [x, y] of road) set(x, y, T.ROAD);
// 강 칸 범위(튜토리얼 시작 칸 둘레)는 땅으로 둔다 (맵 데이터의 water가 강으로 그린다).
for (const [x0, y0, w, h] of waterRects) fillRect(x0, y0, w, h, T.GROUND);

// ===================== 갈 수 없는 빈 곳 메우기 =====================
// 최후의 성채에서 걸어서 닿지 않는 지나갈 수 있는 칸은 바위(헬그림은 붉은 바위)로 채운다.
const reach = new Uint8Array(W * H);
const blockedAt = (x, y) => BLOCKED.has(get(x, y)) || waterRects.some(([rx, ry, rw, rh]) => x >= rx && y >= ry && x < rx + rw && y < ry + rh);
const queue = [[lastWall[0], lastWall[1]]];
reach[lastWall[1] * W + lastWall[0]] = 1;
while (queue.length) {
	const [x, y] = queue.pop();
	for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
		const nx = x + dx, ny = y + dy;
		if (!inside(nx, ny) || reach[ny * W + nx] || blockedAt(nx, ny)) continue;
		reach[ny * W + nx] = 1;
		queue.push([nx, ny]);
	}
}
let filled = 0;
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
	if (!reach[y * W + x] && !blockedAt(x, y)) { set(x, y, T.ROCK); filled++; }
}
// 붉은 강은 다리로만 건넌다: 다리를 막고도 헬그림 광장에 닿으면 강이 끊긴 곳이 있다.
{
	const seen = new Uint8Array(W * H);
	const q = [[lastWall[0], lastWall[1]]];
	seen[lastWall[1] * W + lastWall[0]] = 1;
	while (q.length) {
		const [x, y] = q.pop();
		for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
			const nx = x + dx, ny = y + dy;
			if (!inside(nx, ny) || seen[ny * W + nx] || blockedAt(nx, ny) || get(nx, ny) === T.BRIDGE) continue;
			seen[ny * W + nx] = 1;
			q.push([nx, ny]);
		}
	}
	if (seen[(hub.cy + 12) * W + hub.cx]) throw new Error('붉은 강이 끊겨 다리 없이 헬그림에 갈 수 있습니다');
}
const must = { '튜토리얼 시작': tutorialStart, '첫 성채': firstWall, '헬그림 마법 건물 광장': [hub.cx, hub.cy + 12] };
for (const [name, [x, y]] of Object.entries(must)) {
	if (!reach[y * W + x]) throw new Error(`${name} (${x}, ${y})에 걸어서 닿지 않습니다`);
}

// ===================== PNG 쓰기 =====================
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
	const raw = Buffer.alloc((w * 3 + 1) * h);
	for (let y = 0; y < h; y++) {
		raw[y * (w * 3 + 1)] = 0;
		for (let x = 0; x < w; x++) {
			const [r, g, b] = pixel(x, y);
			const o = y * (w * 3 + 1) + 1 + x * 3;
			raw[o] = r; raw[o + 1] = g; raw[o + 2] = b;
		}
	}
	const ihdr = Buffer.alloc(13);
	ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 2;
	fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr),
		chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]));
}
writePng(OUT_FILE, W, H, (x, y) => COLORS[grid[y * W + x]]);

const counts = {};
for (const t of grid) counts[t] = (counts[t] || 0) + 1;
console.log(`지형 그림: ${path.relative(ROOT, OUT_FILE)} (${W}x${H}), 닿지 않아 메운 칸 ${filled}`);
console.log(Object.entries(T).map(([k, v]) => `${k} ${counts[v] || 0}`).join(', '));

// ===================== 미리보기 (전체 맵 3배 + 표시) =====================
const preview = process.argv[2];
if (preview) {
	const S = 3;
	// 지역마다 땅 색 (게임 그림과 비슷하게)
	const groundColor = (x, y) => [[138, 90, 68], [141, 154, 92], [79, 143, 62]][regionOf(x, y)];
	const look = {
		[T.GROUND]: null, [T.FOREST]: [36, 84, 38], [T.LAKE]: [58, 111, 176], [T.ROCK]: null, [T.CAVE]: [14, 12, 16],
		[T.ROAD]: [156, 123, 79], [T.PAVED]: null, [T.RUIN]: [110, 100, 88], [T.WALL_RUIN]: [200, 200, 210],
		[T.SCORCHED]: [62, 56, 48], [T.DEBRIS]: [120, 96, 80], [T.SAND]: [217, 185, 121], [T.DUNE]: [184, 148, 90],
		[T.RED_RIVER]: [170, 30, 30], [T.BRIDGE]: [138, 96, 56], [T.MAGIC]: [170, 70, 220],
	};
	const marks = new Map();
	const mark = (x, y, color, r = 1) => { for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) marks.set((y + dy) * W + x + dx, color); };
	// 성채: 노란 네모 (13x6칸)
	for (const [wx, wy] of [firstWall, lastWall]) for (let y = wy - 5; y <= wy + 1; y++) for (let x = wx; x <= wx + 12; x++) {
		if (y === wy - 5 || y === wy + 1 || x === wx || x === wx + 12) marks.set(y * W + x, [255, 220, 40]);
	}
	for (const [x, y] of entityCells) mark(x, y, [255, 60, 200]); // 영웅·근원지·팻말: 분홍
	for (const [x, y, w, h] of encounterRects) for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) if (!marks.has(yy * W + xx)) marks.set(yy * W + xx, [255, 140, 60]);
	writePng(preview, W * S, H * S, (px, py) => {
		const x = Math.floor(px / S), y = Math.floor(py / S);
		if (y > 0 && regionOf(x, y) !== regionOf(x, y - 1) && py % S === 0) return [255, 255, 255]; // 지역 경계 줄
		if (marks.has(y * W + x)) return marks.get(y * W + x);
		if (waterRects.some(([rx, ry, rw, rh]) => x >= rx && y >= ry && x < rx + rw && y < ry + rh)) return [58, 111, 176];
		const t = grid[y * W + x];
		if (t === T.ROCK) return regionOf(x, y) === 0 ? [156, 74, 54] : [138, 138, 142];
		if (t === T.PAVED) return regionOf(x, y) === 0 ? [60, 50, 64] : [154, 149, 138];
		return look[t] || groundColor(x, y);
	});
	console.log(`미리보기: ${preview}`);
}
