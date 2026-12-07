class_name BattleGround
## 디펜스 들판 바닥 (docs/art/defense_battlefield.md 4-2의 1번). 처음 한 번 그림(Image)으로 구워 두고 그대로 그린다.
## 그림은 도트 작업 세션이 그린 전장 타일이다 (`assets/tiles/battlefield/`, 넘김 노트 battlefield_art_handoff.md):
##  1. 풀 타일(ground.png 0줄)의 변형 4가지를 칸마다 섞어 깐다.
##  2. 흙 무게(몬스터 길 + 노이즈)가 높은 곳에 흙·진흙 타일 무늬를 칠하고, 그 둘레는 짓밟힌 풀 타일로 잇는다.
##     몬스터가 숲 길(FortressArt.FOREST_PATHS)에서 내려오는 곳이 흙이다. 들판에는 짓밟힌 풀 덩이(patches.png)를 드문드문 얹는다.
##  3. 연기 기둥 자리(BattleAtmosphere.SMOKE_SOURCES)에 불탄 땅 덩이(patches.png 3줄)와 그을음을 둔다.
##  4. 바닥 장식(decals.png)을 씨앗값으로 고정해 흩뿌린다 (돌리지 않고 좌우만 뒤집는다).
##  5. 성벽 바로 앞(SHADE_HEIGHT)은 성벽 쪽으로 갈수록 어두워진다.
## 자리와 개수는 모두 [임시].

const TOP: int = 0
const SEED: int = 7319
const TILE: int = 16

const GROUND: Texture2D = preload("res://assets/tiles/battlefield/ground.png")
const PATCHES: Texture2D = preload("res://assets/tiles/battlefield/patches.png")
const DECALS: Texture2D = preload("res://assets/tiles/battlefield/decals.png")
const DECALS_JSON: String = "res://assets/tiles/battlefield/decals.json"
## ground.png 줄 (넘김 노트 1).
const ROW_GRASS: int = 0
const ROW_TRAMPLED: int = 1
const ROW_DIRT: int = 2
const ROW_MUD: int = 3
## 흙 무게 문턱 [임시]: 이 위는 흙, MUD_AT 위는 진흙, 흙 문턱 아래 TRAMPLED_BAND만큼은 짓밟힌 풀.
const DIRT_AT: float = 0.5
const MUD_AT: float = 0.98
const TRAMPLED_BAND: float = 0.07
## patches.png: 칸 64x40, 줄 0 흙 / 1 진흙 / 2 짓밟힌 풀, 가로 4칸 = 큰 것부터 작은 것.
const PATCH_CELL: Vector2i = Vector2i(64, 40)
const PATCH_DIRT: int = 0
const PATCH_MUD: int = 1
const PATCH_TRAMPLED: int = 2
const PATCH_BURNT: int = 3

## 성벽 앞 그늘: 높이(px)와 가장 어두울 때 비율.
const SHADE_HEIGHT: float = 80.0
const SHADE_MAX: float = 0.3
const SHADE_COLOR: Color = Color("0c0a14")

## 장식 이름과 흩뿌릴 개수 [임시]. 피는 쓰러진 자리에 따로 남기므로 바닥에는 조금만 둔다.
const DECAL_COUNTS: Dictionary = {
	"rock_big": 5, "rock_mid": 9, "rock_small": 16, "rock_mossy": 4, "pebbles": 14,
	"arrow_broken_a": 6, "arrow_broken_b": 6, "arrow_stuck": 5, "spear_broken": 3, "shield_fallen": 2,
	"banner_scrap": 2, "skull": 2, "bones": 3, "blood_drops": 3, "blood_smear": 2, "crater": 2,
}

static var _texture: ImageTexture = null
static var _decals: Dictionary = {}


static func get_texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(_bake())
	return _texture


## 장식 이름 → {rect: Rect2i, origin: Vector2} (decals.json). 전투 흔적(핏자국, 박힌 화살)도 쓴다.
static func get_decals() -> Dictionary:
	if _decals.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DECALS_JSON))
		if data is Dictionary:
			for name: String in data:
				var r: Array = data[name]["rect"]
				var o: Array = data[name]["origin"]
				_decals[name] = {"rect": Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])), "origin": Vector2(o[0], o[1])}
	return _decals


## 몬스터 길이 지나는 가로 자리. 숲 길이 숲 가장자리에서 기울기를 줄이며 성벽 쪽으로 내려온다.
static func path_x(path: Vector2, y: float) -> float:
	var edge_y: float = FortressArt.forest_edge_y(path.x)
	var px: float = FortressArt.forest_path_x(path, minf(y, edge_y))
	if y > edge_y:
		px += path.y * 0.35 * (edge_y - y) + 6.0 * sin(y * 0.045 + path.x)
	return px


## 몬스터 길(흙)이 얼마나 가까운지 (0~1). 아래로 갈수록 넓어진다.
static func _path_weight(x: float, y: float) -> float:
	var best: float = 0.0
	for path: Vector2 in FortressArt.FOREST_PATHS:
		var edge_y: float = FortressArt.forest_edge_y(path.x)
		var half: float = 7.0 + maxf(y - edge_y, 0.0) * 0.09
		best = maxf(best, clampf(1.0 - absf(x - path_x(path, y)) / half, 0.0, 1.0))
	return best


static func _image(texture: Texture2D) -> Image:
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image


static func _bake() -> Image:
	var width: int = Battlefield.SCREEN_WIDTH
	var height: int = Battlefield.WALL_TOP - TOP
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	var ground: Image = _image(GROUND)
	var patches: Image = _image(PATCHES)
	var decals: Image = _image(DECALS)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	# 1. 풀 타일: 칸마다 변형을 고른다.
	for ty: int in ceili(float(height) / TILE):
		for tx: int in ceili(float(width) / TILE):
			var variant: int = rng.randi_range(0, 3)
			image.blit_rect(ground, Rect2i(variant * TILE, ROW_GRASS * TILE, TILE, TILE), Vector2i(tx * TILE, ty * TILE))
	var big: FastNoiseLite = FastNoiseLite.new()
	big.seed = SEED
	big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	big.frequency = 0.012
	big.fractal_octaves = 3
	var fine: FastNoiseLite = FastNoiseLite.new()
	fine.seed = SEED + 1
	fine.frequency = 0.08
	# 2. 흙 무게 (몬스터 길 + 큰 노이즈 + 고운 결): 높으면 흙 타일, 더 높으면 진흙 타일, 흙 가장자리 둘레는 짓밟힌 풀 타일.
	#    덩이 그림을 겹쳐 얹으면 테두리가 겹겹이 보여서, 무게로 정한 자리에 타일 무늬를 그대로 칠한다.
	var weight: PackedFloat32Array = PackedFloat32Array()
	weight.resize(width * height)
	for y: int in height:
		for x: int in width:
			var wy: float = y + TOP
			weight[y * width + x] = 0.28 + big.get_noise_2d(x, wy) * 0.5 + _path_weight(x, wy) * 0.55 + fine.get_noise_2d(x, wy) * 0.1
	var cell_variant: PackedInt32Array = PackedInt32Array()
	var cells_x: int = ceili(float(width) / TILE)
	for i: int in cells_x * ceili(float(height) / TILE):
		cell_variant.append(rng.randi_range(0, 3))
	for y: int in height:
		for x: int in width:
			var w: float = weight[y * width + x]
			if w < DIRT_AT - TRAMPLED_BAND:
				continue
			var row: int = ROW_TRAMPLED
			if w >= MUD_AT:
				row = ROW_MUD
			elif w >= DIRT_AT:
				row = ROW_DIRT
			@warning_ignore("integer_division")
			var variant: int = cell_variant[(y / TILE) * cells_x + x / TILE]
			var color: Color = ground.get_pixel(variant * TILE + x % TILE, row * TILE + y % TILE)
			# 흙 가장자리 1px 남짓은 어둡게 (밟혀 꺼진 턱).
			if row != ROW_TRAMPLED and w < DIRT_AT + 0.025:
				color = color.darkened(0.25)
			image.set_pixel(x, y, color)
	# 2-1. 흙 밖의 들판에 짓밟힌 풀 덩이를 드문드문 (겹치지 않게 넓게 띄운다).
	for gy: int in range(10, height - 10, 34):
		for gx: int in range(10, width - 10, 46):
			var p: Vector2 = Vector2(gx + rng.randf_range(-10, 10), gy + rng.randf_range(-8, 8))
			if weight[int(p.y) * width + int(p.x)] < DIRT_AT - TRAMPLED_BAND - 0.08 and rng.randf() < 0.4:
				_patch(image, patches, PATCH_TRAMPLED, rng.randi_range(2, 3), p, rng)
	# 3. 연기 기둥 자리: 가장자리가 흐려지는 불탄 땅 덩이(큰 것)를 깔고 그을음을 얹는다.
	for source: Vector2 in BattleAtmosphere.SMOKE_SOURCES:
		_patch(image, patches, PATCH_BURNT, 0, source - Vector2(0, TOP), rng)
		_decal(image, decals, "scorch", source - Vector2(0, TOP), false)
	# 4. 장식.
	for name: String in DECAL_COUNTS:
		for i: int in int(DECAL_COUNTS[name]):
			var p: Vector2 = Vector2(rng.randf_range(6, width - 6), rng.randf_range(FortressArt.forest_edge_y(320) - TOP, height - 6))
			_decal(image, decals, name, p, rng.randf() < 0.5)
	# 5. 성벽 앞 그늘: 성벽 앞면(보루 앞이면 보루 앞면, FortressArt.wall_front_y)에서 위로 SHADE_HEIGHT.
	for x: int in width:
		var front: float = FortressArt.wall_front_y(x + 0.5)
		for y: int in height:
			var shade: float = clampf((y + TOP - (front - SHADE_HEIGHT)) / SHADE_HEIGHT, 0.0, 1.0)
			shade = shade * shade * SHADE_MAX
			if shade <= 0.0:
				continue
			image.set_pixel(x, y, image.get_pixel(x, y).lerp(SHADE_COLOR, shade))
	return image


## 덩이 하나를 칸 가운데 기준점에 얹는다. size: 0이 가장 크다.
static func _patch(image: Image, patches: Image, row: int, size: int, center: Vector2, rng: RandomNumberGenerator) -> void:
	var src: Rect2i = Rect2i(clampi(size, 0, 3) * PATCH_CELL.x, row * PATCH_CELL.y, PATCH_CELL.x, PATCH_CELL.y)
	var region: Image = patches.get_region(src)
	if rng.randf() < 0.5:
		region.flip_x()
	image.blend_rect(region, Rect2i(Vector2i.ZERO, PATCH_CELL), Vector2i(center.round()) - PATCH_CELL / 2)


static func _decal(image: Image, decals: Image, name: String, point: Vector2, flip: bool) -> void:
	var info: Dictionary = get_decals().get(name, {})
	if info.is_empty():
		return
	var rect: Rect2i = info["rect"]
	var origin: Vector2 = info["origin"]
	var region: Image = decals.get_region(rect)
	if flip:
		region.flip_x()
		origin.x = rect.size.x - origin.x
	image.blend_rect(region, Rect2i(Vector2i.ZERO, rect.size), Vector2i((point - origin).round()))
