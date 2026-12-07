class_name ExploreTiles
## 탐색 맵 땅·경계·막힌 지형 타일 (docs/art/explore_map.md 4장, 그림과 칸 배치는 assets/tiles/explore/README.md, tiles.json).
## - 칸 땅: ground.png (보통 격자, 줄 = 땅 종류, 가로 = 변형. 칸마다 좌표 해시로 고른다).
## - 경계: edges.png (이중 격자). 칸 네 개의 가운데(꼭짓점)에 32x32 타일을 놓고, 네 모서리 칸이 그 층인지로 모양을 고른다
##   (왼쪽 위 1 + 오른쪽 위 2 + 왼쪽 아래 4 + 오른쪽 아래 8). 열 0~15 = 모양, 16~19 = 가득 찬 칸(15)의 변형. 줄 = 층 하나.
## - 막힌 지형: blocked.png (높이가 있는 이중 격자). 열 = 모양 + 16 x 변형(0~2). 윗면·앞면·테두리·그림자가 타일 안에 있다.
## - 칸 위 물체: objects.png (자리 = tiles.json rects, 아래 가운데 기준).
## - 장식: decor.png (나무, 전쟁 흔적, 뼈, 풀. 아래 가운데 기준). 움직이는 그림: anim.png (첫 장 자리, n번째 장은 x + n x 너비).
## - 안개: fog.png (이중 격자 16종). 없으면 임시 그림.
## - 붉은 강: river.png (이중 격자 16종 x 흐름 그림 줄: 0~3 동서, 4~7 남북). 다리: bridge.png (칸마다 한 장).
## 그림 줄이 아직 없는 층(숲 밖 호수)은 문서 3장 색으로 같은 모양의 임시 그림을 여기서 만든다 [임시]
## (임시 시트: 가로 16장, 세로 변형 줄).

const TILE: int = 32
const SHEET_DIR: String = "res://assets/tiles/explore/"
const TILES_JSON: String = "res://assets/tiles/explore/tiles.json"
## 임시 그림의 변형 수.
const PLACEHOLDER_VARIANTS: int = 3
const REGIONS: int = 3

## 경계 모양 (임시 그림): 부드러움(땅끼리, 점점이 섞인다), 테두리(길·돌길·바닥: 짙은 가장자리), 높음(바위: 테두리 + 남쪽 앞면 + 그림자),
## 물(물가 띠와 밝은 물결), 안개.
enum Edge {SOFT, RIM, HIGH, WATER, FOG}

## 칠하는 층 (아래 → 위): [이름, 시트, 줄 id]. 줄 id가 배열이면 지역(헬그림, 수도, 숲)마다 다른 줄이고, 타일 하나는
## 그 층인 첫 칸(왼쪽 위 → 오른쪽 위 → 왼쪽 아래 → 오른쪽 아래)의 지역 줄을 쓴다 (README).
## 그림 줄이 없으면 PLACEHOLDERS의 임시 그림(줄 id나 층 이름), 그것도 없으면 그리지 않는다.
## 순서는 README "그리는 순서": 지역 섞기 → 땅 위 층 → 물 → 막힌 지형(낮은 것부터).
const LAYERS: Array = [
	["ground_capital", "edges.png", "blend_capital_on_forest"],
	["ground_hell", "edges.png", "blend_hell_on_capital"],
	["sand", "edges.png", "sand"],
	["debris_ground", "edges.png", "debris_ground"],
	["scorched", "edges.png", "scorched"],
	["trail", "edges.png", ["trail_hell", "trail_capital", "trail_forest"]],
	["road", "edges.png", "road_capital"],
	["paved", "edges.png", ["paved_hell", "paved_capital", "paved_capital"]],
	["dune", "edges.png", "dune"],
	["water", "edges.png", "water"],
	["red_river", "river.png", "flow_east_0"],
	["ruin", "blocked.png", "ruin"],
	["wall_ruin", "blocked.png", "wall_ruin"],
	["rock", "blocked.png", ["rock_hell", "rock_capital", "rock_forest"]],
	["magic", "blocked.png", "magic"],
	# 던전(동굴 속 작은 맵)에서만 쓰는 층: 물웅덩이, 동굴 벽 (README "던전")
	["cave_water", "edges.png", "cave_water"],
	["cave_wall", "blocked.png", ["cave_wall_hell", "cave_wall_capital", "cave_wall_forest"]],
]
## 임시 그림 모양: 이름 → [경계, 어두운 색, 가운데 색, 밝은 색, 가장자리 색]. 색은 docs/art/explore_map.md 3장 [임시].
const PLACEHOLDERS: Dictionary = {
	"ground_capital": [Edge.SOFT, "5a5a34", "74703f", "8f8650", "5a5a34"],
	"ground_hell": [Edge.SOFT, "3a1f1a", "5a2e24", "7a4232", "3a1f1a"],
	"scorched": [Edge.SOFT, "1f1a16", "3a332b", "4d4338", "2a241e"],
	"sand": [Edge.SOFT, "8a7048", "b0905a", "d0b078", "8a7048"],
	"road": [Edge.RIM, "6e5434", "8c6c45", "a3835a", "4e3a24"],
	"trail_capital": [Edge.SOFT, "6a5638", "84704a", "97825a", "6a5638"],
	"trail_hell": [Edge.SOFT, "6e4a34", "8a6044", "a07452", "6e4a34"],
	"paved_capital": [Edge.RIM, "6c685e", "8a8578", "a39e90", "47443d"],
	"paved_hell": [Edge.RIM, "1e1a22", "2e2834", "3c3444", "121016"],
	"ruin": [Edge.RIM, "4e4a42", "625d53", "777164", "38352f"],
	"rock_capital": [Edge.HIGH, "5e564c", "7f766a", "a0978a", "2a2622"],
	"rock_hell": [Edge.HIGH, "5e2a20", "8a3e2e", "a85a40", "2a1210"],
	"water": [Edge.WATER, "2c5a8e", "3a6fb0", "6a9ad0", "6a6050"],
	"red_river": [Edge.WATER, "5a1010", "8a1c1c", "c8452e", "2a1414"],
}
const FOG_COLOR: Color = Color("12141c")

## 층 x 지역마다 (자리 = 층 번호 x REGIONS + 지역): 그림, 줄 y, 종류 (20 = edges.png, 48 = blocked.png, 17 = river.png 흐름 그림, 16 = 임시 그림), 변형 줄 수 (임시 그림).
static var _textures: Array[Texture2D] = []
static var _row_y: PackedInt32Array = PackedInt32Array()
static var _kinds: PackedInt32Array = PackedInt32Array()
static var _variants: PackedInt32Array = PackedInt32Array()
static var _ground_texture: Texture2D = null
## ground.png 줄 id → [줄 y, 변형 수]
static var _ground_rows: Dictionary = {}
static var _objects: Texture2D = null
static var _bridge: Texture2D = null
static var _decor: Texture2D = null
static var _decor_rects: Dictionary = {}
static var _anim: Texture2D = null
## 움직이는 그림 이름 → [첫 장 Rect2i, 장 수, 초당 장 수]
static var _anims: Dictionary = {}
## river.png 흐름 그림 장 수와 초당 장 수.
static var _river_frames: int = 1
static var _river_fps: float = 6.0
static var _object_rects: Dictionary = {}
static var _fog: Texture2D = null


## 층 이름의 순서 번호 (LAYERS 안의 자리, 없으면 -1).
static func order_of(name: String) -> int:
	for i: int in LAYERS.size():
		if String(LAYERS[i][0]) == name:
			return i
	return -1


static func layer_count() -> int:
	return LAYERS.size()


## 그 층을 그리는지 (어느 지역이든 그림 줄이나 임시 그림이 있다).
static func has_layer(order: int) -> bool:
	_load()
	for region: int in REGIONS:
		if _textures[order * REGIONS + region] != null:
			return true
	return false


## 그 층이 받은 그림인지 (임시 그림이 아니다). 받은 그림이면 같은 것을 그리던 도형 그림은 그리지 않는다.
static func has_art(order: int) -> bool:
	_load()
	return _kinds[order * REGIONS + 1] != 16 and _textures[order * REGIONS + 1] != null


## 그 층의 그 지역 줄이 받은 그림인지.
static func has_region_art(order: int, region: int) -> bool:
	_load()
	return _kinds[order * REGIONS + region] != 16 and _textures[order * REGIONS + region] != null


static func layer_texture(order: int, region: int) -> Texture2D:
	_load()
	return _textures[order * REGIONS + clampi(region, 0, REGIONS - 1)]


## 층의 mask(1~15) 모양 타일 자리. h는 칸 좌표 해시 (변형을 고른다).
static func layer_rect(order: int, region: int, mask: int, h: int) -> Rect2:
	_load()
	var at: int = order * REGIONS + clampi(region, 0, REGIONS - 1)
	match _kinds[at]:
		20:
			var column: int = mask if mask != 15 else 15 + h % 5
			return Rect2(column * TILE, _row_y[at], TILE, TILE)
		48:
			return Rect2((mask + 16 * (h % 3)) * TILE, _row_y[at], TILE, TILE)
		17:
			return Rect2(mask * TILE, _row_y[at], TILE, TILE)
	return Rect2(mask * TILE, (h % maxi(_variants[at], 1)) * TILE, TILE, TILE)


## 칸 땅 그림과 자리 (ground.png의 줄 id. 없으면 지역 땅 층의 가득 찬 칸). 반환 [Texture2D, Rect2].
static func ground_tile(id: String, fallback_order: int, h: int) -> Array:
	_load()
	if _ground_rows.has(id):
		var row: Array = _ground_rows[id]
		return [_ground_texture, Rect2((h % int(row[1])) * TILE, int(row[0]), TILE, TILE)]
	return [layer_texture(fallback_order, 1), layer_rect(fallback_order, 1, 15, h)]


## 흐름 그림 층인지 (river.png: 그릴 때 흐름 방향과 장을 고른다).
static func is_flow_layer(order: int) -> bool:
	_load()
	return _kinds[order * REGIONS + 1] == 17


## 흐름 그림 장 수와 초당 장 수.
static func river_frames() -> int:
	_load()
	return _river_frames


static func river_fps() -> float:
	_load()
	return _river_fps


## bridge.png (없으면 null). 줄 0 세로 다리, 줄 1 가로 다리, 열 = 끝 자리 x 4 + 너비 자리 (README).
static func bridge_texture() -> Texture2D:
	_load()
	return _bridge


## decor.png (없으면 null)와 그 안의 자리 (없으면 크기 0).
static func decor_texture() -> Texture2D:
	_load()
	return _decor


static func decor_rect(id: String) -> Rect2i:
	_load()
	return _decor_rects.get(id, Rect2i())


## anim.png (없으면 null).
static func anim_texture() -> Texture2D:
	_load()
	return _anim


## 움직이는 그림의 time초 때 장 자리 (offset은 칸마다 시작 장을 비키는 값). 없으면 크기 0.
static func anim_rect(id: String, time: float, offset: int = 0) -> Rect2i:
	_load()
	if not _anims.has(id):
		return Rect2i()
	var anim: Array = _anims[id]
	var first: Rect2i = anim[0]
	var frame: int = (int(time * float(anim[2])) + offset) % int(anim[1])
	return Rect2i(first.position + Vector2i(frame * first.size.x, 0), first.size)


## objects.png의 그림 (없으면 null).
static func objects_texture() -> Texture2D:
	_load()
	return _objects


## objects.png 안의 자리 (없으면 크기 0).
static func object_rect(id: String) -> Rect2i:
	_load()
	return _object_rects.get(id, Rect2i())


## 안개 시트 (가로 16장: 모양 = 안개 칸).
static func fog_sheet() -> Texture2D:
	if _fog == null and ResourceLoader.exists(SHEET_DIR + "fog.png"):
		_fog = load(SHEET_DIR + "fog.png")
	if _fog == null:
		_fog = ImageTexture.create_from_image(_placeholder("fog"))
	return _fog


static func _load() -> void:
	if not _textures.is_empty():
		return
	var rows: Dictionary = {}  # 시트 이름 → {줄 id: 줄 번호}
	var info_by_sheet: Dictionary = {}
	if FileAccess.file_exists(TILES_JSON):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TILES_JSON))
		if parsed is Dictionary:
			for sheet_name: String in parsed:
				var info: Dictionary = parsed[sheet_name]
				info_by_sheet[sheet_name] = info
				var ids: Dictionary = {}
				var list: Array = info.get("rows", [])
				for i: int in list.size():
					ids[String((list[i] as Dictionary).get("id", ""))] = i
				rows[sheet_name] = ids
	var sheets: Dictionary = {}
	for sheet_name: String in rows:
		if ResourceLoader.exists(SHEET_DIR + sheet_name):
			sheets[sheet_name] = load(SHEET_DIR + sheet_name)
	if sheets.has("ground.png"):
		_ground_texture = sheets["ground.png"]
		for id: String in rows["ground.png"]:
			_ground_rows[id] = [int(rows["ground.png"][id]) * TILE, int((info_by_sheet["ground.png"] as Dictionary).get("columns", 8))]
	if info_by_sheet.has("objects.png") and ResourceLoader.exists(SHEET_DIR + "objects.png"):
		_objects = load(SHEET_DIR + "objects.png")
		var rects: Dictionary = (info_by_sheet["objects.png"] as Dictionary).get("rects", {})
		for id: String in rects:
			var r: Array = rects[id]
			_object_rects[id] = Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
	if info_by_sheet.has("decor.png") and ResourceLoader.exists(SHEET_DIR + "decor.png"):
		_decor = load(SHEET_DIR + "decor.png")
		var decor_rects: Dictionary = (info_by_sheet["decor.png"] as Dictionary).get("rects", {})
		for id: String in decor_rects:
			var d: Array = decor_rects[id]
			_decor_rects[id] = Rect2i(int(d[0]), int(d[1]), int(d[2]), int(d[3]))
	if info_by_sheet.has("anim.png") and ResourceLoader.exists(SHEET_DIR + "anim.png"):
		_anim = load(SHEET_DIR + "anim.png")
		var anims: Dictionary = (info_by_sheet["anim.png"] as Dictionary).get("anims", {})
		for id: String in anims:
			var a: Dictionary = anims[id]
			var f: Array = a.get("frame", [0, 0, 0, 0])
			_anims[id] = [Rect2i(int(f[0]), int(f[1]), int(f[2]), int(f[3])), maxi(int(a.get("frames", 1)), 1), float(a.get("fps", 1))]
	if sheets.has("river.png"):
		_river_frames = int((info_by_sheet["river.png"] as Dictionary).get("frames", 1))
		_river_fps = float((info_by_sheet["river.png"] as Dictionary).get("fps", 6))
	if info_by_sheet.has("bridge.png") and ResourceLoader.exists(SHEET_DIR + "bridge.png"):
		_bridge = load(SHEET_DIR + "bridge.png")
	var placeholders: Dictionary = {}
	for layer: Array in LAYERS:
		var name: String = layer[0]
		var sheet_name: String = layer[1]
		for region: int in REGIONS:
			var id: String = String(layer[2][region]) if layer[2] is Array else String(layer[2])
			if sheets.has(sheet_name) and (rows[sheet_name] as Dictionary).has(id):
				_textures.append(sheets[sheet_name])
				_row_y.append(int(rows[sheet_name][id]) * TILE)
				_kinds.append(48 if sheet_name == "blocked.png" else (17 if sheet_name == "river.png" else 20))
				_variants.append(1)
				continue
			var key: String = id if PLACEHOLDERS.has(id) else (name if PLACEHOLDERS.has(name) else "")
			if key == "" and layer[2] is Array:
				for other: Variant in layer[2]:
					if PLACEHOLDERS.has(String(other)):
						key = String(other)
						break
			if key == "":
				_textures.append(null)
			else:
				if not placeholders.has(key):
					placeholders[key] = ImageTexture.create_from_image(_placeholder(key))
				_textures.append(placeholders[key])
			_row_y.append(0)
			_kinds.append(16)
			_variants.append(PLACEHOLDER_VARIANTS)


# ---------- 임시 그림 ----------

static func _hash(x: int, y: int, salt: int) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0xffff


static func _spec(name: String) -> Array:
	if not PLACEHOLDERS.has(name):
		return []
	return [name] + (PLACEHOLDERS[name] as Array)


## 네 모서리 값(칸 가운데 = 타일 모서리)을 이어 붙인 값. 0.5보다 크면 그 지형이다.
## 타일 가장자리에서는 흔들림이 0이라 이웃 타일과 선이 이어진다.
static func _field(mask: int, px: float, py: float, variant: int, rough: float) -> float:
	var u: float = (px + 0.5) / TILE
	var v: float = (py + 0.5) / TILE
	var tl: float = 1.0 if mask & 1 else 0.0
	var tr: float = 1.0 if mask & 2 else 0.0
	var bl: float = 1.0 if mask & 4 else 0.0
	var br: float = 1.0 if mask & 8 else 0.0
	var value: float = lerpf(lerpf(tl, tr, u), lerpf(bl, br, u), v)
	var wobble: float = sin(px * 0.9 + variant * 2.1) * 0.5 + sin(py * 0.7 + px * 0.3 + variant) * 0.5
	return value + wobble * rough * (4.0 * u * (1.0 - u)) * (4.0 * v * (1.0 - v))


## 안쪽인지 표 (타일 둘레 PAD점까지, 한 번 계산해 둔다). 타일 밖은 이웃 타일 몫이라 가장자리 값을 그대로 늘려 본다.
const PAD: int = 4
static var _inside_cache: Dictionary = {}


static func _inside(mask: int, x: int, y: int, variant: int, rough: float) -> bool:
	if mask == 15:
		return true
	var key: Vector3i = Vector3i(mask, variant, 1 if rough > 0.0 else 0)
	var grid: PackedByteArray = _inside_cache.get(key, PackedByteArray())
	var side: int = TILE + PAD * 2
	if grid.is_empty():
		grid.resize(side * side)
		for gy: int in side:
			for gx: int in side:
				var tx: int = gx - PAD
				var ty: int = gy - PAD
				var inside: bool
				if tx < 0 or ty < 0 or tx >= TILE or ty >= TILE:
					inside = _field(mask, clampi(tx, 0, TILE - 1), clampi(ty, 0, TILE - 1), variant, 0.0) > 0.5
				else:
					inside = _field(mask, tx, ty, variant, rough) > 0.5
				grid[gy * side + gx] = 1 if inside else 0
		_inside_cache[key] = grid
	x = clampi(x, -PAD, TILE + PAD - 1)
	y = clampi(y, -PAD, TILE + PAD - 1)
	return grid[(y + PAD) * side + x + PAD] == 1


## 점마다 모양 표시 (한 타일 모양·변형·거칠기마다 한 번 계산해 모든 땅이 함께 쓴다): 안쪽, 테두리(네 방향 이웃 중 바깥),
## 가장자리 근처(2점 안에 바깥), 남쪽 앞면(4점 아래가 바깥), 왼쪽 위 밝은 면, 그림자(바깥인데 왼쪽 위 2·3점이 안쪽).
const F_INSIDE: int = 1
const F_OUTLINE: int = 2
const F_NEAR: int = 4
const F_FACE: int = 8
const F_LIT: int = 16
const F_SHADOW: int = 32
static var _flag_cache: Dictionary = {}


static func _flags(mask: int, variant: int, rough: float) -> PackedByteArray:
	var key: Vector3i = Vector3i(mask, variant, 1 if rough > 0.0 else 0)
	if _flag_cache.has(key):
		return _flag_cache[key]
	var flags: PackedByteArray = PackedByteArray()
	flags.resize(TILE * TILE)
	for y: int in TILE:
		for x: int in TILE:
			var f: int = 0
			if _inside(mask, x, y, variant, rough):
				f |= F_INSIDE
				if not _inside(mask, x, y - 1, variant, rough) or not _inside(mask, x, y + 1, variant, rough) \
						or not _inside(mask, x - 1, y, variant, rough) or not _inside(mask, x + 1, y, variant, rough):
					f |= F_OUTLINE
				if not _inside(mask, x, y + 2, variant, rough) or not _inside(mask, x + 2, y, variant, rough) \
						or not _inside(mask, x - 2, y, variant, rough) or not _inside(mask, x, y - 2, variant, rough):
					f |= F_NEAR
				if not _inside(mask, x, y + 4, variant, rough):
					f |= F_FACE
				if not _inside(mask, x - 2, y - 2, variant, rough):
					f |= F_LIT
			elif _inside(mask, x - 2, y - 3, variant, rough):
				f |= F_SHADOW
			flags[y * TILE + x] = f
	_flag_cache[key] = flags
	return flags


static func _placeholder(name: String) -> Image:
	var image: Image
	if name == "fog":
		image = Image.create(TILE * 16, TILE, false, Image.FORMAT_RGBA8)
		for mask: int in 16:
			_paint_fog(image, mask)
		return image
	var spec: Array = _spec(name)
	image = Image.create(TILE * 16, TILE * PLACEHOLDER_VARIANTS, false, Image.FORMAT_RGBA8)
	if spec.is_empty():
		return image
	var edge: int = spec[1]
	var dark: Color = Color(String(spec[2]))
	var mid: Color = Color(String(spec[3]))
	var light: Color = Color(String(spec[4]))
	var rim: Color = Color(String(spec[5]))
	var face: Color = dark.darkened(0.15)
	var shadow: Color = Color(0.047, 0.04, 0.08, 0.4)
	var rough: float = 0.0 if edge == Edge.SOFT else 0.22
	var salt: int = name.hash() & 0xff
	var paved: bool = name.begins_with("paved")
	var road: bool = name == "road"
	for variant: int in PLACEHOLDER_VARIANTS:
		# 채우기 무늬 (점마다 어두운·밝은 점)
		var fills: Array[Color] = []
		var noises: PackedInt32Array = PackedInt32Array()
		fills.resize(TILE * TILE)
		noises.resize(TILE * TILE)
		for y: int in TILE:
			for x: int in TILE:
				var noise: int = _hash(x + variant * 37, y, salt)
				var fill: Color = mid
				if edge == Edge.WATER:
					if (noise >> 4) % 23 == 0:
						fill = light
					elif (noise >> 4) % 7 == 0:
						fill = dark
				else:
					match noise % 9:
						0, 1:
							fill = dark
						2:
							fill = light
				fills[y * TILE + x] = fill
				noises[y * TILE + x] = noise
		for mask: int in range(1, 16):
			var ox: int = mask * TILE
			var oy: int = variant * TILE
			var flags: PackedByteArray = PackedByteArray() if edge == Edge.SOFT else _flags(mask, variant, rough)
			for y: int in TILE:
				for x: int in TILE:
					var i: int = y * TILE + x
					var color: Color = fills[i]
					if edge == Edge.SOFT:
						# 땅끼리: 경계 둘레에 점점이 섞인다 (값에 점마다 다른 문턱을 준다).
						if mask != 15:
							var threshold: float = 0.5 + (float((noises[i] >> 3) % 16) / 15.0 - 0.5) * 0.45
							if _field(mask, x, y, variant, 0.0) <= threshold:
								continue
						image.set_pixel(ox + x, oy + y, color)
						continue
					var f: int = flags[i]
					if not (f & F_INSIDE):
						if edge == Edge.HIGH and (f & F_SHADOW):
							image.set_pixel(ox + x, oy + y, shadow)
						continue
					if f & F_OUTLINE:
						color = rim
					else:
						match edge:
							Edge.RIM:
								if f & F_NEAR:
									color = dark
								elif paved and ((x + (y / 8) * 6) % 12 == 0 or y % 8 == 0):
									color = dark  # 판석 이음매
								elif road and (x == 10 or x == 21) and noises[i] % 3 != 0:
									color = dark  # 바퀴 자국
							Edge.HIGH:
								if f & F_FACE:
									color = face if y % 3 != 0 else dark  # 남쪽 앞면
								elif f & F_LIT:
									color = light  # 왼쪽 위 밝은 가장자리
								elif noises[i] % 5 == 0:
									color = dark
								else:
									color = mid
							Edge.WATER:
								if f & F_NEAR:
									color = dark  # 물가 띠
					image.set_pixel(ox + x, oy + y, color)
	return image


## 안개: 안개 칸 쪽 1/4(16x16)은 꽉 차고, 밝은 칸 쪽으로 8점쯤 번진다 (점점이 엷어짐). 밝혀진 칸 속을 가리지 않게 가장자리만 덮는다.
static func _paint_fog(image: Image, mask: int) -> void:
	if mask == 0:
		return
	var half: int = TILE / 2
	for y: int in TILE:
		for x: int in TILE:
			var distance: float = 99.0
			for k: int in 4:
				if not (mask & (1 << k)):
					continue
				var qx: int = (k % 2) * half
				var qy: int = (k / 2) * half
				var dx: float = maxf(0.0, maxf(qx - x, x - (qx + half - 1)))
				var dy: float = maxf(0.0, maxf(qy - y, y - (qy + half - 1)))
				distance = minf(distance, Vector2(dx, dy).length())
			var alpha: float = clampf(1.0 - distance / 9.0, 0.0, 1.0)
			if alpha <= 0.0:
				continue
			if distance > 0.0:
				# 점점이 엷어지게 (도트 느낌): 2단계 알파
				var dither: float = float(((x * 3 + y * 5) % 4)) / 4.0
				alpha = 0.85 if alpha > 0.55 + dither * 0.3 else (0.45 if alpha > 0.2 + dither * 0.2 else 0.0)
				if alpha <= 0.0:
					continue
			image.set_pixel(mask * TILE + x, y, Color(FOG_COLOR, alpha))
