class_name ExploreBattleField
extends Node2D
## 탐색 전투 배경 (docs/art/explore_battle.md 2~3장): 겹 배경을 전투가 난 맵 칸의 지역과 지형으로 고른다 (BattleBackdrop).
## 하늘 → 먼 겹(실루엣) → 가운데 겹 → 싸우는 땅 → 앞 겹 순서. 먼 겹일수록 하늘색 쪽으로 흐리다 (대기 원근).
## 그림은 assets/tiles/explore_battle/ (README.md, backgrounds.json): 지역마다 변형별 다섯 겹(sky, far, ground, mid, front)과 땅 장식.
## 그 지역에 고른 변형이 없으면 base. 그림이 없으면 문서 3장과 맵 타일 색으로 그린 임시 겹이다 [임시].
## 땅은 한 번만 그린다. 싸움 흔적(핏자국), 앞 겹, 대기(먼지·안개·재)는 자식 층이 따로 그린다.
## 스킬바(아래 56px) 위가 전장이다 (640x304).

const SCREEN: Vector2 = Vector2(640, 304)
## 땅이 시작되는 높이 (그 위는 하늘과 먼 겹). 싸우는 들판(발)은 battle.gd FIELD_TOP 118부터다.
const HORIZON_Y: float = 96.0
const MAX_MARKS: int = 80
const ART_DIR: String = "res://assets/tiles/explore_battle/"
## 배경 종류(BattleBackdrop.Kind) → 그림 변형 이름.
const VARIANTS: Array[String] = ["base", "dense", "water", "red_river", "bridge", "ruins", "dunes", "rock", "scorched", "magic"]
## 땅 장식 수와 위쪽(먼 쪽)에 두는 작은 것. [임시]
const DECOR_COUNT: int = 26
const DECOR_SMALL: Array[String] = ["mark_trample", "mark_crack", "stone_a", "stone_b", "stone_c", "leaves", "shard"]
## 그림 배치 (backgrounds.json). 한 번만 읽는다.
static var _layout: Dictionary = {}

## 지역마다 색 (0 헬그림, 1 잃어버린 수도, 2 메르카나의 숲). 문서 3장, defense_battlefield.md 3장, 맵 타일 색표 (tools/explore_map_tiles/lib.js) [임시].
const PALETTES: Array[Dictionary] = [
	{ # 헬그림: 붉게 탁한 하늘, 날카로운 검은 바위산, 붉은 바위와 검은 돌
		"sky_top": Color("3a1a1e"), "sky_bottom": Color("a8583e"), "far": Color("4a2228"), "far_back": Color("6e3a34"),
		"mid": Color("221d29"), "mid_light": Color("3e3648"),
		"ground": [Color("3a1f1a"), Color("5a2e24"), Color("6e3a2c"), Color("7a4232"), Color("965540")],
		"path": [Color("221d29"), Color("2e2836"), Color("3e3648")],
		"accent": Color("e8582a"),
	},
	{ # 잃어버린 수도: 잿빛 하늘, 무너진 성벽과 탑, 깨진 돌길과 흙
		"sky_top": Color("4a4a56"), "sky_bottom": Color("a8a296"), "far": Color("5e5a60"), "far_back": Color("7e7a7c"),
		"mid": Color("4a4750"), "mid_light": Color("6a655f"),
		"ground": [Color("33271f"), Color("4a3a2b"), Color("5a5a34"), Color("74703f"), Color("8f8a45")],
		"path": [Color("4a4750"), Color("6a655f"), Color("8a8478")],
		"accent": Color("b04038"),
	},
	{ # 메르카나의 숲: 흐린 녹회색 하늘, 짙은 숲 실루엣, 올리브 풀과 흙길
		"sky_top": Color("4e5e5a"), "sky_bottom": Color("a8b49c"), "far": Color("3a4e44"), "far_back": Color("62766a"),
		"mid": Color("2a2a1e"), "mid_light": Color("3f4a29"),
		"ground": [Color("232a1c"), Color("323d24"), Color("45512c"), Color("5a6535"), Color("727a45")],
		"path": [Color("33271f"), Color("4a3a2b"), Color("64503a")],
		"accent": Color("e0a352"),
	},
]
## 땅을 바꾸는 종류의 땅 색 (어두움 → 밝음 5단).
const KIND_GROUNDS: Dictionary = {
	BattleBackdrop.Kind.DUNE: [Color("8a7048"), Color("a88a58"), Color("b0905a"), Color("c8a86a"), Color("d8ba7c")],
	BattleBackdrop.Kind.ROCK: [Color("2b2d33"), Color("4a4750"), Color("5a5650"), Color("6a655f"), Color("8a8478")],
	BattleBackdrop.Kind.SCORCHED: [Color("1a1618"), Color("2a2628"), Color("3a3532"), Color("4a423c"), Color("524a44")],
}
const COLOR_BLOOD: Array[Color] = [Color("3a0d10"), Color("5c1517"), Color("80221f")]
const COLOR_WATER: Array[Color] = [Color("1e3a52"), Color("2c5a7e"), Color("3a6f98"), Color("6a9ac0")]
const COLOR_RED_RIVER: Array[Color] = [Color("2a0a10"), Color("4a0e14"), Color("6e1418"), Color("c0301e")]
const COLOR_GLOW: Color = Color("c070f0")
## 지역마다 색 보정 (BattleGrade 셰이더 값, [임시]). 쓰지 않은 값은 셰이더 기본값.
const LOOKS: Array[Dictionary] = [
	{"saturation": 0.9, "contrast": 1.1, "brightness": 0.97, "shadow_tint": Color(0.2, 0.08, 0.14),
		"highlight_tint": Color(1.0, 0.74, 0.55), "highlight_amount": 0.16, "vignette": 0.5},
	{"saturation": 0.74, "contrast": 1.05, "brightness": 0.97, "shadow_tint": Color(0.14, 0.14, 0.2),
		"highlight_tint": Color(1.0, 0.9, 0.78), "highlight_amount": 0.1, "vignette": 0.45},
	{"saturation": 0.82, "contrast": 1.06, "brightness": 0.98, "shadow_tint": Color(0.12, 0.16, 0.2),
		"highlight_tint": Color(0.96, 0.98, 0.88), "highlight_amount": 0.08, "vignette": 0.45},
]

var region: int = 2
var kind: int = BattleBackdrop.Kind.PLAIN
var seed_value: int = 7
var _pal: Dictionary = PALETTES[2]
var _ground: Array = []
## 싸움 흔적: [자리, 크기, 시드, 생긴 시각]
var _marks: Array[Array] = []
var _time: float = 0.0
## 대기 알갱이: [x, y, 속도 x, 속도 y, 크기, 밝기]
var _motes: Array[Array] = []
var _marks_layer: Node2D
var _front_layer: Node2D
var _air_layer: Node2D
## 그림 겹 (이름 → Texture2D). 비어 있으면 임시 겹.
var _art: Dictionary = {}
var _decor_texture: Texture2D = null
var _decor_rects: Dictionary = {}


func _ready() -> void:
	_marks_layer = _make_layer("Marks", _draw_marks)
	move_child(_marks_layer, 0)
	_front_layer = _make_layer("Front", _draw_front)
	_air_layer = _make_layer("Air", _draw_air)
	BattleGrade.attach(self)
	setup({})


func _make_layer(layer_name: String, painter: Callable) -> Node2D:
	var layer: Node2D = Node2D.new()
	layer.name = layer_name
	layer.draw.connect(painter)
	add_child(layer)
	return layer


## 배경을 고른다 (BattleBackdrop.choose의 결과. 비어 있으면 숲 들판).
func setup(choice: Dictionary) -> void:
	region = clampi(int(choice.get("region", 2)), 0, 2)
	kind = int(choice.get("kind", BattleBackdrop.Kind.PLAIN))
	seed_value = int(choice.get("seed", 7))
	_pal = PALETTES[region]
	_ground = KIND_GROUNDS.get(kind, _pal["ground"])
	_load_art()
	_marks.clear()
	_set_look()
	_spawn_motes()
	queue_redraw()
	_marks_layer.queue_redraw()
	_front_layer.queue_redraw()


## 쓰러진 몬스터 자리에 핏자국 (싸움 흔적).
func add_mark(at: Vector2) -> void:
	if at.y < HORIZON_Y:
		return
	_marks.append([at, 3.0 + randf() * 3.0, randi(), _time])
	if _marks.size() > MAX_MARKS:
		_marks.pop_front()
	_marks_layer.queue_redraw()


## 고른 지역·변형의 그림 겹과 땅 장식을 읽는다 (없는 변형은 base).
func _load_art() -> void:
	_art.clear()
	_decor_texture = null
	_decor_rects.clear()
	if _layout.is_empty() and FileAccess.file_exists(ART_DIR + "backgrounds.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_DIR + "backgrounds.json"))
		if parsed is Dictionary:
			_layout = parsed
	if _layout.is_empty():
		return
	var region_name: String = BattleBackdrop.REGION_NAMES[region]
	var info: Dictionary = (_layout.get("regions", {}) as Dictionary).get(region_name, {})
	var variants: Dictionary = info.get("variants", {})
	var files: Dictionary = variants.get(VARIANTS[kind], variants.get("base", {}))
	for layer: String in ["sky", "far", "ground", "mid", "front"]:
		var path: String = ART_DIR + String(files.get(layer, ""))
		if files.has(layer) and ResourceLoader.exists(path):
			_art[layer] = load(path)
	var decor: Dictionary = (_layout.get("decor", {}) as Dictionary).get(region_name, {})
	if decor.has("file") and ResourceLoader.exists(ART_DIR + String(decor["file"])):
		_decor_texture = load(ART_DIR + String(decor["file"]))
		var rects: Dictionary = decor.get("rects", {})
		for id: String in rects:
			var d: Array = rects[id]
			_decor_rects[id] = Rect2i(int(d[0]), int(d[1]), int(d[2]), int(d[3]))


## 그림 겹 하나를 backgrounds.json layers의 y에 그린다 (가로 640, 좌우 이어짐).
func _draw_art_layer(canvas: CanvasItem, layer: String) -> void:
	if not _art.has(layer):
		return
	var y: float = float(((_layout.get("layers", {}) as Dictionary).get(layer, {}) as Dictionary).get("y", 0))
	canvas.draw_texture(_art[layer], Vector2(0, y))


## 땅 장식을 좌표 시드로 드문드문 (위쪽에는 작은 것, 아래쪽에는 큰 것. README).
func _draw_art_decor(rng: RandomNumberGenerator) -> void:
	if _decor_texture == null or _decor_rects.is_empty():
		return
	var ids: Array = _decor_rects.keys()
	var small: Array = []
	for id: Variant in ids:
		if DECOR_SMALL.has(String(id)):
			small.append(id)
	for i: int in DECOR_COUNT:
		var foot: Vector2 = Vector2(rng.randf_range(8.0, SCREEN.x - 8.0), rng.randf_range(124.0, 294.0))
		var pool: Array = small if foot.y < 180.0 and not small.is_empty() else ids
		var rect: Rect2i = _decor_rects[pool[rng.randi_range(0, pool.size() - 1)]]
		var top_left: Vector2 = Vector2(roundf(foot.x - floorf(rect.size.x * 0.5)), roundf(foot.y - rect.size.y))
		draw_texture_rect_region(_decor_texture, Rect2(top_left, rect.size), Rect2(rect))


func _set_look() -> void:
	var container: SubViewportContainer = get_viewport().get_parent() as SubViewportContainer if is_inside_tree() else null
	if container == null or not container.has_meta(&"battle_grade"):
		return
	var material: ShaderMaterial = container.get_meta(&"battle_grade")
	for key: String in LOOKS[region]:
		material.set_shader_parameter(key, LOOKS[region][key])


func _process(delta: float) -> void:
	_time += delta
	for mote: Array in _motes:
		mote[0] = fposmod(float(mote[0]) + float(mote[2]) * delta, SCREEN.x)
		mote[1] = float(mote[1]) + float(mote[3]) * delta
		if float(mote[1]) > SCREEN.y:
			mote[1] = HORIZON_Y - 40.0
		elif float(mote[1]) < 0.0:
			mote[1] = SCREEN.y - 10.0
	_air_layer.queue_redraw()


# ---------- 땅까지 (한 번만 그린다) ----------

func _draw() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	if not _art.is_empty():
		for layer: String in ["sky", "far", "ground", "mid"]:
			_draw_art_layer(self, layer)
		_draw_art_decor(rng)
		return
	_draw_sky(rng)
	_draw_far(rng)
	_draw_ground(rng)
	_draw_mid(rng)
	_draw_decals(rng)


func _draw_sky(rng: RandomNumberGenerator) -> void:
	var top: Color = _pal["sky_top"]
	var bottom: Color = _pal["sky_bottom"]
	for y: int in range(0, int(HORIZON_Y), 4):
		draw_rect(Rect2(0, y, SCREEN.x, 4), top.lerp(bottom, float(y) / HORIZON_Y))
	# 흐린 구름 띠 (빛은 왼쪽 위에서)
	for i: int in 7:
		var y: float = rng.randf_range(8.0, 60.0)
		var x: float = rng.randf_range(-80.0, SCREEN.x)
		var width: float = rng.randf_range(80.0, 220.0)
		var shade: Color = bottom.lightened(0.12) if rng.randf() < 0.5 else top.lerp(bottom, 0.3)
		draw_rect(Rect2(x, y, width, 2), Color(shade, 0.35))
		draw_rect(Rect2(x + 16.0, y + 2.0, width - 40.0, 1), Color(shade, 0.25))


## 먼 겹 두 줄: 뒤 줄은 더 흐리다. 지역마다 실루엣 모양이 다르다.
func _draw_far(rng: RandomNumberGenerator) -> void:
	var haze: Color = _pal["sky_bottom"]
	for row: int in 2:
		var color: Color = (_pal["far_back"] as Color) if row == 0 else (_pal["far"] as Color)
		if kind == BattleBackdrop.Kind.DUNE:
			color = (_ground[3] as Color) if row == 0 else (_ground[1] as Color)
		color = color.lerp(haze, 0.35 if row == 0 else 0.12)
		var base: float = HORIZON_Y - (14.0 if row == 0 else 4.0)
		var heights: PackedFloat32Array = _skyline(rng, row)
		for i: int in heights.size():
			var top: float = base - heights[i]
			draw_rect(Rect2(i * 2, top, 2, HORIZON_Y - top + 2.0), color)
		# 실루엣 윗변에 왼쪽 위 빛
		for i: int in range(0, heights.size() - 1):
			if heights[i] > heights[i + 1] + 1.0:
				draw_rect(Rect2(i * 2, base - heights[i], 2, 2), color.lightened(0.08))


## 실루엣 높이 (2px 기둥마다).
func _skyline(rng: RandomNumberGenerator, row: int) -> PackedFloat32Array:
	var count: int = int(SCREEN.x / 2.0) + 1
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(count)
	var phase: float = rng.randf() * TAU
	var scale: float = 1.0 if row == 0 else 0.7
	var style: int = region
	if kind == BattleBackdrop.Kind.DUNE:
		style = 3
	for i: int in count:
		var x: float = i * 2.0
		match style:
			0:  # 날카로운 바위산: 삼각 물결을 겹친다
				var a: float = absf(fposmod(x / 90.0 + phase, 2.0) - 1.0)
				var b: float = absf(fposmod(x / 37.0 + phase * 2.0, 2.0) - 1.0)
				heights[i] = (34.0 * (1.0 - a) + 12.0 * (1.0 - b)) * scale
			1:  # 무너진 성벽 줄 (낮은 벽, 흉벽 틈, 가끔 무너진 틈)
				heights[i] = (14.0 + 6.0 * sin(x / 70.0 + phase)) * scale
				if int(x / 6.0) % 2 == 0:
					heights[i] += 3.0
			2:  # 숲 줄: 낮은 굴곡 위에 뾰족한 나무 끝
				heights[i] = (16.0 + 6.0 * sin(x / 55.0 + phase)) * scale
			3:  # 모래 언덕: 부드러운 굴곡
				heights[i] = (12.0 + 9.0 * sin(x / 80.0 + phase) + 4.0 * sin(x / 23.0)) * scale
	if style == 1:
		# 탑과 무너진 틈
		for t: int in 5 + row * 2:
			var at: int = rng.randi_range(0, count - 1)
			var width: int = rng.randi_range(4, 9)
			var tall: float = rng.randf_range(14.0, 30.0) * scale
			var broken: bool = rng.randf() < 0.4
			for k: int in width:
				if at + k < count:
					heights[at + k] = maxf(heights[at + k], tall - (absf(k - width * 0.5) * 3.0 if broken else 0.0))
		for g: int in 3:
			var at: int = rng.randi_range(0, count - 1)
			for k: int in rng.randi_range(6, 14):
				if at + k < count:
					heights[at + k] *= 0.3
	elif style == 2:
		var i: int = 0
		while i < count:
			var width: int = rng.randi_range(3, 6)
			var tall: float = rng.randf_range(8.0, 20.0) * scale
			for k: int in width * 2:
				if i + k < count:
					heights[i + k] += tall * (1.0 - absf(k - width) / float(width))
			i += width + rng.randi_range(0, 2)
	return heights


## 싸우는 땅: 먼 쪽(위)은 하늘색 쪽으로 흐리고, 얼룩과 길, 종류마다 다른 바닥.
func _draw_ground(rng: RandomNumberGenerator) -> void:
	var g: Array = _ground
	var haze: Color = _pal["sky_bottom"]
	for y: int in range(int(HORIZON_Y), int(SCREEN.y), 4):
		var depth: float = clampf((y - HORIZON_Y) / (SCREEN.y - HORIZON_Y), 0.0, 1.0)
		var color: Color = (g[2] as Color).lerp(g[1], depth * 0.6).lerp(haze, (1.0 - depth) * 0.25 * (1.0 - depth))
		draw_rect(Rect2(0, y, SCREEN.x, 4), color)
	# 얼룩 (짓밟힌 땅): 밝고 어두운 덩이
	for i: int in 140:
		var at: Vector2 = Vector2(rng.randf_range(-20.0, SCREEN.x), rng.randf_range(HORIZON_Y + 2.0, SCREEN.y))
		var depth: float = (at.y - HORIZON_Y) / (SCREEN.y - HORIZON_Y)
		var width: float = rng.randf_range(6.0, 26.0) * (0.5 + depth)
		var shade: Color = g[3] if rng.randf() < 0.5 else g[0]
		_blob(at, width, maxf(1.0, width * 0.22), Color(shade, 0.35 + 0.2 * depth), rng)
	match kind:
		BattleBackdrop.Kind.MAGIC, BattleBackdrop.Kind.RUIN:
			_draw_paving(rng)
		BattleBackdrop.Kind.BRIDGE:
			_draw_bridge_deck(rng)
		BattleBackdrop.Kind.DUNE:
			for i: int in 26:
				var y: float = rng.randf_range(HORIZON_Y + 6.0, SCREEN.y)
				var x: float = rng.randf_range(-40.0, SCREEN.x)
				draw_rect(Rect2(x, y, rng.randf_range(30.0, 90.0), 1), Color(g[4], 0.5))
				draw_rect(Rect2(x + 4.0, y + 1.0, rng.randf_range(20.0, 60.0), 1), Color(g[0], 0.35))
		BattleBackdrop.Kind.SCORCHED:
			for i: int in 30:
				_blob(Vector2(rng.randf_range(0, SCREEN.x), rng.randf_range(HORIZON_Y + 8.0, SCREEN.y)),
						rng.randf_range(10.0, 34.0), rng.randf_range(3.0, 8.0), Color("141216", 0.45), rng)
			for i: int in 18:
				draw_rect(Rect2(rng.randf_range(0, SCREEN.x), rng.randf_range(HORIZON_Y + 8.0, SCREEN.y), 2, 1), Color(_pal["accent"], 0.5))
		_:
			# 흙길 띠 (지역의 길 색, 구불구불)
			if kind == BattleBackdrop.Kind.PLAIN or kind == BattleBackdrop.Kind.FOREST:
				_draw_path(rng)
	# 물가: 먼 쪽에 물 띠
	if kind == BattleBackdrop.Kind.WATER or kind == BattleBackdrop.Kind.RED_RIVER or kind == BattleBackdrop.Kind.BRIDGE:
		_draw_river_band(rng)


func _draw_path(rng: RandomNumberGenerator) -> void:
	var path: Array = _pal["path"]
	var center: float = rng.randf_range(170.0, 250.0)
	var phase: float = rng.randf() * TAU
	for x: int in range(0, int(SCREEN.x), 2):
		var y: float = center + 16.0 * sin(x / 120.0 + phase)
		var half: float = 13.0 + 3.0 * sin(x / 41.0 + phase * 2.0)
		draw_rect(Rect2(x, y - half, 2, half * 2.0), Color(path[1], 0.55))
		draw_rect(Rect2(x, y - half, 2, 1), Color(path[0], 0.5))
		draw_rect(Rect2(x, y + half - 1.0, 2, 1), Color(path[2], 0.35))
	# 바퀴 자국
	for k: int in [-5, 5]:
		for x: int in range(0, int(SCREEN.x), 3):
			if rng.randf() < 0.7:
				var y: float = center + 16.0 * sin(x / 120.0 + phase) + k
				draw_rect(Rect2(x, y, 3, 1), Color(path[0], 0.4))


## 돌바닥 (무너진 건물 바닥, 마법 건물 광장): 원근으로 줄이 아래로 갈수록 넓다. 깨진 곳은 흙이 보인다.
func _draw_paving(rng: RandomNumberGenerator) -> void:
	var stones: Array = _pal["path"]
	var y: float = HORIZON_Y + 6.0
	var row: int = 0
	while y < SCREEN.y:
		var height: float = 6.0 + (y - HORIZON_Y) * 0.06
		var width: float = height * 2.4
		var x: float = -fmod(row * width * 0.5, width)
		while x < SCREEN.x:
			if rng.randf() < 0.6:
				var shade: Color = stones[rng.randi_range(0, 1)]
				draw_rect(Rect2(x + 1.0, y + 1.0, width - 2.0, height - 2.0), Color(shade, 0.3))
				draw_rect(Rect2(x + 1.0, y + 1.0, width - 2.0, 1), Color(stones[2], 0.18))
				if kind == BattleBackdrop.Kind.MAGIC and rng.randf() < 0.06:
					draw_rect(Rect2(x + width * 0.3, y + height * 0.5, width * 0.4, 1), Color(COLOR_GLOW, 0.5))
			x += width
		y += height
		row += 1


## 다리 위: 검은 돌(헬그림)이나 돌(수도) 판석 바닥과 먼 쪽 난간, 앞 난간은 앞 겹이 그린다.
func _draw_bridge_deck(rng: RandomNumberGenerator) -> void:
	var stones: Array = _pal["path"]
	var deck_top: float = HORIZON_Y + 18.0
	draw_rect(Rect2(0, deck_top, SCREEN.x, SCREEN.y - deck_top), stones[0])
	var y: float = deck_top
	while y < SCREEN.y:
		var height: float = 7.0 + (y - deck_top) * 0.05
		var x: float = -rng.randf_range(0.0, 20.0)
		while x < SCREEN.x:
			var width: float = rng.randf_range(16.0, 30.0)
			draw_rect(Rect2(x + 1.0, y + 1.0, width - 1.0, height - 1.0), (stones[1] as Color).lerp(stones[0], rng.randf_range(0.2, 0.6)))
			x += width
		y += height
	# 먼 쪽 난간 (기둥과 손잡이)
	draw_rect(Rect2(0, deck_top - 8.0, SCREEN.x, 3), (stones[2] as Color).lightened(0.05))
	draw_rect(Rect2(0, deck_top - 1.0, SCREEN.x, 2), stones[0])
	for x: int in range(6, int(SCREEN.x), 28):
		draw_rect(Rect2(x, deck_top - 10.0, 5, 10), stones[1])
		draw_rect(Rect2(x, deck_top - 10.0, 5, 1), (stones[2] as Color).lightened(0.12))


## 물 띠: 땅이 시작되는 곳 바로 앞(싸우는 들판 뒤)에 강이 흐른다. 물가 돌과 젖은 테두리.
func _draw_river_band(rng: RandomNumberGenerator) -> void:
	var water: Array = COLOR_RED_RIVER if (kind == BattleBackdrop.Kind.RED_RIVER or region == 0) else COLOR_WATER
	var top: float = HORIZON_Y - 2.0
	var bottom: float = HORIZON_Y + 14.0 if kind != BattleBackdrop.Kind.BRIDGE else HORIZON_Y + 10.0
	for x: int in range(0, int(SCREEN.x), 2):
		var wobble: float = 1.5 * sin(x / 23.0 + seed_value)
		draw_rect(Rect2(x, top, 2, bottom - top + wobble), water[1])
		draw_rect(Rect2(x, top, 2, 2), water[0])
	for i: int in 30:
		var at: Vector2 = Vector2(rng.randf_range(0, SCREEN.x), rng.randf_range(top + 3.0, bottom - 2.0))
		draw_rect(Rect2(at, Vector2(rng.randf_range(4.0, 12.0), 1)), Color(water[3], 0.5))
	# 물가 돌 (가까운 쪽)
	var shore: Array = _pal["path"]
	for x: int in range(0, int(SCREEN.x), 5):
		var y: float = bottom + 1.5 * sin(x / 23.0 + seed_value)
		draw_rect(Rect2(x, y - 1.0, rng.randi_range(3, 6), rng.randi_range(2, 3)), shore[rng.randi_range(0, 2)])


## 가운데 겹: 땅 뒤쪽 끝에 서는 큰 것들 (나무 줄기, 부서진 벽, 마법 건물, 바위, 탄 그루터기).
func _draw_mid(rng: RandomNumberGenerator) -> void:
	var dark: Color = _pal["mid"]
	var light: Color = _pal["mid_light"]
	var haze: Color = _pal["sky_bottom"]
	dark = dark.lerp(haze, 0.15)
	light = light.lerp(haze, 0.15)
	if kind == BattleBackdrop.Kind.WATER or kind == BattleBackdrop.Kind.RED_RIVER or kind == BattleBackdrop.Kind.BRIDGE:
		return
	var feet: float = HORIZON_Y + 4.0
	match kind:
		BattleBackdrop.Kind.FOREST:
			_draw_trunks(rng, 16, feet, dark, light)
			# 잎 지붕 (화면 위를 덮는다)
			var canopy: Color = (_pal["far"] as Color).darkened(0.35)
			for x: int in range(-20, int(SCREEN.x) + 20, 14):
				_blob(Vector2(x + rng.randf_range(-6.0, 6.0), rng.randf_range(0.0, 10.0)), rng.randf_range(30.0, 50.0), rng.randf_range(14.0, 26.0), canopy, rng)
		BattleBackdrop.Kind.RUIN:
			_draw_broken_walls(rng, 7, feet, dark, light)
		BattleBackdrop.Kind.MAGIC:
			_draw_magic_buildings(rng, feet)
		BattleBackdrop.Kind.ROCK:
			for i: int in 8:
				var x: float = rng.randf_range(-20.0, SCREEN.x)
				var width: float = rng.randf_range(30.0, 70.0)
				var tall: float = rng.randf_range(14.0, 34.0)
				_draw_rock(Vector2(x, feet), width, tall, dark, light, rng)
		BattleBackdrop.Kind.SCORCHED:
			for i: int in 6:
				var x: float = rng.randf_range(0, SCREEN.x)
				var tall: float = rng.randf_range(10.0, 26.0)
				draw_rect(Rect2(x, feet - tall, 4, tall), Color("141216"))
				draw_rect(Rect2(x - 3.0, feet - tall * 0.6, 3, 1), Color("141216"))
				draw_rect(Rect2(x + 4.0, feet - tall * 0.8, 4, 1), Color("141216"))
		BattleBackdrop.Kind.DUNE:
			pass
		_:
			# 들판: 지역마다 드문드문
			match region:
				0:
					for i: int in 4:
						_draw_rock(Vector2(rng.randf_range(0, SCREEN.x), feet), rng.randf_range(16.0, 34.0), rng.randf_range(10.0, 22.0), dark, light, rng)
				1:
					_draw_broken_walls(rng, 3, feet, dark, light)
				2:
					_draw_trunks(rng, 4, feet, dark, light)


func _draw_trunks(rng: RandomNumberGenerator, count: int, feet: float, dark: Color, light: Color) -> void:
	for i: int in count:
		var x: float = rng.randf_range(-10.0, SCREEN.x)
		var width: float = rng.randf_range(7.0, 14.0)
		var base: float = feet + rng.randf_range(-4.0, 4.0)
		draw_rect(Rect2(x, 0, width, base), dark)
		draw_rect(Rect2(x, 0, 2, base), light)
		# 뿌리와 잎 덩이 (화면 위에서 잘린다)
		draw_rect(Rect2(x - 3.0, base - 3.0, width + 6.0, 3), dark)
		for k: int in 3:
			var leaf: Vector2 = Vector2(x + rng.randf_range(-24.0, 10.0), rng.randf_range(-10.0, 24.0))
			_blob(leaf, rng.randf_range(20.0, 40.0), rng.randf_range(8.0, 14.0), (_pal["far"] as Color).darkened(0.25), rng)


func _draw_broken_walls(rng: RandomNumberGenerator, count: int, feet: float, dark: Color, light: Color) -> void:
	for i: int in count:
		var x: float = rng.randf_range(-20.0, SCREEN.x)
		var width: float = rng.randf_range(24.0, 60.0)
		var tall: float = rng.randf_range(16.0, 38.0)
		# 윗변이 무너져 들쭉날쭉
		for k: int in range(0, int(width), 3):
			var top: float = feet - tall + absf(sin(k * 0.37 + i)) * 10.0 + (k * 0.3 if rng.randf() < 0.3 else 0.0)
			draw_rect(Rect2(x + k, top, 3, feet - top), dark)
			draw_rect(Rect2(x + k, top, 3, 1), light)
		# 벽돌 줄과 창 구멍
		for row: int in range(int(feet - tall + 12.0), int(feet), 6):
			draw_rect(Rect2(x, row, width, 1), Color(light, 0.25))
		if width > 36.0:
			draw_rect(Rect2(x + width * 0.4, feet - tall + 14.0, 6, 9), (_pal["sky_bottom"] as Color).darkened(0.3))
		# 돌 더미
		_blob(Vector2(x + width, feet), rng.randf_range(10.0, 20.0), 3.0, dark, rng)


func _draw_magic_buildings(rng: RandomNumberGenerator, feet: float) -> void:
	var wall: Color = Color("38284c").lerp(_pal["sky_bottom"], 0.12)
	var roof: Color = Color("241a33")
	for i: int in 5:
		var x: float = rng.randf_range(-20.0, SCREEN.x)
		var width: float = rng.randf_range(30.0, 56.0)
		var tall: float = rng.randf_range(22.0, 44.0)
		draw_rect(Rect2(x, feet - tall, width, tall), wall)
		draw_rect(Rect2(x - 2.0, feet - tall - 4.0, width + 4.0, 4), roof)
		# 뾰족한 탑
		var tower: float = x + width * rng.randf_range(0.2, 0.7)
		for k: int in 8:
			draw_rect(Rect2(tower + k, feet - tall - 20.0 + absf(k - 3.5) * 4.0, 1, 20.0 - absf(k - 3.5) * 4.0), roof)
		# 빛나는 창
		for k: int in range(int(x) + 5, int(x + width) - 4, 9):
			draw_rect(Rect2(k, feet - tall * 0.6, 2, 5), Color(COLOR_GLOW, 0.8))


func _draw_rock(foot: Vector2, width: float, tall: float, dark: Color, light: Color, rng: RandomNumberGenerator) -> void:
	for k: int in range(0, int(width), 2):
		var t: float = float(k) / width
		var top: float = foot.y - tall * (1.0 - absf(t - 0.45) * 1.7) - rng.randf_range(0.0, 3.0)
		if top >= foot.y:
			continue
		draw_rect(Rect2(foot.x + k, top, 2, foot.y - top), dark)
		if t < 0.45:
			draw_rect(Rect2(foot.x + k, top, 2, 2), light)


## 땅 장식 (대비를 낮게): 돌, 부러진 무기, 뼈, 풀포기.
func _draw_decals(rng: RandomNumberGenerator) -> void:
	var g: Array = _ground
	for i: int in 50:
		var at: Vector2 = Vector2(rng.randf_range(0, SCREEN.x), rng.randf_range(HORIZON_Y + 16.0, SCREEN.y - 6.0))
		var pick: float = rng.randf()
		if pick < 0.4:
			# 돌
			draw_rect(Rect2(at, Vector2(rng.randi_range(2, 5), 2)), Color(g[4], 0.55))
			draw_rect(Rect2(at + Vector2(0, 2), Vector2(rng.randi_range(2, 5), 1)), Color(g[0], 0.5))
		elif pick < 0.7:
			# 풀포기 (숲·수도) / 마른 덤불
			var tuft: Color = (g[4] as Color).lightened(0.05) if region != 0 else (g[0] as Color)
			draw_rect(Rect2(at, Vector2(1, 3)), Color(tuft, 0.6))
			draw_rect(Rect2(at + Vector2(2, -1), Vector2(1, 4)), Color(tuft, 0.6))
			draw_rect(Rect2(at + Vector2(4, 0), Vector2(1, 3)), Color(tuft, 0.5))
		elif pick < 0.85:
			# 꽂힌 칼·부러진 창
			draw_rect(Rect2(at, Vector2(1, 7)), Color("8a909a", 0.55))
			draw_rect(Rect2(at + Vector2(-1, 1), Vector2(3, 1)), Color("5e452c", 0.6))
		else:
			# 뼈
			draw_rect(Rect2(at, Vector2(5, 1)), Color("c8c0aa", 0.45))
			draw_rect(Rect2(at + Vector2(-1, -1), Vector2(2, 3)), Color("c8c0aa", 0.4))


func _blob(center: Vector2, width: float, height: float, color: Color, rng: RandomNumberGenerator) -> void:
	var rows: int = maxi(1, int(height))
	for r: int in rows:
		var t: float = (r + 0.5) / rows * 2.0 - 1.0
		var w: float = width * sqrt(maxf(0.0, 1.0 - t * t)) * rng.randf_range(0.8, 1.0)
		draw_rect(Rect2((center.x - w * 0.5), center.y - height * 0.5 + r, w, 1), color)


# ---------- 자식 층 ----------

## 싸움 흔적: 쓰러진 자리의 핏자국. 오래되면 옅어진다.
func _draw_marks() -> void:
	for mark: Array in _marks:
		var at: Vector2 = mark[0]
		var size: float = mark[1]
		var age: float = _time - float(mark[3])
		var alpha: float = clampf(1.0 - age / 90.0, 0.35, 0.8)
		var h: int = int(mark[2])
		_marks_layer.draw_rect(Rect2(at + Vector2(-size, -1), Vector2(size * 2.0, 2)), Color(COLOR_BLOOD[1], alpha))
		_marks_layer.draw_rect(Rect2(at + Vector2(-size * 0.5, -2), Vector2(size, 1)), Color(COLOR_BLOOD[0], alpha))
		for k: int in 3:
			var drop: Vector2 = at + Vector2(float((h >> (k * 4)) % 13) - 6.0, float((h >> (k * 4 + 2)) % 5) - 2.0)
			_marks_layer.draw_rect(Rect2(drop, Vector2(1, 1)), Color(COLOR_BLOOD[2], alpha))


## 앞 겹: 화면 맨 아래의 풀·돌 (대비가 낮고 작게. 싸우는 이를 가리지 않는다). 다리 위면 앞 난간.
func _draw_front() -> void:
	if not _art.is_empty():
		_draw_art_layer(_front_layer, "front")
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 99
	var color: Color = (_ground[0] as Color).darkened(0.2)
	if kind == BattleBackdrop.Kind.BRIDGE:
		var stones: Array = _pal["path"]
		_front_layer.draw_rect(Rect2(0, SCREEN.y - 5.0, SCREEN.x, 5), Color(stones[0], 0.9))
		_front_layer.draw_rect(Rect2(0, SCREEN.y - 5.0, SCREEN.x, 1), Color(stones[2], 0.8))
		return
	for x: int in range(0, int(SCREEN.x), 3):
		var tall: float = rng.randf_range(1.0, 6.0) if rng.randf() < 0.6 else 1.0
		_front_layer.draw_rect(Rect2(x, SCREEN.y - tall, 2, tall), Color(color, 0.85))


## 대기: 지역마다 먼지(수도), 엷은 안개와 빛 알갱이(숲), 재와 불티(헬그림·불탄 땅). 마법 건물은 창이 깜빡인다.
func _spawn_motes() -> void:
	_motes.clear()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 7
	for i: int in 40:
		var falling: bool = region == 0 or kind == BattleBackdrop.Kind.SCORCHED
		_motes.append([rng.randf_range(0, SCREEN.x), rng.randf_range(0, SCREEN.y), rng.randf_range(4.0, 14.0),
				rng.randf_range(2.0, 7.0) if falling else rng.randf_range(-2.0, 2.0), 1.0 if rng.randf() < 0.8 else 2.0,
				rng.randf_range(0.2, 0.5)])


func _draw_air() -> void:
	var ash: bool = region == 0 or kind == BattleBackdrop.Kind.SCORCHED
	var mote_color: Color = Color("8c847a") if ash else (Color("e6e0c8") if region == 2 else Color("b8ab92"))
	for i: int in _motes.size():
		var mote: Array = _motes[i]
		var color: Color = mote_color
		if ash and i % 6 == 0:
			color = (_pal["accent"] as Color) if region == 0 else Color("f5a547")
		var size: float = mote[4]
		_air_layer.draw_rect(Rect2(Vector2(mote[0], mote[1]).round(), Vector2(size, size)), Color(color, float(mote[5])))
	# 숲·물가: 땅 위로 흐르는 옅은 안개 띠
	if region == 2 or kind == BattleBackdrop.Kind.WATER or kind == BattleBackdrop.Kind.FOREST:
		for band: int in 3:
			var y: float = HORIZON_Y + 4.0 + band * 26.0
			var shift: float = fposmod(_time * (4.0 + band * 2.0) + band * 210.0, SCREEN.x + 300.0) - 300.0
			_air_layer.draw_rect(Rect2(shift, y, 260, 6), Color(_pal["sky_bottom"], 0.07))
			_air_layer.draw_rect(Rect2(shift + 40.0, y + 6.0, 180, 3), Color(_pal["sky_bottom"], 0.05))
	# 불탄 땅·헬그림: 먼 연기 기둥
	if kind == BattleBackdrop.Kind.SCORCHED or (region == 0 and kind == BattleBackdrop.Kind.PLAIN):
		for k: int in 2:
			var x: float = 140.0 + k * 330.0 + float(seed_value % 60)
			for s: int in 8:
				var rise: float = fposmod(_time * 6.0 + s * 12.0, 96.0)
				_air_layer.draw_rect(Rect2(x + sin(rise * 0.08 + k) * 6.0 - 6.0 - rise * 0.15, HORIZON_Y - rise, 12.0 + rise * 0.3, 6),
						Color("2a2628", 0.18 * (1.0 - rise / 96.0)))
