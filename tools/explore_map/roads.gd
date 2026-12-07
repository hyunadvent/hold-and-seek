extends SceneTree
## 탐색 맵 길 그리기 도구 (사용자 요청: 큰 길과 샛길이 갈래로 퍼져 큰 장소·숨은 곳으로 이끈다).
## 지금 지형 그림(맵 에디터로 고친 것 그대로) 위에 덧그린다. build.js를 다시 돌리면 길이 사라지므로 그 뒤에 이 도구를 다시 돌린다.
##
##   godot --headless --path . -s res://tools/explore_map/roads.gd -- [--terrain=입력.png] [--out=출력.png] [--tres=입력.tres] [--tres-out=출력.tres]
##
## 기본은 data/explore/prologue_terrain.png와 prologue_map.tres를 읽고 그 자리에 쓴다.
## 하는 일 (모든 자리와 모양은 [임시], 아래 표):
##  1. 옛 보급로(곧은 지그재그 흙길)와 그 둘레 숲 속 트인 띠를 지운다.
##  2. 큰 장소를 만든다: 수도의 무너진 망루 둘, 수도의 바위 언덕 동굴 둘, 수도의 작은 못 하나, 헬그림 바위 능선의 동굴 다섯.
##     숨은 곳: 숲 속 빈터 다섯과 수도의 마른 숲에 가린 곳 둘 (빈터 안에 옛 제단·야영지·돌무덤·샘).
##  3. 큰 길(흙길 두세 칸, 헬그림은 검은 돌길): 새 보급로(튜토리얼 성채 → 최후의 성채, 굽은 길)와 그 갈래
##     (호수, 동굴 바위 지대, 망루, 마을, 다리).
##  4. 샛길(한 칸): 큰 길에서 갈라져 못·동굴·탑·숨은 곳으로 간다. 숨은 곳으로 가는 샛길은 몇 칸 앞에서 끊기고(띄엄띄엄 몇 칸만 남는다),
##     그 너머 빈터는 나무·바위에 가려 있다.
##  5. 후퇴 길(retreat_waypoints)을 새 보급로의 가운데 줄로 바꾸고, 영웅이 사라지는 칸을 새 길 위 가장 가까운 칸으로 옮긴다.
## 길은 AStarGrid2D로 찾는다 (지형마다 걷는 값 + 낮은 주파수 노이즈로 굽이, 막힌 칸 옆은 비싸게). 찾은 길을 듬성듬성 고른 점으로
## 줄이고 두 번 둥글게(Chaikin) 편 뒤 칠한다. 먼저 칠한 길은 싸서 뒤 길이 거기에 합쳐진다.

const T := ExploreMapData.Terrain
const SEED: int = 4417

## 큰 길이 칠할 수 있는 지형 / 샛길이 칠할 수 있는 지형.
const ROAD_ON: Array[int] = [T.GROUND, T.FOREST, T.SAND, T.DUNE, T.SCORCHED, T.DEBRIS, T.TRAIL]
const TRAIL_ON: Array[int] = [T.GROUND, T.FOREST, T.SAND, T.DUNE, T.SCORCHED, T.DEBRIS]
const BLOCKED: Array[int] = [T.LAKE, T.ROCK, T.CAVE, T.RUIN, T.WALL_RUIN, T.RED_RIVER, T.MAGIC]

var map: ExploreMapData
var w: int
var h: int
var terrain: PackedByteArray
## 칸 범위 강, 성채, 맵 물건 칸 (지형과 상관없이 막는다)
var fixed_block: PackedByteArray
## 길이 지나가면 안 되는 칸 (숨은 무리 범위 둘레는 괜찮다. 성채 앞 들판은 길이 지나가도 된다)
var astar: AStarGrid2D
var noise: FastNoiseLite
var log_lines: Array[String] = []
## 이름 → 큰 장소의 걸어서 닿는 앞 칸
var spots: Dictionary = {}
## 새 보급로 가운데 줄 (칸, 순서대로 상하좌우로 이어진다)
var main_line: Array[Vector2i] = []


func _initialize() -> void:
	var args: Dictionary = {"terrain": "res://data/explore/prologue_terrain.png", "out": "", "tres": "res://data/explore/prologue_map.tres", "tres-out": ""}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			args[arg.substr(2, arg.find("=") - 2)] = arg.substr(arg.find("=") + 1)
	if args["out"] == "":
		args["out"] = args["terrain"]
	if args["tres-out"] == "":
		args["tres-out"] = args["tres"]
	map = load(ProjectSettings.globalize_path(args["tres"]))
	w = map.width
	h = map.height
	_read_terrain(ProjectSettings.globalize_path(args["terrain"]))
	noise = FastNoiseLite.new()
	noise.seed = SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.035
	noise.fractal_octaves = 2

	_erase_old_supply_road()
	_make_places()
	_build_astar()
	_make_roads()
	_write_terrain(ProjectSettings.globalize_path(args["out"]))
	_write_tres(ProjectSettings.globalize_path(args["tres"]), ProjectSettings.globalize_path(args["tres-out"]))
	for line: String in log_lines:
		print(line)
	quit()


# ================= 읽기·쓰기 =================

func _read_terrain(path: String) -> void:
	var image: Image = Image.load_from_file(path)
	var codes: Dictionary = {}
	for t: int in ExploreMapData.TERRAIN_COLORS:
		codes[ExploreMapData.TERRAIN_COLORS[t].to_rgba32() | 0xff] = t
	terrain.resize(w * h)
	fixed_block.resize(w * h)
	for y: int in h:
		for x: int in w:
			terrain[y * w + x] = codes.get(image.get_pixel(x, y).to_rgba32() | 0xff, T.GROUND)
			var cell: Vector2i = Vector2i(x, y)
			if map.is_water(cell) or map._fortress_notice(cell) != "":
				fixed_block[y * w + x] = 1
	for entity: ExploreEntity in map.entities:
		fixed_block[entity.cell.y * w + entity.cell.x] = 1


func _write_terrain(path: String) -> void:
	var image: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	for y: int in h:
		for x: int in w:
			image.set_pixel(x, y, ExploreMapData.TERRAIN_COLORS[terrain[y * w + x]])
	image.save_png(path)
	log_lines.append("지형 그림을 썼습니다: " + path)


## 후퇴 길과 영웅이 사라지는 칸만 바꾼다 (다른 줄은 그대로).
func _write_tres(path_in: String, path_out: String) -> void:
	var text: String = FileAccess.get_file_as_string(path_in)
	var crlf: bool = text.contains("
")
	text = text.replace("
", "
")
	var points: Array[Vector2i] = [map.retreat_waypoints[0], map.retreat_waypoints[1]]
	for cell: Vector2i in main_line:
		points.append(cell)
	points.append(map.last_wall)
	var waypoints: Array[Vector2i] = _reduce_waypoints(points)
	var on_path: Dictionary = {}
	on_path[waypoints[0]] = true
	for i: int in waypoints.size() - 1:
		for c: Vector2i in _l_cells(waypoints[i], waypoints[i + 1]):
			on_path[c] = true
	var dropoffs: Array[Vector2i] = []
	for old: Vector2i in map.retreat_dropoffs:
		var best: Vector2i = old
		var best_d: int = 1 << 30
		for cell: Vector2i in on_path:
			var d: int = absi(cell.y - old.y) * 4 + absi(cell.x - old.x)
			if d < best_d:
				best_d = d
				best = cell
		dropoffs.append(best)
	if not on_path.has(map.retreat_stop):
		push_error("후퇴 길에 멈추는 칸이 새 후퇴 길 위에 없습니다")
	text = _replace_line(text, "retreat_waypoints", "Array[Vector2i]([%s])" % _cells_text(waypoints))
	text = _replace_line(text, "retreat_dropoffs", "Array[Vector2i]([%s])" % _cells_text(dropoffs))
	if crlf:
		text = text.replace("
", "
")
	var file: FileAccess = FileAccess.open(path_out, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	log_lines.append("후퇴 길 점 %d개 (길 %d칸), 영웅이 사라지는 칸 %s" % [waypoints.size(), on_path.size(), _cells_text(dropoffs)])


func _replace_line(text: String, key: String, value: String) -> String:
	var start: int = text.find("\n" + key + " = ")
	if start < 0:
		push_error("tres에 %s 줄이 없습니다" % key)
		return text
	var end: int = text.find("\n", start + 1)
	return text.substr(0, start) + "\n" + key + " = " + value + text.substr(end)


func _cells_text(cells: Array[Vector2i]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for c: Vector2i in cells:
		parts.append("Vector2i(%d, %d)" % [c.x, c.y])
	return ", ".join(parts)


## 후퇴 길 점 줄이기: 걷기는 점과 점 사이를 가로 → 세로로 걷는다. 앞 점에서 그렇게 걸어도 큰 길(흙길·돌길·다리) 칸만 밟는
## 가장 먼 칸을 다음 점으로 고른다 (처음 두 점, 안뜰 → 성문은 그대로).
func _reduce_waypoints(cells: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cells[0], cells[1]]
	var k: int = 1
	while k < cells.size() - 1:
		var next: int = k + 1
		for j: int in range(k + 1, mini(cells.size(), k + 60)):
			if _walk_on_road(cells[k], cells[j]):
				next = j
		out.append(cells[next])
		k = next
	return out


## a에서 b로 가로 → 세로로 걸을 때 밟는 칸이 모두 큰 길인지.
func _walk_on_road(a: Vector2i, b: Vector2i) -> bool:
	for c: Vector2i in _l_cells(a, b):
		if blocked(c) or not [T.ROAD, T.PAVED, T.BRIDGE].has(at(c)):
			return false
	return true


func _l_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c: Vector2i = a
	while c.x != b.x:
		c.x += signi(b.x - c.x)
		out.append(c)
	while c.y != b.y:
		c.y += signi(b.y - c.y)
		out.append(c)
	return out


# ================= 도우미 =================

func at(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return T.ROCK
	return terrain[c.y * w + c.x]


func put(c: Vector2i, t: int) -> void:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return
	terrain[c.y * w + c.x] = t


func blocked(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return true
	return fixed_block[c.y * w + c.x] == 1 or BLOCKED.has(terrain[c.y * w + c.x])


func hash01(x: int, y: int, salt: int) -> float:
	var v: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791) ^ SEED
	v = (v ^ (v >> 13)) * 1274126177
	return float((v ^ (v >> 16)) & 0xffff) / 65535.0


## 가장자리가 울퉁불퉁한 타원 안 칸들.
func blob_cells(center: Vector2i, rx: float, ry: float, salt: int, rough: float = 0.3) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in range(center.y - int(ry) - 2, center.y + int(ry) + 3):
		for x: int in range(center.x - int(rx) - 2, center.x + int(rx) + 3):
			var dx: float = (x - center.x) / rx
			var dy: float = (y - center.y) / ry
			var angle: float = atan2(dy, dx)
			var edge: float = 1.0 + rough * (0.6 * sin(angle * 3.0 + salt) + 0.4 * sin(angle * 5.0 + salt * 2.3)) + (hash01(x, y, salt) - 0.5) * 0.25
			if dx * dx + dy * dy <= edge * edge:
				out.append(Vector2i(x, y))
	return out


func paint_blob(center: Vector2i, rx: float, ry: float, t: int, only_on: Array[int], salt: int, rough: float = 0.3) -> void:
	for c: Vector2i in blob_cells(center, rx, ry, salt, rough):
		if only_on.has(at(c)) and fixed_block[c.y * w + c.x] == 0:
			put(c, t)


## 바위 덩이 아래 가장자리 칸 하나를 동굴 입구로 (아래 칸이 트이고 좌우가 바위인 칸 중 near에 가장 가까운 것). 앞 칸을 돌려준다.
func carve_cave(box: Rect2i, near: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_d: float = INF
	for y: int in range(box.position.y, box.end.y + 1):
		for x: int in range(box.position.x, box.end.x + 1):
			var c: Vector2i = Vector2i(x, y)
			if at(c) != T.ROCK or blocked(c + Vector2i.DOWN) or blocked(c + Vector2i(0, 2)):
				continue
			if at(c + Vector2i.LEFT) != T.ROCK or at(c + Vector2i.RIGHT) != T.ROCK or at(c + Vector2i.UP) != T.ROCK:
				continue
			var d: float = Vector2(c - near).length()
			if d < best_d:
				best_d = d
				best = c
	if best.x < 0:
		push_error("동굴 자리를 못 찾았습니다: %s" % box)
		return Vector2i(-1, -1)
	put(best, T.CAVE)
	return best + Vector2i.DOWN


## 이미 있는 동굴 입구의 앞 칸 (아래 → 옆 → 위 순서로 트인 칸).
func cave_front(cave: Vector2i) -> Vector2i:
	for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
		if not blocked(cave + d):
			return cave + d
	return Vector2i(-1, -1)


## box 안의 동굴 입구 칸들 (왼쪽 위부터).
func caves_in(box: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if at(Vector2i(x, y)) == T.CAVE:
				out.append(Vector2i(x, y))
	return out


func nearest_of(kind: int, p: Vector2i, radius: int = 30) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_d: float = INF
	for y: int in range(p.y - radius, p.y + radius + 1):
		for x: int in range(p.x - radius, p.x + radius + 1):
			var c: Vector2i = Vector2i(x, y)
			if at(c) == kind and Vector2(c - p).length() < best_d:
				best_d = Vector2(c - p).length()
				best = c
	return best


## p에서 가장 가까운 걸을 수 있는 칸.
func nearest_open(p: Vector2i, radius: int = 8) -> Vector2i:
	for r: int in radius + 1:
		for y: int in range(p.y - r, p.y + r + 1):
			for x: int in range(p.x - r, p.x + r + 1):
				if maxi(absi(x - p.x), absi(y - p.y)) == r and not blocked(Vector2i(x, y)):
					return Vector2i(x, y)
	return p


# ================= 1. 옛 보급로 지우기 =================

func _erase_old_supply_road() -> void:
	var cells: Dictionary = {}
	var points: Array[Vector2i] = map.retreat_waypoints
	for i: int in points.size() - 1:
		var a: Vector2i = points[i]
		var b: Vector2i = points[i + 1]
		var step: Vector2i = (b - a).sign()
		var c: Vector2i = a
		while c != b:
			cells[c] = true
			c += step
		cells[b] = true
	var erased: int = 0
	for c: Vector2i in cells:
		if at(c) == T.ROAD:
			put(c, T.GROUND)
			erased += 1
	# 숲 속 보급로 둘레의 트인 띠 (y 300~414) 는 숲으로 되돌린다. 숨은 무리·물건 둘레와 호숫가는 그대로.
	var keep: Dictionary = {}
	for encounter: ExploreEncounter in map.encounters:
		for y: int in range(encounter.area.position.y - 2, encounter.area.end.y + 2):
			for x: int in range(encounter.area.position.x - 2, encounter.area.end.x + 2):
				keep[Vector2i(x, y)] = true
	var regrown: int = 0
	for c: Vector2i in cells:
		if c.y < 304 or c.y > 414:
			continue
		for dy: int in range(-3, 4):
			for dx: int in range(-3, 4):
				var n: Vector2i = c + Vector2i(dx, dy)
				if at(n) != T.GROUND or keep.has(n) or map.region_at(n) != 2:
					continue
				var near_water: bool = false
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					if at(n + d) == T.LAKE or at(n + d) == T.ROCK or at(n + d) == T.CAVE:
						near_water = true
				if not near_water and hash01(n.x, n.y, 7) < 0.92:
					put(n, T.FOREST)
					regrown += 1
	log_lines.append("옛 보급로 %d칸을 지우고 숲 띠 %d칸을 되돌렸습니다" % [erased, regrown])


# ================= 2. 큰 장소와 숨은 곳 =================

## 숨은 곳: [이름, 가운데, 반지름, 안에 둘 것]. 안에 둘 것: shrine(옛 제단: 무너진 건물 2칸), camp(야영지: 불탄 땅과 부서진 무기),
## cairn(돌무덤: 바위 고리), spring(샘: 작은 못). [임시]
const HIDDEN: Array = [
	["숲 북서 야영지", Vector2i(33, 307), 3.5, "camp"],
	["숲 북쪽 이끼 제단", Vector2i(120, 313), 3.0, "shrine"],
	["숲 서남 돌무덤", Vector2i(46, 420), 3.0, "cairn"],
	["숲 동남 샘", Vector2i(205, 431), 3.0, "spring"],
	["숲 가운데 빈터 제단", Vector2i(128, 362), 2.5, "shrine"],
	["수도 북동 옛 야영지", Vector2i(190, 168), 3.5, "camp"],
	["수도 남쪽 숲 사당", Vector2i(176, 290), 3.0, "shrine"],
]

## 헬그림 바위 능선의 동굴: [이름, 바위 덩이 상자, 입구를 낼 곳 가까이]. [임시]
const HELL_CAVES: Array = [
	["헬그림 서쪽 능선 동굴", Rect2i(15, 34, 39, 13), Vector2i(34, 46)],
	["헬그림 북동 능선 동굴", Rect2i(161, 24, 50, 15), Vector2i(186, 38)],
	["헬그림 서남 언덕 동굴", Rect2i(42, 87, 28, 11), Vector2i(55, 97)],
	["헬그림 동쪽 언덕 동굴", Rect2i(167, 89, 17, 13), Vector2i(175, 101)],
	["헬그림 가운데 바위 동굴", Rect2i(131, 54, 11, 9), Vector2i(136, 62)],
]


func _make_places() -> void:
	# 수도의 무너진 망루 둘 (미션을 받을 수 있는 큰 건물 자리 [임시]): 가운데 3x3 무너진 건물, 둘레에 남쪽이 트인 무너진 성벽 고리
	spots["수도 서쪽 망루"] = _tower(Vector2i(17, 234))
	spots["수도 동쪽 망루"] = _tower(Vector2i(206, 192))
	# 수도의 바위 언덕과 동굴 (서쪽 들판 끝, 동남쪽 숲 가)
	paint_blob(Vector2i(14, 276), 7.0, 4.5, T.ROCK, [T.GROUND, T.SCORCHED, T.DEBRIS, T.FOREST], 31)
	spots["수도 서쪽 바위 동굴"] = carve_cave(Rect2i(5, 270, 18, 12), Vector2i(15, 281))
	paint_blob(Vector2i(203, 281), 6.0, 4.0, T.ROCK, [T.GROUND, T.SCORCHED, T.DEBRIS, T.FOREST], 32)
	spots["수도 동남 바위 동굴"] = carve_cave(Rect2i(195, 275, 16, 11), Vector2i(203, 285))
	# 수도의 작은 못 (서쪽 들판, 마른 나무 둘레)
	paint_blob(Vector2i(56, 238), 4.0, 2.6, T.LAKE, [T.GROUND, T.SCORCHED, T.DEBRIS, T.FOREST], 33, 0.2)
	spots["수도 서쪽 못"] = nearest_open(Vector2i(56, 242))
	for c: Vector2i in blob_cells(Vector2i(56, 238), 7.0, 5.0, 34):
		if at(c) == T.GROUND and hash01(c.x, c.y, 35) < 0.35:
			put(c, T.FOREST)
	# 헬그림 동굴
	for cave: Array in HELL_CAVES:
		spots[cave[0]] = carve_cave(cave[1], cave[2])
	# 숲의 동굴 (이미 있는 것)
	spots["숲 서쪽 바위 동굴"] = cave_front(caves_in(Rect2i(14, 326, 22, 18))[0])
	var east: Array[Vector2i] = caves_in(Rect2i(173, 333, 36, 27))
	for i: int in east.size():
		spots["숲 동쪽 바위 동굴 %d" % (i + 1)] = cave_front(east[i])
	spots["숲 가운데 바위 동굴"] = cave_front(caves_in(Rect2i(145, 376, 16, 13))[0])
	# 숨은 곳
	for spot: Array in HIDDEN:
		spots[spot[0]] = _hidden_place(spot[1], spot[2], spot[3])
	for name: String in spots:
		if spots[name].x < 0 or blocked(spots[name]):
			push_error("큰 장소 앞 칸이 막혔습니다: " + name)


func _tower(c: Vector2i) -> Vector2i:
	for y: int in range(c.y - 5, c.y + 6):
		for x: int in range(c.x - 5, c.x + 6):
			var n: Vector2i = Vector2i(x, y)
			if fixed_block[y * w + x] == 0 and not [T.RED_RIVER, T.BRIDGE, T.LAKE].has(at(n)):
				put(n, T.GROUND if maxi(absi(x - c.x), absi(y - c.y)) <= 4 else at(n))
	for y: int in range(c.y - 1, c.y + 2):
		for x: int in range(c.x - 1, c.x + 2):
			put(Vector2i(x, y), T.RUIN)
	for y: int in range(c.y - 3, c.y + 4):
		for x: int in range(c.x - 3, c.x + 4):
			var ring: bool = maxi(absi(x - c.x), absi(y - c.y)) == 3
			var gate: bool = y == c.y + 3 and absi(x - c.x) <= 1
			var broken: bool = hash01(x, y, 41) < 0.22
			if ring and not gate and not broken:
				put(Vector2i(x, y), T.WALL_RUIN)
	# 둘레 돌 부스러기
	for y: int in range(c.y - 5, c.y + 6):
		for x: int in range(c.x - 5, c.x + 6):
			if at(Vector2i(x, y)) == T.GROUND and hash01(x, y, 42) < 0.18:
				put(Vector2i(x, y), T.DEBRIS)
	return c + Vector2i(0, 2)


## 숨은 빈터: 둘레를 나무로 가리고(수도에서는 마른 나무 숲을 두른다) 가운데를 비워 그 안에 무엇을 둔다. 걸어서 닿는 칸을 돌려준다.
func _hidden_place(c: Vector2i, r: float, kind: String) -> Vector2i:
	var salt: int = c.x * 7 + c.y
	# 가리는 나무 고리
	for n: Vector2i in blob_cells(c, r + 4.0, r + 3.5, salt + 1):
		if [T.GROUND, T.SCORCHED, T.DEBRIS].has(at(n)) and fixed_block[n.y * w + n.x] == 0 and hash01(n.x, n.y, salt) < 0.85:
			put(n, T.FOREST)
	paint_blob(c, r, r * 0.85, T.GROUND, [T.FOREST, T.SCORCHED, T.DEBRIS, T.GROUND], salt + 2, 0.25)
	match kind:
		"shrine":
			put(c, T.RUIN)
			put(c + Vector2i.RIGHT, T.RUIN)
			put(c + Vector2i(-2, 1), T.DEBRIS)
			put(c + Vector2i(2, -1), T.DEBRIS)
		"camp":
			paint_blob(c, 1.6, 1.3, T.SCORCHED, [T.GROUND], salt + 3, 0.2)
			put(c + Vector2i(2, 1), T.DEBRIS)
			put(c + Vector2i(-2, 0), T.DEBRIS)
			put(c + Vector2i(0, -2), T.RUIN)
		"cairn":
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-2, 1), Vector2i(2, 1)]:
				put(c + d, T.ROCK)
			put(c, T.DEBRIS)
		"spring":
			paint_blob(c + Vector2i(0, -1), 1.6, 1.2, T.LAKE, [T.GROUND], salt + 4, 0.15)
	return nearest_open(c + Vector2i(0, int(r) - 1))


# ================= 3·4. 길 =================

func _weight(c: Vector2i) -> float:
	var t: int = at(c)
	var base: float
	match t:
		T.ROAD, T.PAVED, T.BRIDGE:
			base = 1.0
		T.TRAIL:
			base = 1.6
		T.FOREST:
			base = 3.4
		T.DUNE:
			base = 3.4
		T.SAND:
			base = 2.7
		_:
			base = 2.5
	var wander: float = (noise.get_noise_2d(c.x, c.y) + 1.0) * 1.6
	var near: float = 0.0
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if blocked(c + d):
			near = 6.0
	return base + (0.0 if base <= 1.0 else wander) + near


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, w, h)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y: int in h:
		for x: int in w:
			var c: Vector2i = Vector2i(x, y)
			if blocked(c):
				astar.set_point_solid(c, true)
			else:
				astar.set_point_weight_scale(c, _weight(c))


## a에서 b까지 찾은 칸 줄 (끝점은 가장 가까운 트인 칸으로).
func _route(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	a = nearest_open(a)
	b = nearest_open(b)
	var raw: Array[Vector2i] = astar.get_id_path(a, b)
	if raw.is_empty():
		push_error("길을 못 찾았습니다: %s → %s" % [a, b])
	return raw


## 칸 줄을 듬성듬성 고른 점으로 줄여 두 번 둥글게 편다. 편 길이 막힌 칸을 지나면 펴지 않은 칸 줄을 쓴다.
func _smooth(raw: Array[Vector2i]) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if raw.is_empty():
		return points
	for i: int in range(0, raw.size(), 5):
		points.append(Vector2(raw[i]) + Vector2(0.5, 0.5))
	if Vector2(raw[-1]) + Vector2(0.5, 0.5) != points[-1]:
		points.append(Vector2(raw[-1]) + Vector2(0.5, 0.5))
	for k: int in 2:
		points = _chaikin(points)
	for c: Vector2i in _line_cells(points):
		if blocked(c):
			var exact: PackedVector2Array = PackedVector2Array()
			for e: Vector2i in raw:
				exact.append(Vector2(e) + Vector2(0.5, 0.5))
			return exact
	return points


func _chaikin(points: PackedVector2Array) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var out: PackedVector2Array = PackedVector2Array([points[0]])
	for i: int in points.size() - 1:
		out.append(points[i].lerp(points[i + 1], 0.25))
		out.append(points[i].lerp(points[i + 1], 0.75))
	out.append(points[-1])
	return out


## 점 줄을 따라가는 상하좌우로 이어진 칸 줄 (대각선 한 걸음은 가로를 먼저 넣는다: 후퇴 걷기가 가로 → 세로로 걷는다).
func _line_cells(points: PackedVector2Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps: int = maxi(1, int(ceil(a.distance_to(b) * 4.0)))
		for s: int in steps + 1:
			var c: Vector2i = Vector2i(a.lerp(b, float(s) / steps).floor())
			if out.is_empty():
				out.append(c)
				continue
			var last: Vector2i = out[-1]
			if c == last:
				continue
			if c.x != last.x and c.y != last.y:
				var mid: Vector2i = Vector2i(c.x, last.y)
				if blocked(mid):
					mid = Vector2i(last.x, c.y)
				out.append(mid)
			out.append(c)
	# 되돌아오는 고리를 지운다 (같은 칸을 다시 밟으면 그 사이를 뺀다)
	var clean: Array[Vector2i] = []
	var index: Dictionary = {}
	for c: Vector2i in out:
		if index.has(c):
			var keep_to: int = index[c]
			for k: int in range(keep_to + 1, clean.size()):
				index.erase(clean[k])
			clean.resize(keep_to + 1)
			continue
		index[c] = clean.size()
		clean.append(c)
	return clean


## 큰 길 칠하기: 가운데 줄 둘레 radius 안 칸 (radius는 노이즈로 조금씩 넓어졌다 좁아진다). 숲에서는 길가 한 칸을 풀밭으로 튼다.
func _paint_road(points: PackedVector2Array, t: int, radius: float) -> Array[Vector2i]:
	var line: Array[Vector2i] = _line_cells(points)
	var painted: Dictionary = {}
	for i: int in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var steps: int = maxi(1, int(ceil(a.distance_to(b) * 3.0)))
		for s: int in steps + 1:
			var p: Vector2 = a.lerp(b, float(s) / steps)
			var r: float = radius + 0.3 * noise.get_noise_2d(p.x * 3.0 + 500.0, p.y * 3.0)
			var verge: float = r + 1.3
			for y: int in range(int(p.y - verge) - 1, int(p.y + verge) + 2):
				for x: int in range(int(p.x - verge) - 1, int(p.x + verge) + 2):
					var c: Vector2i = Vector2i(x, y)
					var d: float = (Vector2(c) + Vector2(0.5, 0.5)).distance_to(p)
					if blocked(c):
						continue
					if d <= r and ROAD_ON.has(at(c)):
						painted[c] = true
					elif d <= verge and at(c) == T.FOREST and map.region_at(c) == 2 and hash01(x, y, 61) < 0.7:
						put(c, T.GROUND)
	for c: Vector2i in line:
		if not blocked(c) and (ROAD_ON.has(at(c)) or at(c) == T.ROAD):
			painted[c] = true
	for c: Vector2i in painted:
		if at(c) != T.PAVED and at(c) != T.BRIDGE:
			put(c, t)
		astar.set_point_weight_scale(c, 1.0)
	return line


## 샛길 칠하기: 가운데 줄 한 칸. fade > 0이면 끝 fade칸은 띄엄띄엄 몇 칸만 남기고 끊는다.
func _paint_trail(points: PackedVector2Array, fade: int) -> void:
	var line: Array[Vector2i] = _line_cells(points)
	for i: int in line.size():
		var c: Vector2i = line[i]
		var left: int = line.size() - 1 - i
		if fade > 0 and left < fade:
			# 끊긴 자리: 끊기기 시작한 곳 가까이에 두세 칸만 (짐승이 다닌 흔적처럼)
			if left > fade - 4 and hash01(c.x, c.y, 71) < 0.45:
				pass
			else:
				continue
		if TRAIL_ON.has(at(c)) and not blocked(c):
			put(c, T.TRAIL)
			astar.set_point_weight_scale(c, 1.6)


## 가운데 줄에서 y에 가장 가까운 칸.
func on_line(line: Array[Vector2i], y: int) -> Vector2i:
	var best: Vector2i = line[0]
	for c: Vector2i in line:
		if absi(c.y - y) < absi(best.y - y):
			best = c
	return best


func on_line_x(line: Array[Vector2i], x: int) -> Vector2i:
	var best: Vector2i = line[0]
	for c: Vector2i in line:
		if absi(c.x - x) < absi(best.x - x):
			best = c
	return best


## 여러 점을 차례로 잇는 길 (점 사이마다 찾아 하나로 붙인 뒤 한 번에 둥글게 편다).
func _route_via(points: Array[Vector2i]) -> PackedVector2Array:
	var raw: Array[Vector2i] = []
	for i: int in points.size() - 1:
		var part: Array[Vector2i] = _route(points[i], points[i + 1])
		if not raw.is_empty() and not part.is_empty():
			part.remove_at(0)
		raw.append_array(part)
	return _smooth(raw)


func road(points: Array[Vector2i], t: int = T.ROAD, radius: float = 0.95) -> Array[Vector2i]:
	return _paint_road(_route_via(points), t, radius)


func trail(points: Array[Vector2i], fade: int = 0) -> void:
	_paint_trail(_route_via(points), fade)


func _make_roads() -> void:
	var first_gate: Vector2i = map.retreat_waypoints[1]
	var main_end: Vector2i = Vector2i(map.last_wall.x, 424)
	# ---- 새 보급로 (튜토리얼 성채 → 최후의 성채) ----
	var main_points: PackedVector2Array = _route_via([first_gate, Vector2i(80, 215), Vector2i(84, 262), Vector2i(90, 320), Vector2i(98, 372), main_end])
	main_line = _paint_road(main_points, T.ROAD, 1.15)
	# 끝: 최후의 성채 앞 곧은 길 (멈추는 칸이 있다)
	for y: int in range(main_end.y + 1, map.last_wall.y + 1):
		main_line.append(Vector2i(main_end.x, y))
		if ROAD_ON.has(at(Vector2i(main_end.x, y))):
			put(Vector2i(main_end.x, y), T.ROAD)
	var main: Array[Vector2i] = main_line
	# 수도 서문·남문 옛 돌길의 끝을 새 보급로에 잇는다
	var west_end: Vector2i = _paved_end(Rect2i(60, 210, 50, 25), Vector2i.LEFT)
	road([west_end, on_line(main, west_end.y)], T.ROAD, 0.8)
	var south_end: Vector2i = _paved_end(Rect2i(70, 270, 60, 32), Vector2i(-1, 1))
	road([south_end, on_line(main, south_end.y)], T.ROAD, 0.8)

	# ---- 메르카나의 숲 ----
	# 큰 길: 서쪽 큰 호숫가, 동쪽 동굴 바위 지대, 동쪽 호숫가
	var west_lake: Vector2i = nearest_open(Vector2i(64, 380))
	var to_west_lake: Array[Vector2i] = road([on_line(main, 352), west_lake])
	var east_cave: Vector2i = spots["숲 동쪽 바위 동굴 1"]
	var to_east_rocks: Array[Vector2i] = road([on_line(main, 340), Vector2i(150, 350), east_cave])
	var east_lake: Vector2i = nearest_open(Vector2i(166, 410))
	road([on_line(main, 402), east_lake], T.ROAD, 0.8)
	# 샛길
	for i: int in range(2, 4):
		if spots.has("숲 동쪽 바위 동굴 %d" % i):
			trail([to_east_rocks[-1], spots["숲 동쪽 바위 동굴 %d" % i]])
	trail([to_west_lake[-1], Vector2i(40, 352), spots["숲 서쪽 바위 동굴"]], 6)
	trail([to_west_lake[-1], Vector2i(56, 404), spots["숲 서남 돌무덤"]], 7)
	trail([on_line(main, 316), Vector2i(68, 322), spots["숲 북서 야영지"]], 8)
	trail([on_line_x(to_east_rocks, 140), Vector2i(136, 330), spots["숲 북쪽 이끼 제단"]], 7)
	trail([on_line(main, 382), spots["숲 가운데 바위 동굴"]], 5)
	trail([on_line(main, 360), spots["숲 가운데 빈터 제단"]], 6)
	trail([east_lake, Vector2i(192, 424), spots["숲 동남 샘"]], 7)

	# ---- 잃어버린 수도 ----
	# 큰 길: 서쪽 다리(헬그림 서쪽 돌길) ← 튜토리얼 성채 둘레, 서쪽 마을들과 서쪽 망루, 동쪽 다리 ← 동문 길, 동쪽 망루
	var west_bridge: Vector2i = _bridge_foot(40)
	road([on_line(main, 196), Vector2i(48, 176), west_bridge])
	var west_villages: Array[Vector2i] = road([on_line(main, 232), Vector2i(36, 262), Vector2i(26, 240), spots["수도 서쪽 망루"]])
	road([on_line_x(west_villages, 30), Vector2i(30, 210)], T.ROAD, 0.8)
	var east_bridge: Vector2i = _bridge_foot(185)
	var east_road: Vector2i = nearest_of(T.PAVED, Vector2i(212, 226), 20)
	road([east_road, spots["수도 동쪽 망루"], east_bridge])
	# 샛길
	trail([on_line_x(west_villages, 34), spots["수도 서쪽 못"]])
	trail([spots["수도 서쪽 망루"], Vector2i(10, 256), spots["수도 서쪽 바위 동굴"]], 6)
	trail([nearest_of(T.PAVED, Vector2i(160, 176), 20), Vector2i(176, 172), spots["수도 북동 옛 야영지"]], 7)
	trail([nearest_of(T.PAVED, Vector2i(150, 272), 20), Vector2i(168, 282), spots["수도 남쪽 숲 사당"]], 6)
	trail([nearest_of(T.PAVED, Vector2i(206, 240), 20), Vector2i(204, 262), spots["수도 동남 바위 동굴"]], 6)
	trail([on_line(main, 248), Vector2i(100, 252), nearest_of(T.PAVED, Vector2i(124, 268), 25)])
	trail([on_line(main, 176), Vector2i(110, 168), nearest_of(T.PAVED, Vector2i(130, 166), 25)])

	# ---- 헬그림 ----
	# 큰 길 (검은 돌길): 동쪽 다리 길에서 동쪽 마법 탑 둘로
	var hell_east: Vector2i = nearest_of(T.PAVED, Vector2i(178, 100), 25)
	road([hell_east, _tower_front(Vector2i(196, 120)), _tower_front(Vector2i(200, 70))], T.PAVED, 0.6)
	# 샛길: 돌길에서 마법 탑과 바위 동굴로
	var hell_west: Vector2i = nearest_of(T.PAVED, Vector2i(50, 110), 25)
	var hell_mid: Vector2i = nearest_of(T.PAVED, Vector2i(106, 80), 25)
	trail([hell_west, _tower_front(Vector2i(18, 85))])
	trail([hell_west, _tower_front(Vector2i(62, 95))])
	trail([nearest_of(T.PAVED, Vector2i(60, 70), 25), _tower_front(Vector2i(70, 45)), _tower_front(Vector2i(40, 20))])
	trail([hell_mid, _tower_front(Vector2i(86, 70))])
	trail([hell_mid, _tower_front(Vector2i(128, 80))])
	trail([nearest_of(T.PAVED, Vector2i(120, 30), 20), _tower_front(Vector2i(140, 15))])
	trail([nearest_of(T.PAVED, Vector2i(170, 70), 25), _tower_front(Vector2i(160, 60))])
	trail([_tower_front(Vector2i(62, 95)), spots["헬그림 서남 언덕 동굴"]], 6)
	trail([_tower_front(Vector2i(70, 45)), spots["헬그림 서쪽 능선 동굴"]], 6)
	trail([_tower_front(Vector2i(200, 70)), spots["헬그림 북동 능선 동굴"]], 7)
	trail([_tower_front(Vector2i(196, 120)), spots["헬그림 동쪽 언덕 동굴"]], 6)
	trail([hell_mid, spots["헬그림 가운데 바위 동굴"]], 6)
	var names: PackedStringArray = PackedStringArray()
	for name: String in spots:
		names.append("%s %s" % [name, spots[name]])
	log_lines.append("큰 장소·숨은 곳 앞 칸: " + ", ".join(names))


## 붉은 강의 다리(경계 다리, x 둘레) 남쪽 끝 바로 아래 칸.
func _bridge_foot(x: int) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	for y: int in range(100, 175):
		for dx: int in range(-4, 5):
			var c: Vector2i = Vector2i(x + dx, y)
			if at(c) == T.BRIDGE and c.y > best.y:
				best = c
	return nearest_open(best + Vector2i.DOWN, 3)


## 마법 탑(마법 건물 2x2, 왼쪽 위가 대략 at) 남쪽 앞 칸.
func _tower_front(p: Vector2i) -> Vector2i:
	var magic: Vector2i = nearest_of(T.MAGIC, p, 6)
	if magic.x < 0:
		return nearest_open(p)
	var bottom: Vector2i = magic
	while at(bottom + Vector2i.DOWN) == T.MAGIC:
		bottom += Vector2i.DOWN
	return nearest_open(bottom + Vector2i.DOWN, 4)


## box 안 돌길 칸 중 dir 쪽으로 가장 먼 칸 (옛 돌길이 끝나는 곳).
func _paved_end(box: Rect2i, dir: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_v: int = -1000000
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if at(Vector2i(x, y)) == T.PAVED and x * dir.x + y * dir.y > best_v:
				best_v = x * dir.x + y * dir.y
				best = Vector2i(x, y)
	return best
