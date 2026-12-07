class_name ExploreMapData
extends Resource
## 탐색 맵 하나의 수치. `data/explore/` 아래 .tres 파일로 만든다.
## 맵은 하나의 큰 맵이며 판이 지나도 유지된다. 칸 좌표는 (가로, 세로), 왼쪽 위가 (0, 0)이다.

## 맵 크기(칸).
@export var width: int = 0
@export var height: int = 0
## 탐색 화면에서 한 칸의 크기(px, 640x360 기준).
@export var cell_size: int = 0
## 맵 위에 그리는 디펜스 장소(성채)의 배율. 2면 디펜스 화면보다 가로세로 2배 크게 그린다.
## 성벽에 올라 디펜스로 넘어갈 때 화면이 1/배율로 줄어들어 디펜스 화면과 같은 크기가 된다.
@export var place_scale: float = 1.0
## 강(지나갈 수 없는 칸). 칸 범위(Rect2i) 목록.
@export var water: Array[Rect2i] = []
## 지형 그림: 맵과 같은 크기(한 칸 = 1px)의 PNG. 색마다 지형 종류가 정해져 있다 (TERRAIN_COLORS).
## 그림판 같은 도구로 칸을 칠해 고친다. 처음 그림은 `tools/explore_map/build.js`가 만든다.
@export var terrain_image: Texture2D
## 지역 이름 (맵 위에서부터 차례로). 지역 하나는 region_height줄이다.
@export var region_names: Array[String] = []
@export var region_height: int = 0
## 0 이상이면 모든 칸이 이 지역이다 (던전 맵: 동굴이 있던 지역의 그림으로 그린다. 이름은 region_names[0]).
@export var fixed_region: int = -1

## 지형 종류. 번호는 지형 그림의 색(TERRAIN_COLORS)과 짝이다.
enum Terrain {
	GROUND,     ## 땅 (지역마다 모습이 다르다: 숲은 풀밭, 수도는 마른 풀밭, 헬그림은 메마른 땅)
	FOREST,     ## 나무 (지나갈 수 있다)
	LAKE,       ## 호수·물
	ROCK,       ## 바위 (헬그림에서는 붉은 바위)
	CAVE,       ## 동굴 입구
	ROAD,       ## 흙길 (보급로)
	PAVED,      ## 돌을 깐 길과 광장 (헬그림에서는 검은 돌)
	RUIN,       ## 무너진 건물
	WALL_RUIN,  ## 무너진 성벽
	SCORCHED,   ## 불탄 땅 (전쟁 흔적)
	DEBRIS,     ## 부서진 무기·방패가 흩어진 땅 (전쟁 흔적)
	SAND,       ## 사막 모래
	DUNE,       ## 모래 언덕 (지나갈 수 있다)
	RED_RIVER,  ## 붉은 강
	BRIDGE,     ## 다리
	MAGIC,      ## 마법이 담긴 건물
	TRAIL,      ## 샛길 (한 칸 너비의 밟혀 다져진 길. 큰 길인 흙길·돌길에서 갈라져 숨은 곳 근처에서 끊긴다)
}

## 지형 그림의 색 (RGB, 정확히 이 색이어야 한다).
const TERRAIN_COLORS: Dictionary = {
	Terrain.GROUND: Color8(106, 158, 74),
	Terrain.FOREST: Color8(46, 107, 46),
	Terrain.LAKE: Color8(58, 111, 176),
	Terrain.ROCK: Color8(122, 122, 122),
	Terrain.CAVE: Color8(42, 42, 42),
	Terrain.ROAD: Color8(160, 124, 76),
	Terrain.PAVED: Color8(176, 170, 154),
	Terrain.RUIN: Color8(110, 90, 72),
	Terrain.WALL_RUIN: Color8(154, 154, 166),
	Terrain.SCORCHED: Color8(64, 56, 48),
	Terrain.DEBRIS: Color8(140, 108, 92),
	Terrain.SAND: Color8(224, 200, 144),
	Terrain.DUNE: Color8(200, 168, 104),
	Terrain.RED_RIVER: Color8(160, 30, 30),
	Terrain.BRIDGE: Color8(192, 128, 64),
	Terrain.MAGIC: Color8(122, 42, 160),
	Terrain.TRAIL: Color8(200, 150, 110),
}

## 지나갈 수 없는 지형과 그 앞에서 나오는 알림.
const BLOCKED_NOTICES: Dictionary = {
	Terrain.LAKE: "물이 있어 지나갈 수 없습니다",
	Terrain.ROCK: "바위가 막고 있어 지나갈 수 없습니다",
	Terrain.CAVE: "동굴 입구다",
	Terrain.RUIN: "무너진 건물이 막고 있어 지나갈 수 없습니다",
	Terrain.WALL_RUIN: "무너진 성벽이 막고 있어 지나갈 수 없습니다",
	Terrain.RED_RIVER: "붉은 강이 있어 지나갈 수 없습니다",
	Terrain.MAGIC: "이상한 힘이 감도는 건물이다. 아직 들어갈 수 없다",
}

## 칸마다 지형 번호 (terrain_image에서 처음 쓸 때 읽는다).
var _terrain: PackedByteArray = PackedByteArray()
## 성채(사각형 성벽과 성)가 막는 칸: 칸 번호 → 알림 (_build_fortress_blocks가 처음 쓸 때 만든다).
var _fortress_blocks: Dictionary = {}
var _fortress_blocks_built: bool = false
## 한 칸 움직일 때 안개가 걷히는 범위: 선 칸에서 이만큼 떨어진 칸까지 (1이면 3x3).
@export var reveal_radius: int = 0
## 튜토리얼 탐색을 시작하는 칸.
@export var tutorial_start: Vector2i = Vector2i.ZERO
## 튜토리얼 탐색의 안개 걷기 횟수.
@export var tutorial_fog_clears: int = 0
## 첫 디펜스를 하는 성채: 왼쪽 사다리 아래(성벽 앞 들판) 칸. 맵 위쪽, 멀린 칸에서 왼쪽 10칸·아래 20칸.
## 이 칸을 기준으로 디펜스 화면이 place_scale배로 맵 위에 그려진다. 디펜스가 끝난 뒤 탐색은 여기서 시작한다.
@export var first_wall: Vector2i = Vector2i.ZERO
## 최후의 성채: 첫 성채처럼 왼쪽 사다리 아래(성벽 앞 들판) 칸. 디펜스 장소가 맵 가장 아래 가운데에 오도록 놓는다
## (첫 성채에서 오른쪽 35칸이 되도록 첫 성채 쪽을 맞춘다).
@export var last_wall: Vector2i = Vector2i.ZERO
## 첫 성채 뒤쪽(성 안쪽) 사다리를 내려온 칸. 후퇴는 여기서 걷기 시작한다.
@export var first_wall_back: Vector2i = Vector2i.ZERO
## 후퇴 길: 첫 성채 뒤쪽 사다리 아래에서 최후의 성채까지 지그재그로 꺾이는 점들 (점 사이는 곧게 걷는다).
@export var retreat_waypoints: Array[Vector2i] = []
## 후퇴 중 잠깐 멈추는 칸 (첫 웨이브 몬스터의 근원지 옆). 여기서 대화가 나온다.
@export var retreat_stop: Vector2i = Vector2i.ZERO
## 튜토리얼 "성벽으로 가"로 걸어가는 길에 멈추는 칸 (처음 근원지를 발견하는 곳).
@export var travel_stop: Vector2i = Vector2i(-1, -1)
## 후퇴 중 함께 가던 영웅(첫 성채를 지키던 영웅)이 한 명씩 사라지는 칸들. 순서대로 한 명씩.
@export var retreat_dropoffs: Array[Vector2i] = []
## 칸에 있는 영웅과 NPC. 그 칸으로 들어가려고 하면 대화가 나온다. 지금 남아 있는지는 GameState.entity_at으로 본다.
@export var entities: Array[ExploreEntity] = []
## 숨어 있는 몬스터 무리 (맵에 보이지 않는다). 그 범위에 들어서면 탐색 전투가 시작된다.
@export var encounters: Array[ExploreEncounter] = []
## 맵에 놓인 아이템과 그 칸 (같은 번호끼리 짝). 새 회차를 시작하면 이 자리에 놓이고, 그 칸으로 가면 줍는다.
@export var placed_items: Array[ItemData] = []
@export var placed_item_cells: Array[Vector2i] = []


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


## 칸 가운데의 맵 좌표.
func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


## 성채(디펜스 장소)의 디펜스 화면(640x360 x place_scale)이 맵 위에서 놓이는 왼쪽 위 좌표.
## 왼쪽 사다리 아래가 wall 칸(first_wall, last_wall) 가운데에 오도록 놓는다.
func get_wall_origin(wall: Vector2i) -> Vector2:
	return cell_center(wall) - Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y) * place_scale


func get_first_wall_origin() -> Vector2:
	return get_wall_origin(first_wall)


func get_first_wall_cells() -> Rect2i:
	return get_wall_cells(first_wall)


## 성채의 디펜스 장소(숲 위끝부터 사각형 성채의 남쪽 성벽까지)가 걸친 칸들의 범위 (맵 안쪽만).
func get_wall_cells(wall: Vector2i) -> Rect2i:
	var origin: Vector2 = get_wall_origin(wall)
	var s: float = place_scale
	var top_left: Vector2i = Vector2i(floori(origin.x / cell_size), floori((origin.y + Battlefield.FOREST_TOP * s) / cell_size))
	var bottom_right: Vector2i = Vector2i(floori((origin.x + Battlefield.SCREEN_WIDTH * s - 1) / cell_size),
			floori((origin.y + FortressArt.FOOTPRINT.end.y * s - 1) / cell_size))
	return Rect2i(top_left, bottom_right - top_left + Vector2i.ONE).intersection(Rect2i(0, 0, width, height))


func is_water(cell: Vector2i) -> bool:
	for rect: Rect2i in water:
		if rect.has_point(cell):
			return true
	return false


## 칸의 지형 (Terrain). 지형 그림이 없거나 맵 밖이면 GROUND.
func terrain_at(cell: Vector2i) -> int:
	if _terrain.is_empty():
		_load_terrain()
	if not has_cell(cell) or _terrain.size() != width * height:
		return Terrain.GROUND
	return _terrain[cell_index(cell)]


## 지나갈 수 없는 칸인지 (강 칸 범위, 지나갈 수 없는 지형, 성채의 성벽과 성).
func is_blocked(cell: Vector2i) -> bool:
	return is_water(cell) or BLOCKED_NOTICES.has(terrain_at(cell)) or _fortress_notice(cell) != ""


## 지나갈 수 없는 칸 앞에서 나오는 알림.
func blocked_notice(cell: Vector2i) -> String:
	if is_water(cell):
		return "강이 있어 지나갈 수 없습니다"
	var fortress: String = _fortress_notice(cell)
	if fortress != "":
		return fortress
	return BLOCKED_NOTICES.get(terrain_at(cell), "지나갈 수 없습니다")


## 성채의 성벽·성이 막는 칸이면 그 알림, 아니면 "".
func _fortress_notice(cell: Vector2i) -> String:
	if not _fortress_blocks_built:
		_build_fortress_blocks()
	if not has_cell(cell):
		return ""
	return _fortress_blocks.get(cell_index(cell), "")


## 두 성채의 막는 곳(FortressArt.is_wall_point, BLOCK_CASTLE, 디펜스 화면 좌표)을 맵 칸으로 바꾼다. 칸 가운데가 안에 있으면 막힌다.
func _build_fortress_blocks() -> void:
	_fortress_blocks_built = true
	_fortress_blocks.clear()
	for wall: Vector2i in [first_wall, last_wall]:
		var origin: Vector2 = get_wall_origin(wall)
		var castle_notice: String = "무너진 성이 막고 있어 지나갈 수 없습니다" if wall == first_wall else "성이 막고 있어 지나갈 수 없습니다"
		var world: Rect2 = Rect2(origin + FortressArt.FOOTPRINT.position * place_scale, FortressArt.FOOTPRINT.size * place_scale)
		for y: int in range(floori(world.position.y / cell_size), ceili(world.end.y / cell_size) + 1):
			for x: int in range(floori(world.position.x / cell_size), ceili(world.end.x / cell_size) + 1):
				var cell: Vector2i = Vector2i(x, y)
				if not has_cell(cell):
					continue
				var local: Vector2 = (cell_center(cell) - origin) / place_scale
				var local_rect: Rect2 = Rect2((Vector2(cell * cell_size) - origin) / place_scale, Vector2.ONE * cell_size / place_scale)
				if FortressArt.is_wall_point(local) or FortressArt.wall_crosses_rect(local_rect) or _bastion_covers(local_rect):
					_fortress_blocks[cell_index(cell)] = "성벽이 막고 있어 지나갈 수 없습니다"
				elif FortressArt.BLOCK_CASTLE.has_point(local):
					_fortress_blocks[cell_index(cell)] = castle_notice


## 북쪽 성벽 보루(FortressArt.BASTION_X, 성벽 앞면에서 들판 쪽으로 BASTION_DEPTH만큼 튀어나온 곳)가 칸(디펜스 화면 좌표)을
## 칸 너비의 BASTION_BLOCK_RATE 이상 가로로 덮는지. 보루는 칸보다 좁아(40 대 51) 칸 가운데만 보면 보루 앞 칸에 사람이 서서
## 보루 돌에 겹치므로, 보루가 많이 덮는 칸을 막는다 (조금만 걸친 옆 칸은 사람이 칸 가운데에 서면 겹치지 않아 트어 둔다).
const BASTION_BLOCK_RATE: float = 0.35


static func _bastion_covers(rect: Rect2) -> bool:
	var front: float = Battlefield.WALL_TOP - FortressArt.BASTION_DEPTH
	if rect.end.y <= front or rect.position.y >= Battlefield.WALL_TOP:
		return false
	for cx: int in FortressArt.BASTION_X:
		var left: float = maxf(rect.position.x, cx - FortressArt.BASTION_WIDTH * 0.5)
		var right: float = minf(rect.end.x, cx + FortressArt.BASTION_WIDTH * 0.5)
		if right - left >= rect.size.x * BASTION_BLOCK_RATE:
			return true
	return false


## 칸이 어느 지역인지 (맨 위 지역이 0). 지역이 없으면 0.
## 경계는 region_height줄마다이고, 가로로 가며 위로 0~10칸 구불구불하다 (region_wobble, 지형 도구와 같은 식).
func region_at(cell: Vector2i) -> int:
	if fixed_region >= 0:
		return fixed_region
	if region_height <= 0 or region_names.is_empty():
		return 0
	return clampi((cell.y + region_wobble(cell.x)) / region_height, 0, region_names.size() - 1)


## 지역 경계가 위로 올라가는 칸수 (0~10). `tools/explore_map/build.js`의 wobble과 같아야 한다.
static func region_wobble(x: int) -> int:
	return 5 + floori(3.0 * sin(x * 0.13) + 2.0 * sin(x * 0.31 + 1.0) + 0.5)


func region_name_at(cell: Vector2i) -> String:
	if region_names.is_empty():
		return ""
	if fixed_region >= 0:
		return region_names[0]
	return region_names[region_at(cell)]


func _load_terrain() -> void:
	_terrain.resize(width * height)
	_terrain.fill(Terrain.GROUND)
	if terrain_image == null:
		return
	# 맵 에디터가 저장한 PNG를 다시 가져오기(import) 전에도 바로 쓰도록, 원본 PNG가 있으면 그것을 읽는다 (내보낸 게임에는 없어 그림을 쓴다).
	var image: Image = null
	if FileAccess.file_exists(terrain_image.resource_path):
		image = Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(terrain_image.resource_path)) != OK:
			image = null
	if image == null:
		image = terrain_image.get_image()
	if image == null or image.get_width() != width or image.get_height() != height:
		push_error("지형 그림 크기가 맵(%dx%d)과 다릅니다" % [width, height])
		return
	var codes: Dictionary = {}
	for terrain: int in TERRAIN_COLORS:
		codes[TERRAIN_COLORS[terrain].to_rgba32() | 0xff] = terrain
	for y: int in height:
		for x: int in width:
			var key: int = image.get_pixel(x, y).to_rgba32() | 0xff
			_terrain[y * width + x] = codes.get(key, Terrain.GROUND)


## 칸의 지형을 바꾼다 (맵 에디터). 바꾸기 전 지형을 돌려준다.
func set_terrain(cell: Vector2i, terrain: int) -> int:
	var old: int = terrain_at(cell)
	if has_cell(cell) and _terrain.size() == width * height:
		_terrain[cell_index(cell)] = terrain
	return old


## 지금 지형으로 지형 그림(한 칸 = 1px, TERRAIN_COLORS)을 만든다 (맵 에디터가 저장한다).
func terrain_to_image() -> Image:
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			image.set_pixel(x, y, TERRAIN_COLORS[terrain_at(Vector2i(x, y))])
	return image


## 후퇴 길의 칸들 (첫 점 다음 칸부터 마지막 점까지 한 칸씩).
func get_retreat_path() -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if retreat_waypoints.is_empty():
		return path
	var cell: Vector2i = retreat_waypoints[0]
	for i: int in range(1, retreat_waypoints.size()):
		var goal: Vector2i = retreat_waypoints[i]
		while cell != goal:
			if cell.x != goal.x:
				cell.x += signi(goal.x - cell.x)
			else:
				cell.y += signi(goal.y - cell.y)
			path.append(cell)
	return path
