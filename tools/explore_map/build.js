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
	SCORCHED: 9, DEBRIS: 10, SAND: 11, DUNE: 12, RED_RIVER: 13, BRIDGE: 14, MAGIC: 15,
};
const COLORS = [
	[106, 158, 74], [46, 107, 46], [58, 111, 176], [122, 122, 122], [42, 42, 42], [160, 124, 76],
	[176, 170, 154], [110, 90, 72], [154, 154, 166], [64, 56, 48], [140, 108, 92], [224, 200, 144],
	[200, 168, 104], [160, 30, 30], [192, 128, 64], [122, 42, 160],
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

// ===================== 메르카나의 숲 (300~449) =====================
const F0 = REGION * 2;
for (let y = F0; y < H; y++) {
	for (let x = 0; x < W; x++) {
		// 위(수도 쪽)로 갈수록 숲이 성겨진다.
		const fade = Math.min(1, (y - F0) / 25);
		if (noise(x, y, 14, 11) < 0.35 + 0.3 * fade) set(x, y, T.FOREST);
	}
}
// 호수: 서쪽 큰 호수, 동쪽 작은 호수, 성채 북쪽 못 [임시]
blob(42, 385, 20, 12, T.LAKE, 21);
blob(176, 410, 11, 7, T.LAKE, 22);
blob(140, 338, 6, 4, T.LAKE, 23);
blob(20, 430, 7, 5, T.LAKE, 24);
// 바위 언덕과 동굴: 동쪽 바위 지대, 서쪽 바위 지대 [임시]
function rockHill(cx, cy, rx, ry, s, caves) {
	blob(cx, cy, rx, ry, T.ROCK, s, 0.4);
	// 동굴 입구: 바위 덩어리 아래쪽 가장자리 (아래 칸이 지나갈 수 있는 바위 칸)
	const edge = [];
	for (let y = cy; y < cy + ry * 1.5; y++) {
		for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
			if (get(x, y) === T.ROCK && get(x, y + 1) !== T.ROCK && !BLOCKED.has(get(x, y + 1))) edge.push([x, y]);
		}
	}
	for (let i = 0; i < caves && edge.length; i++) {
		const [x, y] = edge.splice(Math.floor(rand() * edge.length), 1)[0];
		set(x, y, T.CAVE);
		set(x, y + 1, T.GROUND);
	}
}
rockHill(188, 345, 15, 10, 31, 2);
rockHill(24, 330, 9, 7, 32, 1);
rockHill(150, 380, 6, 4, 33, 1);
// 숲 곳곳의 바위
for (let y = F0; y < H; y++) for (let x = 0; x < W; x++) if (rand() < 0.006) set(x, y, T.ROCK);

// ===================== 잃어버린 수도 (150~299) =====================
const C0 = REGION;
for (let y = C0; y < F0; y++) {
	for (let x = 0; x < W; x++) {
		const n = noise(x, y, 12, 41);
		if (n < 0.22) set(x, y, T.FOREST); // 성긴 마른 나무
		// 숲에서 수도로 넘어가는 곳은 숲이 이어진다.
		if (y > F0 - 20 && noise(x, y, 14, 11) < 0.25 * (y - (F0 - 20)) / 20) set(x, y, T.FOREST);
	}
}
// 옛 수도: 무너진 성벽으로 둘러싸인 큰 도시 터 [임시: 위치 x 110~200, y 185~265]
const city = { cx: 155, cy: 225, rx: 45, ry: 40 };
for (let y = city.cy - city.ry; y <= city.cy + city.ry; y++) {
	for (let x = city.cx - city.rx; x <= city.cx + city.rx; x++) {
		const d = Math.hypot((x - city.cx) / city.rx, (y - city.cy) / city.ry);
		if (d > 1) continue;
		// 도시 안: 돌길 바둑판과 무너진 건물 덩어리
		const gx = (x - city.cx + 200) % 9, gy = (y - city.cy + 200) % 8;
		const main = Math.abs(x - city.cx) <= 1 || Math.abs(y - city.cy) <= 1;
		if (main || gx === 0 || gy === 0) set(x, y, T.PAVED);
		else if (hash(Math.floor((x - city.cx + 200) / 9), Math.floor((y - city.cy + 200) / 8), 51) < 0.72 && gx > 1 && gy > 1 && gx < 8 && gy < 7) set(x, y, T.RUIN);
		else set(x, y, hash(x, y, 52) < 0.5 ? T.DEBRIS : T.SCORCHED);
	}
}
// 가운데: 큰 건물 터와 광장 [임시]
fillRect(city.cx - 9, city.cy - 7, 19, 15, T.PAVED);
fillRect(city.cx - 5, city.cy - 5, 11, 7, T.RUIN);
fillRect(city.cx - 1, city.cy + 2, 3, 1, T.PAVED);
// 성벽: 타원 둘레, 군데군데 무너져 틈이 있고 동서남북에 문 자리
for (let a = 0; a < Math.PI * 2; a += 0.004) {
	const x = Math.round(city.cx + Math.cos(a) * city.rx), y = Math.round(city.cy + Math.sin(a) * city.ry);
	const gate = Math.abs(x - city.cx) <= 2 || Math.abs(y - city.cy) <= 2;
	if (gate) { set(x, y, T.PAVED); continue; }
	if (noise(x, y, 5, 53) < 0.3) { set(x, y, T.DEBRIS); continue; } // 무너진 틈
	set(x, y, T.WALL_RUIN);
	set(x + (x > city.cx ? 1 : 0), y + (y > city.cy ? 1 : 0), T.WALL_RUIN);
}
// 성 밖의 전쟁 흔적: 불탄 땅과 부서진 무기 (도시 남쪽·서쪽 들판에 많다)
for (let y = C0; y < F0; y++) {
	for (let x = 0; x < W; x++) {
		if (get(x, y) !== T.GROUND && get(x, y) !== T.FOREST) continue;
		const d = Math.hypot((x - city.cx) / (city.rx + 30), (y - city.cy) / (city.ry + 30));
		if (d > 1.2) continue;
		const n = noise(x, y, 7, 61);
		if (n > 0.66) set(x, y, T.SCORCHED);
		else if (n > 0.6 || hash(x, y, 62) < 0.03) set(x, y, T.DEBRIS);
	}
}
// 수도 바깥의 무너진 집들 [임시]
for (let i = 0; i < 40; i++) {
	const x = Math.floor(rand() * W), y = C0 + 5 + Math.floor(rand() * (REGION - 10));
	if (Math.hypot((x - city.cx) / city.rx, (y - city.cy) / city.ry) < 1.1) continue;
	fillRect(x, y, 2 + Math.floor(rand() * 3), 2 + Math.floor(rand() * 2), T.RUIN);
	set(x - 1, y + 2, T.DEBRIS);
}
// 수도 쪽 바위
for (let y = C0; y < F0; y++) for (let x = 0; x < W; x++) if (get(x, y) === T.GROUND && rand() < 0.003) set(x, y, T.ROCK);
// 도시 서문에서 보급로까지 옛 길 [임시]
for (let x = 70; x < city.cx - city.rx; x++) set(x, city.cy, T.PAVED);

// ===================== 헬그림 (0~149) =====================
for (let y = 0; y < C0; y++) {
	for (let x = 0; x < W; x++) {
		const n = noise(x, y, 16, 71);
		set(x, y, n < 0.55 ? T.SAND : T.GROUND); // 사막과 메마른 땅
		const ripple = noise(x, y, 6, 72);
		if (get(x, y) === T.SAND && ripple > 0.68) set(x, y, T.DUNE);
		if (noise(x, y, 9, 73) > 0.74) set(x, y, T.ROCK); // 붉은 바위 지대
	}
}
// 붉은 강: 수도와의 경계를 동서로 가로지르고, 북쪽에서 한 줄기가 흘러든다 [임시]
const riverY = (x) => Math.round(138 + 4 * Math.sin(x / 15) + 2 * Math.sin(x / 6));
for (let x = 0; x < W; x++) for (let d = 0; d < 3; d++) set(x, riverY(x) + d, T.RED_RIVER);
const branchX = (y) => Math.round(150 + 7 * Math.sin(y / 13) + 2 * Math.sin(y / 5));
for (let y = 10; y < riverY(150) + 1; y++) for (let d = 0; d < 2; d++) set(branchX(y) + d, y, T.RED_RIVER);
// 다리: 경계 강에 셋, 북쪽 줄기에 둘 [임시]
for (const bx of [40, 110, 185]) {
	for (let y = riverY(bx) - 1; y <= riverY(bx) + 3; y++) for (let x = bx; x < bx + 2; x++) {
		set(x, y, get(x, y) === T.RED_RIVER ? T.BRIDGE : T.SAND);
	}
}
for (const by of [45, 100]) {
	for (let x = branchX(by) - 1; x <= branchX(by) + 2; x++) for (let y = by; y < by + 2; y++) {
		set(x, y, get(x, y) === T.RED_RIVER ? T.BRIDGE : T.SAND);
	}
}
// 마법 건물: 북쪽 가운데에 건물 무리와 검은 돌 광장, 곳곳에 탑 [임시]
const hub = { cx: 105, cy: 28 };
fillRect(hub.cx - 22, hub.cy - 14, 45, 29, T.PAVED);
const hubBuildings = [[-18, -11, 6, 5], [-8, -12, 5, 4], [3, -12, 5, 4], [13, -11, 6, 5], [-19, 2, 5, 6], [15, 2, 5, 6],
	[-10, 6, 6, 4], [5, 6, 6, 4], [-3, -4, 7, 6]];
for (const [dx, dy, w, h] of hubBuildings) fillRect(hub.cx + dx, hub.cy + dy, w, h, T.MAGIC);
for (let i = 0; i < 14; i++) {
	const x = 8 + Math.floor(rand() * (W - 16)), y = 8 + Math.floor(rand() * 115);
	if (Math.abs(x - hub.cx) < 30 && Math.abs(y - hub.cy) < 20) continue;
	fillRect(x - 1, y - 1, 5, 5, T.PAVED);
	fillRect(x, y, 2 + Math.floor(rand() * 2), 2 + Math.floor(rand() * 2), T.MAGIC);
}
// 마법 건물 둘레의 불탄 땅
for (let y = 0; y < C0; y++) for (let x = 0; x < W; x++) {
	if ((get(x, y) === T.SAND || get(x, y) === T.GROUND) && Math.hypot(x - hub.cx, (y - hub.cy) * 1.4) < 40 && noise(x, y, 5, 81) > 0.6) set(x, y, T.SCORCHED);
}

// ===================== 보급로와 비워 둘 곳 =====================
for (let i = 0; i < W * H; i++) {
	if (keep[i] && BLOCKED.has(grid[i])) grid[i] = T.GROUND;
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
	const groundColor = (y) => (y < REGION ? [138, 90, 68] : y < F0 ? [141, 154, 92] : [79, 143, 62]);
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
		if (y > 0 && y % REGION === 0 && py % S === 0) return [255, 255, 255]; // 지역 경계 줄
		if (marks.has(y * W + x)) return marks.get(y * W + x);
		if (waterRects.some(([rx, ry, rw, rh]) => x >= rx && y >= ry && x < rx + rw && y < ry + rh)) return [58, 111, 176];
		const t = grid[y * W + x];
		if (t === T.ROCK) return y < REGION ? [156, 74, 54] : [138, 138, 142];
		if (t === T.PAVED) return y < REGION ? [60, 50, 64] : [154, 149, 138];
		return look[t] || groundColor(y);
	});
	console.log(`미리보기: ${preview}`);
}
