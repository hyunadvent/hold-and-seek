class_name ExploreMap
extends Node2D
## 탐색 맵 그리기: 밝혀진 칸, 강, 안개, 첫 성채(디펜스 장소), 영웅·NPC, 일행. 카메라가 일행을 따라간다.
## 첫 성채는 디펜스 화면과 같은 그림을 place_scale(2)배로 그린다. 성벽에 올라 디펜스로 넘어갈 때
## 화면이 1/place_scale로 줄어들어 디펜스 화면과 같은 크기가 된다.
## 일행은 한 칸에 함께 서고, 주인공이 앞, 나머지는 바라보는 방향의 뒤쪽에 조금씩 겹쳐 선다.
## 주인공이 움직이면 뒤의 영웅들이 조금 늦게 쫓아온다.
## 그림은 아직 도형과 색이다 (나중에 마을 지도 같은 픽셀 아트로 바꾼다).

## 확대(축소)가 끝났다 (디펜스로 넘어가도 된다).
signal zoom_in_finished
## 후퇴: 첫 성채 뒤쪽 사다리를 다 내려왔다.
signal back_ladder_finished
## 최후의 성채 성벽 위로 다 올라왔다.
signal climb_finished

## 그림자 (docs/art/explore_map.md 2장: #0c0a14, 알파 0.4 안팎).
const COLOR_SHADOW: Color = Color(0.047, 0.04, 0.08, 0.4)
## 지역 경계 둘레에서 두 지역의 땅을 섞는 칸수 (위아래로 이만큼까지 칸마다 흔든다) [임시].
const BLEND_CELLS: int = 2
## 지역 땅 층 번호 (ExploreTiles.LAYERS의 처음 둘).
const ORDER_GROUND_CAPITAL: int = 0
const ORDER_GROUND_HELL: int = 1
## 땅 그릴 것을 묶어 계산해 두는 칸 수 (가로·세로).
const SURFACE_CHUNK: int = 16
## objects.png 그림 id (지역 = 헬그림, 수도, 숲 순서).
const CAVE_OBJECTS: Array[String] = ["cave_hell", "cave_capital", "cave_forest"]
const BOULDER_OBJECTS: Array[String] = ["boulder_hell", "boulder_capital", "boulder_forest"]
## decor.png 그림 id (README "decor.png").
const DRY_TREES: Array[String] = ["tree_dry_a", "tree_dry_b", "tree_dry_c"]
const DEAD_TREES: Array[String] = ["tree_dead_a", "tree_dead_b"]
const DEBRIS_ITEMS: Array[String] = ["sword_stuck", "spear_broken", "shield_cracked", "banner_torn", "arrows_stuck", "helmet", "rubble"]
const COLOR_WATER: Color = Color("3a6fb0")
const COLOR_WATER_LIGHT: Color = Color("6a9ad0")
const COLOR_WALL: Color = Color("9a9aa6")
const COLOR_WALL_DARK: Color = Color("62626e")
const COLOR_SKIN: Color = Color("e8c39e")
const COLOR_HAIR: Color = Color("4a3222")
const COLOR_EYE: Color = Color("1a1a22")
const COLOR_NPC_BODY: Color = Color("7a5a3a")
## 옆 칸 표시: 안개 걷기 없이 갈 수 있음 / 안개 걷기 1회를 씀 / 갈 수 없음.
const COLOR_STEP_FREE: Color = Color(1.0, 1.0, 1.0, 0.35)
const COLOR_STEP_CLEAR: Color = Color(1.0, 0.85, 0.35, 0.8)
const COLOR_STEP_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.6)
## 칸 사이를 걸어가는 시간(초).
const STEP_TIME: float = 0.12
## 한 칸에 함께 선 일행 사이의 간격(px)과 줄 선 자리로 다가가는 속도(px/초).
const PARTY_SPACING: float = 8.0
const FOLLOW_SPEED: float = 600.0
## 뒤의 영웅이 앞사람보다 늦게 따라오는 시간(초). 일행 순서대로 이만큼씩 더 늦다.
const FOLLOW_DELAY: float = 0.09
## 뒤의 영웅이 앞사람과 겹치지 않도록 옆으로 어긋나는 거리(px).
const PARTY_SIDE_SHIFT: float = 4.0
## 지역 그림의 나무·무너진 성벽 색 (디펜스 장소 그림은 FortressArt).
const COLOR_TREE_CROWN: Color = Color("2f7d3a")
const COLOR_TREE_CROWN_LIGHT: Color = Color("46a04a")
const COLOR_TREE_TRUNK: Color = Color("5a3a1e")
const COLOR_WALL_MERLON: Color = Color("b9b9c2")
const COLOR_WALL_WALK: Color = Color("8e8e9a")
const COLOR_WALL_EDGE: Color = Color("5c5c6a")
const COLOR_WALL_LINE: Color = Color("74747f")
## 탐색 사람 / 디펜스 영웅 = 20 / 32 = 0.625는 디펜스의 성벽 앞 크기(hero_rules.field_scale)와 같은 비율이다.
## 디펜스 영웅 높이(32)와 탐색 사람 높이(20). 성벽 위 일행 크기 배율 = 성채 배율 x 32 / 20 (성채 배율 0.625면 1, 크기가 바뀌지 않는다).
const DEFENSE_HERO_HEIGHT: float = 32.0
const EXPLORE_PERSON_HEIGHT: float = 20.0
## 함께 걷던 영웅이 흐려지며 사라지는 시간(초).
const LEAVE_TIME: float = 0.8
## 마우스로 끌어 볼 수 있는 범위: 일행에서 상하좌우 각각 이만큼의 칸까지.
const VIEW_RANGE_CELLS: int = 15
## 일행이 움직일 때 카메라가 일행에게 돌아오는 시간(초).
const RECENTER_TIME: float = 0.25
const COLOR_HOLE: Color = Color("0b0a0d")
const COLOR_HOLE_EDGE: Color = Color("5a3f28")
const COLOR_MARK_MONSTER: Color = Color("b8323a")
const COLOR_MARK_MONSTER_EYE: Color = Color("f6e27a")
const COLOR_MARK_STRANGER: Color = Color("6e6e78")
## 팻말: 기둥, 판자, 판자 위 글줄.
const COLOR_SIGN_POST: Color = Color("6b4a2b")
const COLOR_SIGN_BOARD: Color = Color("c9a26b")
const COLOR_SIGN_TEXT: Color = Color("6b4a2b")
const COLOR_STATUE: Color = Color("8c8c94")
const COLOR_STATUE_DARK: Color = Color("4a4a52")
const COLOR_STATUE_BASE: Color = Color("6a6a72")
const COLOR_SOURCE: Color = Color("3a0f2a")
const COLOR_SOURCE_OUTER: Color = Color(0.55, 0.1, 0.35, 0.55)
const COLOR_SOURCE_LIGHT: Color = Color("d05a9a")
# 메르카나의 숲 타일 그림 (사용자 제공 그림을 `tools/explore_map/import_forest_tiles.gd`로 도트 크기로 줄였다).
# 숲 지역(REGION_FOREST)의 땅은 이 그림의 색으로, 나무·바위·덤불은 이 그림을 잘라 그린다.
const REGION_FOREST: int = 2
const FOREST_SHEET: Texture2D = ForestTiles.SHEET
## 타일 그림으로 그리는 지형 (나머지는 지역 공통 그림).
## 바위·동굴은 막힌 지형 그림(blocked.png의 rock_forest)으로 그린다.
const FOREST_TILED: Array[int] = [ExploreMapData.Terrain.GROUND, ExploreMapData.Terrain.FOREST, ExploreMapData.Terrain.LAKE,
		ExploreMapData.Terrain.ROAD, ExploreMapData.Terrain.TRAIL]
## 타일 그림 안의 조각 자리 (도트 단위). import_forest_tiles.gd가 찾은 물체 상자다.
## 나무 자리는 ForestTiles.TREES.
const SHEET_ROCK_SMALL: Rect2i = Rect2i(132, 54, 5, 4)
const SHEET_LEAVES_A: Rect2i = Rect2i(141, 52, 8, 5)
const SHEET_LEAVES_B: Rect2i = Rect2i(150, 52, 7, 7)
const SHEET_MUSHROOMS_A: Rect2i = Rect2i(121, 64, 10, 8)
const SHEET_MUSHROOMS_B: Rect2i = Rect2i(132, 61, 16, 10)
const SHEET_BUSH: Rect2i = Rect2i(148, 64, 9, 7)
const FOREST_TREES: Array[Rect2i] = ForestTiles.TREES
## 풀밭 칸에 가끔 놓이는 것 (40칸에 이만큼).
const FOREST_GROUND_PROPS: Array[Rect2i] = [SHEET_BUSH, SHEET_BUSH, SHEET_MUSHROOMS_A, SHEET_MUSHROOMS_B,
		SHEET_LEAVES_A, SHEET_LEAVES_B, SHEET_ROCK_SMALL, SHEET_BUSH]
## 타일 그림에서 잰 색.
const FOREST_GRASS: Color = ForestTiles.GRASS
const FOREST_GRASS_DARK: Color = ForestTiles.GRASS_DARK
const FOREST_GRASS_LIGHT: Color = ForestTiles.GRASS_LIGHT
const FOREST_DIRT: Color = Color("e0a352")
const FOREST_DIRT_DARK: Color = Color("b88f29")
const FOREST_WATER: Color = Color("3db8e0")
const FOREST_WATER_LIGHT: Color = Color("5ce0ff")
const FOREST_OUTLINE: Color = Color("293d47")
const FOREST_FLOWERS: Array[Color] = ForestTiles.FLOWERS
## 물가 타일 16종 (tools/explore_map/lake_tiles.js가 만든다). 칸 네 개의 가운데에 놓이고, 번호는 네 모서리 칸이
## 호수인지로 정한다 (왼쪽 위 1 + 오른쪽 위 2 + 왼쪽 아래 4 + 오른쪽 아래 8). 물이 아닌 곳은 투명하다.
const LAKE_SHORE_SHEET: Texture2D = preload("res://assets/tiles/mercana_forest/lake_shore.png")
## 둥근 모서리의 띠 (바깥 = 풀밭 쪽부터 두께, 색은 [풀밭, 띠들, 안쪽 땅]). 직선 가장자리 띠와 같은 순서다.
const ROAD_EDGE: Array[int] = [2, 1]
const ROAD_EDGE_COLORS: Array[Color] = [FOREST_GRASS, FOREST_GRASS, FOREST_DIRT_DARK, FOREST_DIRT]
const CORNER_DIRS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
# 메르카나의 숲 밖 칸 물체의 임시 그림 색 [임시] (타일 그리기 세션의 그림이 오면 바꾼다).
const COLOR_DRY_CROWN: Color = Color("5e6436")
const COLOR_DRY_CROWN_LIGHT: Color = Color("7d8348")
const COLOR_DRY_CROWN_DARK: Color = Color("3f4426")
const COLOR_DRY_TRUNK: Color = Color("4a3828")
const COLOR_DEAD_TREE: Color = Color("1c1418")
const COLOR_DEAD_TREE_LIGHT: Color = Color("4a2a26")
const COLOR_OBJECT_OUTLINE: Color = Color("1f1e22")
const COLOR_DRY_GRASS: Color = Color("5a5a34")
const COLOR_DRY_GRASS_LIGHT: Color = Color("a39a5c")
const COLOR_BONE: Color = Color("d8ccb0")
const COLOR_ROCK: Color = Color("8a8274")
const COLOR_ROCK_DARK: Color = Color("4e473e")
const COLOR_RED_ROCK: Color = Color("9c4a36")
const COLOR_RED_ROCK_DARK: Color = Color("5e2a20")
const COLOR_CAVE: Color = Color("0e0c10")
const COLOR_PAVED_DARKLAND: Color = Color("3c3240")
const COLOR_RUIN_WALL: Color = Color("a39c8c")
const COLOR_RUIN_WALL_LIGHT: Color = Color("c2bba9")
const COLOR_RUIN_WALL_DARK: Color = Color("58534a")
const COLOR_SCORCHED: Color = Color("3e3830")
const COLOR_SCORCHED_DARK: Color = Color("241f1a")
const COLOR_EMBER: Color = Color("e0662a")
const COLOR_METAL: Color = Color("b8bcc4")
const COLOR_DEBRIS_WOOD: Color = Color("6a4a2a")
const COLOR_SHIELD: Color = Color("6a5a48")
const COLOR_SHIELD_LIGHT: Color = Color("8a7a62")
const COLOR_BANNER: Color = Color("8a2a2a")
const COLOR_SAND_A: Color = Color("d9b979")
const COLOR_DUNE: Color = Color("b8945a")
const COLOR_DUNE_DARK: Color = Color("9c7a48")
const COLOR_RED_RIVER: Color = Color("8a1c1c")
const COLOR_RED_RIVER_LIGHT: Color = Color("c8452e")
const COLOR_BRIDGE: Color = Color("8a6038")
const COLOR_BRIDGE_DARK: Color = Color("553a20")
const COLOR_MAGIC_WALL: Color = Color("4a3560")
const COLOR_MAGIC_WALL_DARK: Color = Color("1a1422")
const COLOR_MAGIC_ROOF: Color = Color("7a5aa0")
const COLOR_MAGIC_GLOW: Color = Color("c05ae0")
const COLOR_MAGIC_CRYSTAL: Color = Color("e090ff")

var _map: ExploreMapData
## 주인공(일행 맨 앞)의 발 위치 (맵 좌표).
var _hero_feet: Vector2 = Vector2.ZERO
## 일행이 바라보는 방향 (마지막으로 움직인 방향).
var _facing: Vector2i = Vector2i.UP
## 주인공 뒤에 선 영웅들의 발 위치 (일행 순서대로, 주인공 제외).
var _follower_feet: Array[Vector2] = []
## 주인공이 지나간 길: [시간, 발 위치] 목록.
var _trail: Array[Array] = []
var _time: float = 0.0
## 둥근 모서리 구간 (_corner_runs)
var _corner_cache: Dictionary = {}
## 그리는 쪽에서 보는 지역 (_display_region, 칸마다 한 바이트).
var _region_cache: PackedByteArray = PackedByteArray()
## 던전 맵(동굴 속 작은 맵, fixed_region)이면 켜진다: 바닥은 어두운 동굴 바닥, 바위 속은 어둠으로 그린다.
var _dungeon: bool = false
## 던전 바닥 색 [기본, 밝은 점, 어두운 점] (지역 순서: 헬그림, 수도, 숲) [임시].
const DUNGEON_FLOOR: Array = [
	[Color8(74, 44, 38), Color8(98, 62, 52), Color8(52, 30, 27)],
	[Color8(72, 66, 56), Color8(94, 86, 72), Color8(50, 46, 40)],
	[Color8(56, 60, 52), Color8(76, 82, 68), Color8(38, 42, 37)],
]
const DUNGEON_DARK: Color = Color8(14, 13, 18)
## 던전 그림의 지역 이름 (fixed_region 순서).
const DUNGEON_REGION_IDS: Array[String] = ["hell", "capital", "forest"]
## 던전 층 비트 (그림이 없으면 0: 바위·호수 층으로 그린다).
var _cave_wall_bit: int = 0
var _cave_water_bit: int = 0
## 지형 → 층 비트 표 (_build_layer_table)와 땅 그리기에 쓰는 그림들 (_draw_surfaces의 그림 번호).
var _layer_table: PackedInt32Array = PackedInt32Array()
## 막힌 지형 층이 받은 그림인지 (그림이 있으면 같은 것을 그리던 도형 그림은 그리지 않는다).
var _art_rock: bool = false
var _art_ruin: bool = false
var _art_wall_ruin: bool = false
var _art_magic: bool = false
var _art_water: bool = false
## 칸 범위 강 칸의 층 비트 (물 층 그림이 없으면 0: 예전처럼 _draw_water).
var _water_bit: int = 0
## 붉은 강 흐름 그림의 _tile_textures 번호 (없으면 -1).
var _flow_texture: int = -1
## 샛길 층 비트, 숲 샛길 그림(trail_forest)이 있는지, 모래 층 비트 (_build_layer_table).
var _trail_bit: int = 0
var _art_trail_forest: bool = false
var _sand_bit: int = 0
## 더하기 섞기로 그리는 빛 ([그릴 자리, 그림 자리]). ExploreMap의 _draw가 모으고, 자식 _glow_layer가 그 위에 그린다.
var _glows: Array[Array] = []
var _glow_layer: Node2D = null
var _tile_textures: Array[Texture2D] = []
## 칸 묶음마다 그릴 땅 목록 [칸 땅, 경계 층] (_draw_surfaces).
var _surface_chunks: Dictionary = {}
## 옆 칸 테두리를 보일지 (저절로 걷는 동안에는 숨긴다).
var show_steps: bool = true
## 일행의 크기 배율. 성벽에 오르며 디펜스 영웅과 같은 크기 비율(_wall_person_scale)로 바뀌고, 성벽에서 내려가며 1로 돌아온다.
var _person_scale: float = 1.0
## 마우스로 끌어 본 만큼 카메라가 일행에서 벗어난 거리 (맵 좌표). 네 방향 모두 VIEW_RANGE_CELLS칸까지.
var _view_offset: Vector2 = Vector2.ZERO
## 지금 그리는 사람의 투명도 (사라지는 영웅을 그릴 때만 1보다 작다).
var _person_alpha: float = 1.0
## 사라지는 중인 영웅: [영웅, 발 위치, 바라보는 방향, 남은 시간].
var _leaving: Array[Array] = []
## 연출 중에는 카메라가 일행 대신 이 곳을 본다 (NAN이면 일행).
var _camera_focus: Vector2 = Vector2(NAN, NAN)
## 맵 에디터(scenes/tools/map_editor.gd)에서 그릴 때: 안개 없이 모든 칸과 맵 물건을 그리고, 일행·옆 칸 테두리는 그리지 않으며,
## 카메라는 에디터가 움직인다.
var editor_mode: bool = false
## 일행 한 명씩 지난 화면의 발 위치와 걷는 중인지 (스프라이트를 걷는 그림으로 그린다).
var _walker_prev: Array[Vector2] = []
var _walker_walking: Array[bool] = []

@onready var _camera: Camera2D = $Camera


func _ready() -> void:
	# 수정 빛·창 빛은 더하기 섞기라 따로 층을 둔다 (자식이라 이 노드의 그림 위에 그려진다).
	_glow_layer = Node2D.new()
	_glow_layer.name = "GlowLayer"
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_layer.material = material
	_glow_layer.draw.connect(_draw_glows)
	add_child(_glow_layer)


func setup(map: ExploreMapData) -> void:
	_map = map
	_dungeon = map.fixed_region >= 0
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = map.width * map.cell_size
	_camera.limit_bottom = map.height * map.cell_size
	_hero_feet = cell_feet(GameState.run.explore_cell)
	_follower_feet.clear()
	_sync_followers(true)
	_camera.position = _hero_feet
	_camera.reset_smoothing()
	queue_redraw()


func cell_center(cell: Vector2i) -> Vector2:
	return _map.cell_center(cell)


## 칸에 선 사람의 발 위치 (칸 아래쪽).
func cell_feet(cell: Vector2i) -> Vector2:
	return cell_center(cell) + Vector2(0.0, _map.cell_size * 0.5 - 6.0)


## 맵 좌표의 점이 어느 칸인지.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / _map.cell_size), floori(point.y / _map.cell_size))


## 일행이 지금 칸으로 걸어간다. direction: 걸어간 방향 (그쪽을 바라본다).
func walk_to_current(direction: Vector2i, time: float = STEP_TIME) -> void:
	if direction != Vector2i.ZERO:
		_facing = direction
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_feet", cell_feet(GameState.run.explore_cell), time)


## 첫 성채: 왼쪽 사다리를 타고 성벽 위로 올라간 뒤, 디펜스 화면 크기로 줄어든다.
## 사다리를 오르는 동안 일행이 성채 그림에 대해 디펜스 영웅과 같은 크기 비율(_wall_person_scale)이 된다.
## 그 뒤 화면이 줄어드는 동안에는 크기 비율을 바꾸지 않아, 성채와 영웅이 함께 줄어든다.
func climb_and_zoom_in(climb_time: float, zoom_time: float) -> void:
	var s: float = _map.place_scale
	var origin: Vector2 = _map.get_first_wall_origin()
	var ladder_bottom: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y) * s
	var wall_top: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.WALL_FEET_Y) * s
	var screen_center: Vector2 = origin + Vector2(Battlefield.SCREEN_WIDTH * 0.5, 180.0) * s
	_facing = Vector2i.DOWN  # 사다리를 오르는 동안: 성벽 쪽(아래)을 본다
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_feet", ladder_bottom, STEP_TIME)
	tween.tween_property(self, "_hero_feet", wall_top, climb_time)
	tween.parallel().tween_property(self, "_person_scale", _wall_person_scale(), climb_time)
	tween.tween_callback(func() -> void: _camera_focus = _camera.get_screen_center_position())
	tween.tween_property(self, "_camera_focus", screen_center, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_camera, "zoom", Vector2.ONE / s, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: zoom_in_finished.emit())


## 후퇴 시작: 디펜스 화면과 같은 크기(첫 성채를 화면 가득)로 보이는 데서 시작해 탐색 화면 크기로 돌아오고,
## 일행이 첫 성채 뒤쪽(성 안쪽) 사다리로 내려간다. 끝나면 back_ladder_finished를 보낸다.
## 화면이 커지는 동안에는 성채와 영웅이 함께 커지고(크기 비율 그대로), 뒤쪽 사다리를 내려가는 동안 탐색 크기로 작아진다.
func start_retreat(zoom_time: float, climb_time: float) -> void:
	var s: float = _map.place_scale
	var origin: Vector2 = _map.get_first_wall_origin()
	var wall_top: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.WALL_FEET_Y) * s
	_hero_feet = wall_top
	_facing = Vector2i.DOWN  # 성 안쪽(아래)으로 내려간다
	_camera.zoom = Vector2.ONE / s
	_person_scale = _wall_person_scale()
	_trail.clear()
	_sync_followers(true)
	_camera_focus = origin + Vector2(Battlefield.SCREEN_WIDTH * 0.5, 180.0) * s
	_camera.position = _camera_focus
	var tween: Tween = create_tween()
	tween.tween_interval(0.4)
	tween.tween_property(self, "_camera_focus", wall_top, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_camera, "zoom", Vector2.ONE, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _camera_focus = Vector2(NAN, NAN))
	tween.tween_property(self, "_hero_feet", cell_feet(GameState.run.explore_cell), climb_time)
	tween.parallel().tween_property(self, "_person_scale", 1.0, climb_time)
	tween.tween_callback(func() -> void: back_ladder_finished.emit())


## 성벽 위에 있는 일행에서 그 성채의 디펜스 화면 크기로 줄어든다. 끝나면 zoom_in_finished를 보낸다.
func zoom_to_wall(wall: Vector2i, zoom_time: float) -> void:
	var s: float = _map.place_scale
	var origin: Vector2 = _map.get_wall_origin(wall)
	var screen_center: Vector2 = origin + Vector2(Battlefield.SCREEN_WIDTH * 0.5, 180.0) * s
	_camera_focus = _camera.get_screen_center_position()
	var tween: Tween = create_tween()
	tween.tween_property(self, "_camera_focus", screen_center, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_camera, "zoom", Vector2.ONE / s, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: zoom_in_finished.emit())


## 최후의 성채: 왼쪽 사다리를 타고 성벽 위로 올라간다 (오르는 동안 디펜스 영웅과 같은 크기 비율로 커진다).
## 끝나면 climb_finished를 보낸다.
func climb_last_wall(climb_time: float) -> void:
	var s: float = _map.place_scale
	var origin: Vector2 = _map.get_wall_origin(_map.last_wall)
	var ladder_bottom: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y) * s
	var wall_top: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.WALL_FEET_Y) * s
	_facing = Vector2i.DOWN
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_feet", ladder_bottom, STEP_TIME)
	tween.tween_property(self, "_hero_feet", wall_top, climb_time)
	tween.parallel().tween_property(self, "_person_scale", _wall_person_scale(), climb_time)
	tween.tween_callback(func() -> void: climb_finished.emit())



func _process(delta: float) -> void:
	if _map == null:
		return
	_time += delta
	_sync_followers(false, delta)
	_update_walking()
	for leaving: Array in _leaving:
		leaving[3] = float(leaving[3]) - delta
	_leaving = _leaving.filter(func(leaving: Array) -> bool: return float(leaving[3]) > 0.0)
	if not editor_mode:
		_camera.position = (_hero_feet + _view_offset if is_nan(_camera_focus.x) else _camera_focus).round()
	queue_redraw()


## 그 칸이 보이는지 (맵 에디터에서는 모든 칸이 보인다).
func _revealed(cell: Vector2i) -> bool:
	return editor_mode or GameState.is_revealed(cell)


## 뒤의 영웅들이 설 곳: 주인공이 FOLLOW_DELAY x (순서)초 전에 있던 곳에서, 바라보는 방향의 반대쪽으로
## 한 명씩 PARTY_SPACING만큼 뒤. 그래서 일행 순서대로 시간차를 두고 주인공이 지나간 길을 따라온다.
## snap이면 바로 그 자리에 둔다.
func _sync_followers(snap: bool, delta: float = 0.0) -> void:
	var count: int = maxi(_walkers().size() - 1, 0)
	while _follower_feet.size() < count:
		# 새로 합류한 영웅은 주인공 바로 뒤에서 나타난다.
		_follower_feet.append(_hero_feet)
	_follower_feet.resize(count)
	# 주인공이 지나간 길을 기억한다 (가장 늦게 따라오는 영웅이 쓰는 만큼만).
	_trail.append([_time, _hero_feet])
	var keep: float = FOLLOW_DELAY * (count + 1) + 0.1
	while _trail.size() > 2 and _time - float(_trail[1][0]) > keep:
		_trail.pop_front()
	var back: Vector2 = -Vector2(_facing)
	for k: int in count:
		# 바로 뒤에 일렬로 서면 앞사람이 가려지므로, 한 명씩 좌우(또는 위아래)로 조금 어긋나게 선다.
		var side: Vector2 = Vector2(back.y, back.x) * PARTY_SIDE_SHIFT * (1.0 if k % 2 == 0 else -1.0)
		var leader_then: Vector2 = _hero_feet if snap else _trail_at(_time - FOLLOW_DELAY * (k + 1))
		var target: Vector2 = leader_then + (back * PARTY_SPACING * (k + 1) + side) * _person_scale
		if snap:
			_follower_feet[k] = target
		else:
			# 바라보는 방향이 바뀌어 줄 선 자리가 바뀔 때 튀지 않게 빠르게 따라간다.
			_follower_feet[k] = _follower_feet[k].move_toward(target, FOLLOW_SPEED * delta)


## time초에 주인공이 있던 곳 (기억한 길에서 찾는다).
func _trail_at(time: float) -> Vector2:
	if _trail.is_empty():
		return _hero_feet
	for i: int in range(_trail.size() - 1, -1, -1):
		if float(_trail[i][0]) <= time:
			return _trail[i][1]
	return _trail[0][1]


func _draw() -> void:
	if _map == null:
		return
	if _layer_table.is_empty():
		_build_layer_table()
	# 칠하는 층 (docs/art/explore_map.md 4장): ① 칸 바닥(맨 아래 숲 풀밭, 메르카나의 숲 칸은 숲 그림) →
	# ② 이중 격자 땅(수도 → 헬그림 땅, 그 위에 지형 땅: ExploreTiles.SURFACES 순서) → ③ 숲 호숫가 →
	# ④ 성채 → ⑤ 칸 물체(나무, 바위, 건물 …. 위 줄부터 그려 아래 줄이 앞) → 맵 물건 → ⑥ 안개(번지는 가장자리).
	var size: int = _map.cell_size
	var center: Vector2i = cell_at(_camera.get_screen_center_position())
	# 화면에 보이는 칸만 그린다 (줄어드는 연출 중에는 넓게).
	var view: Vector2 = Vector2(640.0, 360.0) / _camera.zoom
	var half: Vector2i = Vector2i(ceili(view.x * 0.5 / size) + 1, ceili(view.y * 0.5 / size) + 1)
	var first: Vector2i = center - half
	var last: Vector2i = center + half
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not _map.has_cell(cell) or not _revealed(cell):
				continue
			var rect: Rect2 = Rect2(Vector2(cell * size), Vector2(size, size))
			if _map.is_water(cell):
				# 칸 범위 강: 물 층 그림이 있으면 이중 격자 땅(_draw_surfaces)이 그린다
				if not _art_water:
					_draw_water(rect, x, y)
				continue
			if _dungeon:
				_draw_dungeon_floor(cell, rect)
				continue
			# 메르카나의 숲 칸은 숲 그림으로 칠한다 (다른 칸 땅은 _draw_surfaces).
			if _forest_handled(cell):
				draw_rect(rect, FOREST_GRASS)
				_draw_forest_ground(cell, rect, _map.terrain_at(cell), _cell_hash(x, y))
	_glows.clear()
	_draw_surfaces(first, last)
	_draw_lake_shores(first, last)
	# 성채(디펜스 장소)는 맵 물체보다 먼저 그린다: 성벽 바로 위 칸의 나무가 성벽에 잘리지 않고 겹쳐 보이게.
	# 성채 자리(사각형 성벽과 안뜰) 칸의 맵 물체는 그리지 않는다.
	var place_rects: Array[Rect2] = []
	for wall: Vector2i in [_map.first_wall, _map.last_wall]:
		var origin: Vector2 = _map.get_wall_origin(wall)
		_draw_defense_place(origin, _map.place_scale, wall == _map.first_wall)
		place_rects.append(Rect2(origin + FortressArt.FOOTPRINT.position * _map.place_scale, FortressArt.FOOTPRINT.size * _map.place_scale))
	# 메르카나의 숲의 나무·바위 같은 물체: 땅을 다 그린 뒤 위 줄부터 그려서 아래 줄 물체가 앞에 보이게 한다
	# (물체가 칸 위·옆으로 넘쳐도 땅에 덮이지 않는다).
	for y: int in range(first.y, last.y + 2):
		for x: int in range(first.x - 1, last.x + 2):
			var cell: Vector2i = Vector2i(x, y)
			if not _map.has_cell(cell) or not _revealed(cell) or _map.is_water(cell) or _in_rects(place_rects, cell_center(cell)):
				continue
			if _forest_handled(cell):
				_draw_forest_props(cell)
			else:
				_draw_cell_object(cell)
	if _dungeon:
		_draw_dungeon_dark(first, last)
	_draw_dropoff_marks()
	# 디펜스에서 몬스터가 떨어뜨린 아이템 (밝혀진 칸에만 보인다).
	for cell: Vector2i in ([] if editor_mode else GameState.run.dropped_cells):
		if _revealed(cell):
			ItemDropLayer.draw_item_bag(self, cell_center(cell) + Vector2(0, 7), _time, 1.6)
	for entity: ExploreEntity in _map.entities:
		if not editor_mode and GameState.entity_at(entity.cell) != entity:
			continue  # 합류해서 사라진 영웅
		_draw_entity(entity)
	# 안개는 맨 위에 덮는다 (디펜스 장소도 밝혀진 칸만 보인다).
	_draw_fog(first, last)
	_glow_layer.queue_redraw()
	if editor_mode:
		return
	if is_nan(_camera_focus.x) and show_steps:
		_draw_steps()
	_draw_party()


## 칸마다 정해진 0~65535 사이의 수 (같은 칸은 늘 같은 모습으로 그린다).
func _cell_hash(x: int, y: int, salt: int = 0) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0xffff


## 그리는 쪽에서 보는 지역: 지역 경계 둘레 ±BLEND_CELLS칸은 칸마다 위아래로 조금 흔들어 두 지역의 땅이 섞이게 한다.
## 판정(막힌 칸, 지역 이름)은 그대로 ExploreMapData.region_at이다. 처음 쓸 때 맵 전체를 한 번 계산해 둔다.
func _display_region(cell: Vector2i) -> int:
	if _region_cache.size() != _map.width * _map.height:
		_build_region_cache()
	cell = Vector2i(clampi(cell.x, 0, _map.width - 1), clampi(cell.y, 0, _map.height - 1))
	return _region_cache[cell.y * _map.width + cell.x]


func _build_region_cache() -> void:
	_region_cache.resize(_map.width * _map.height)
	for y: int in _map.height:
		for x: int in _map.width:
			var shift: int = _cell_hash(x, y, 91) % (BLEND_CELLS * 2 + 1) - BLEND_CELLS
			_region_cache[y * _map.width + x] = _map.region_at(Vector2i(x, clampi(y + shift, 0, _map.height - 1)))


## 메르카나의 숲 그림(숲 타일 그림과 숲 코드)으로 그리는 칸인지.
func _forest_handled(cell: Vector2i) -> bool:
	if _dungeon:
		return false
	return _display_region(cell) == REGION_FOREST and FOREST_TILED.has(_map.terrain_at(cell))


## 칸이 깔리는 지형 층들 (ExploreTiles.LAYERS 순서 번호의 비트. 지역 땅 층은 빼고, 숲 그림 칸·칸 범위 강은 0).
func _layer_bits(cell: Vector2i) -> int:
	if _layer_table.is_empty():
		_build_layer_table()
	if _map.is_water(cell):
		return _water_bit
	var terrain: int = _map.terrain_at(cell)
	if _dungeon:
		# 던전: 바위 칸은 동굴 벽, 호수 칸은 물웅덩이만 (나가는 칸 CAVE는 벽 사이 틈이라 넣지 않는다)
		if terrain == ExploreMapData.Terrain.ROCK and _cave_wall_bit != 0:
			return _cave_wall_bit
		if terrain == ExploreMapData.Terrain.LAKE and _cave_water_bit != 0:
			return _cave_water_bit
		if terrain == ExploreMapData.Terrain.PAVED or terrain == ExploreMapData.Terrain.DEBRIS \
				or terrain == ExploreMapData.Terrain.CAVE or _cave_wall_bit != 0:
			return 0
	if _forest_handled(cell):
		# 숲 샛길은 숲 풀밭 위에 trail_forest 줄로 (그림이 있을 때. 없으면 숲 코드가 그린다)
		return _trail_bit if terrain == ExploreMapData.Terrain.TRAIL and _art_trail_forest else 0
	var hell: bool = _display_region(cell) == 0
	var bits: int = _layer_table[terrain * 2 + (1 if hell else 0)]
	if hell and terrain == ExploreMapData.Terrain.TRAIL:
		# 헬그림 샛길은 모래 층 위에 깐다 (붉은 땅이 드러나지 않게). 둘레 8칸 중 넷 이상이 붉은 땅(땅·불탄 땅)인 칸만 빼고.
		var red: int = 0
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var near: int = _map.terrain_at(cell + Vector2i(dx, dy))
				if near == ExploreMapData.Terrain.GROUND or near == ExploreMapData.Terrain.SCORCHED:
					red += 1
		if red < 4:
			bits |= _sand_bit
	return bits


## 지형 → 층 비트 표 ([지형 x 2 + 헬그림이면 1]). README "고르는 규칙": 모래 언덕은 모래 위에 언덕 층, 마법 건물은 돌길 위에 선다.
## 지역마다 다른 줄(돌길, 바위)은 층 하나이고, 타일을 놓을 때 지역으로 줄을 고른다 (_append_edge).
func _build_layer_table() -> void:
	var names: Dictionary = {
		ExploreMapData.Terrain.SCORCHED: ["scorched"],
		ExploreMapData.Terrain.SAND: ["sand"],
		ExploreMapData.Terrain.DUNE: ["sand", "dune"],
		ExploreMapData.Terrain.DEBRIS: ["debris_ground"],
		ExploreMapData.Terrain.ROAD: ["road"],
		ExploreMapData.Terrain.TRAIL: ["trail"],
		ExploreMapData.Terrain.PAVED: ["paved"],
		ExploreMapData.Terrain.MAGIC: ["paved", "magic"],
		ExploreMapData.Terrain.RUIN: ["ruin"],
		ExploreMapData.Terrain.WALL_RUIN: ["wall_ruin"],
		ExploreMapData.Terrain.ROCK: ["rock"],
		ExploreMapData.Terrain.CAVE: ["rock"],
		ExploreMapData.Terrain.LAKE: ["water"],
		ExploreMapData.Terrain.RED_RIVER: ["red_river"],
		ExploreMapData.Terrain.BRIDGE: ["red_river"],
	}
	_layer_table.resize(ExploreMapData.Terrain.size() * 2)
	_layer_table.fill(0)
	for terrain: int in names:
		var bits: int = 0
		for name: String in names[terrain]:
			var order: int = ExploreTiles.order_of(name)
			if order >= 0 and ExploreTiles.has_layer(order):
				bits |= 1 << order
		_layer_table[terrain * 2] = bits
		_layer_table[terrain * 2 + 1] = bits
	var trail_order: int = ExploreTiles.order_of("trail")
	_trail_bit = 1 << trail_order
	_art_trail_forest = ExploreTiles.has_region_art(trail_order, REGION_FOREST)
	_sand_bit = 1 << ExploreTiles.order_of("sand")
	_art_rock = ExploreTiles.has_art(ExploreTiles.order_of("rock"))
	_art_ruin = ExploreTiles.has_art(ExploreTiles.order_of("ruin"))
	_art_wall_ruin = ExploreTiles.has_art(ExploreTiles.order_of("wall_ruin"))
	_art_magic = ExploreTiles.has_art(ExploreTiles.order_of("magic"))
	# 칸 범위 강(맵 데이터 water)도 물 층으로 그린다 (그림이 있을 때)
	var water_order: int = ExploreTiles.order_of("water")
	_art_water = ExploreTiles.has_art(water_order)
	_water_bit = (1 << water_order) if _art_water else 0
	var cave_wall: int = ExploreTiles.order_of("cave_wall")
	_cave_wall_bit = (1 << cave_wall) if cave_wall >= 0 and ExploreTiles.has_art(cave_wall) else 0
	var cave_water: int = ExploreTiles.order_of("cave_water")
	_cave_water_bit = (1 << cave_water) if cave_water >= 0 and ExploreTiles.has_art(cave_water) else 0


## 땅 그리기 (docs/art/explore_map.md 4장, assets/tiles/explore/README.md "그리는 순서"):
## ① 칸 땅: 수도·헬그림 칸은 ground.png (수도는 짓밟힌 땅, 헬그림은 갈라진 땅을 섞는다). 다른 지역과 맞닿은 칸은 아래 지역의 땅을 깐다
##    (수도 칸이 숲에 닿으면 숲 풀밭, 헬그림 칸이 수도에 닿으면 수도 땅). 숲 그림 칸은 _draw()에서 그린다.
## ② 지역 섞기와 지형 땅: 꼭짓점마다 네 칸을 보고 층마다 이중 격자 타일 (지역 경계 둘레만 지역 땅 층, 지형 층은 어디나).
## 그릴 것은 SURFACE_CHUNK x SURFACE_CHUNK 칸 묶음마다 한 번 계산해 둔다 (맵 에디터가 칠하면 invalidate_cell).
## 안 밝혀진 칸 쪽도 그리지만 안개가 덮는다.
func _draw_surfaces(first: Vector2i, last: Vector2i) -> void:
	var from: Vector2i = Vector2i(floori((first.x - 1) / float(SURFACE_CHUNK)), floori((first.y - 1) / float(SURFACE_CHUNK)))
	var to: Vector2i = Vector2i(floori(last.x / float(SURFACE_CHUNK)), floori(last.y / float(SURFACE_CHUNK)))
	var chunks: Array[Array] = []
	for cy: int in range(from.y, to.y + 1):
		for cx: int in range(from.x, to.x + 1):
			var chunk: Vector2i = Vector2i(cx, cy)
			if not _surface_chunks.has(chunk):
				_surface_chunks[chunk] = _build_surface_chunk(chunk)
			chunks.append(_surface_chunks[chunk])
	# 칸 땅을 모두 깐 뒤 경계 층을 얹는다 (묶음 경계에서 옆 묶음의 칸 땅이 경계 층을 덮지 않게).
	# 붉은 강 흐름 그림의 지금 장 (README: 4장을 6장/초로 되풀이)
	var flow_y: float = float(int(_time * ExploreTiles.river_fps()) % ExploreTiles.river_frames()) * 32.0
	var low: Vector2 = Vector2(first - Vector2i.ONE) * float(_map.cell_size)
	var high: Vector2 = Vector2(last + Vector2i(2, 2)) * float(_map.cell_size)
	for part: int in 2:
		for lists: Array in chunks:
			var list: PackedFloat32Array = lists[part]
			# [x, y, 그림 번호, 원본 x, 원본 y] 다섯 개씩 (그림 번호 -1 = 숲 풀밭 칸)
			for i: int in range(0, list.size(), 5):
				var x: float = list[i]
				var y: float = list[i + 1]
				if x < low.x or y < low.y or x > high.x or y > high.y:
					continue
				var texture_index: int = int(list[i + 2])
				if texture_index < 0:
					draw_rect(Rect2(x, y, 32, 32), FOREST_GRASS)
				elif texture_index == _flow_texture:
					draw_texture_rect_region(_tile_textures[texture_index], Rect2(x, y, 32, 32), Rect2(list[i + 3], list[i + 4] + flow_y, 32, 32))
				else:
					draw_texture_rect_region(_tile_textures[texture_index], Rect2(x, y, 32, 32), Rect2(list[i + 3], list[i + 4], 32, 32))


func _texture_index(texture: Texture2D) -> int:
	var index: int = _tile_textures.find(texture)
	if index < 0:
		_tile_textures.append(texture)
		index = _tile_textures.size() - 1
	return index


## 칸 묶음 하나의 그릴 것: [칸 땅 목록, 경계 층 목록].
func _build_surface_chunk(chunk: Vector2i) -> Array:
	var base: PackedFloat32Array = PackedFloat32Array()
	var edges: PackedFloat32Array = PackedFloat32Array()
	var size: float = float(_map.cell_size)
	var origin: Vector2i = chunk * SURFACE_CHUNK
	# 칸마다 한 번만 계산한다: 지역(-1 = 숲 그림·칸 범위 강), 지형 층 비트, 깔 땅의 지역. 둘레 두 칸 더 (이웃의 이웃을 본다).
	var span: int = SURFACE_CHUNK + 5
	var start: Vector2i = origin - Vector2i(2, 2)
	var regions: PackedInt32Array = PackedInt32Array()
	var bits: PackedInt32Array = PackedInt32Array()
	regions.resize(span * span)
	bits.resize(span * span)
	for j: int in span:
		for i: int in span:
			var cell: Vector2i = start + Vector2i(i, j)
			var clamped: Vector2i = Vector2i(clampi(cell.x, 0, _map.width - 1), clampi(cell.y, 0, _map.height - 1))
			var index: int = j * span + i
			if (_map.is_water(clamped) and not _art_water) or _forest_handled(clamped):
				regions[index] = -1
			else:
				regions[index] = _display_region(clamped)
			bits[index] = _layer_bits(clamped)
	# 깔 땅의 지역: 맞닿은 칸 중 가장 아래 지역 (숲 2 > 수도 1 > 헬그림 0. 숲 그림 칸은 숲으로 본다).
	# 자기 지역과 다르면 경계 칸이라 지역 섞기 층이 그 칸을 덮는다.
	var lows: PackedInt32Array = PackedInt32Array()
	lows.resize(span * span)
	for j: int in range(1, span - 1):
		for i: int in range(1, span - 1):
			var index: int = j * span + i
			var lowest: int = REGION_FOREST if regions[index] < 0 else regions[index]
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var near: int = regions[index + dy * span + dx]
					lowest = maxi(lowest, REGION_FOREST if near < 0 else near)
			lows[index] = lowest
	# ① 칸 땅 (묶음 안 칸)
	for j: int in SURFACE_CHUNK:
		for i: int in SURFACE_CHUNK:
			var cell: Vector2i = origin + Vector2i(i, j)
			if not _map.has_cell(cell):
				continue
			var index: int = (j + 2) * span + (i + 2)
			var region: int = regions[index]
			if region < 0:
				continue
			var lowest: int = lows[index]
			var at: Vector2 = Vector2(cell) * size
			var h: int = _cell_hash(cell.x, cell.y, 23)
			if _dungeon:
				continue  # 던전 바닥은 _draw_dungeon_floor가 깐다
			if lowest == REGION_FOREST:
				base.append_array([at.x, at.y, -1, 0, 0])
				continue
			var tile: Array = _ground_tile_for(cell, lowest, h)
			var rect: Rect2 = tile[1]
			base.append_array([at.x, at.y, _texture_index(tile[0]), rect.position.x, rect.position.y])
	# ② 꼭짓점 (묶음 안 꼭짓점: 칸 (x, y)의 오른쪽 아래 모서리. 왼쪽·위 맵 끝은 바로 앞 묶음이 없어 -1부터)
	var corner: Array[int] = [0, 0, 0, 0]
	var corner_bits: Array[int] = [0, 0, 0, 0]
	for j: int in range(-1 if chunk.y == 0 else 0, SURFACE_CHUNK):
		for i: int in range(-1 if chunk.x == 0 else 0, SURFACE_CHUNK):
			var vx: int = origin.x + i
			var vy: int = origin.y + j
			if vx >= _map.width or vy >= _map.height:
				continue
			var union: int = 0
			var mixed: bool = false
			for k: int in 4:
				var index: int = (j + 2 + k / 2) * span + (i + 2 + k % 2)
				corner[k] = regions[index]
				corner_bits[k] = bits[index]
				union |= bits[index]
				if regions[index] != corner[0] or (regions[index] >= 0 and lows[index] != regions[index]):
					mixed = true
			var at: Vector2 = Vector2(vx, vy) * size + Vector2(size, size) * 0.5
			var h: int = _cell_hash(vx, vy, 17)
			if mixed:
				# 지역 섞기: 수도 땅(수도·헬그림 칸), 헬그림 땅(헬그림 칸)
				var mask_capital: int = 0
				var mask_hell: int = 0
				for k: int in 4:
					if corner[k] == 0 or corner[k] == 1:
						mask_capital |= 1 << k
					if corner[k] == 0:
						mask_hell |= 1 << k
				if mask_capital != 0:
					_append_edge(edges, ORDER_GROUND_CAPITAL, 1, mask_capital, h, at)
				if mask_hell != 0:
					_append_edge(edges, ORDER_GROUND_HELL, 0, mask_hell, h, at)
			# 지형 층 (아래 층부터)
			var order: int = 0
			while union >> order != 0:
				if union & (1 << order):
					var mask: int = 0
					var region: int = -1
					var first_k: int = -1
					for k: int in 4:
						if corner_bits[k] & (1 << order):
							mask |= 1 << k
							if region < 0:
								# 숲 그림 칸(-1)은 숲 줄 (trail_forest)
								region = REGION_FOREST if corner[k] < 0 else corner[k]
								first_k = k
					var before: int = edges.size()
					_append_edge(edges, order, maxi(region, 0), mask, h, at)
					if ExploreTiles.is_flow_layer(order) and edges.size() > before:
						# 흐름 방향: 강인 첫 칸의 왼쪽과 오른쪽이 모두 강이거나 위나 아래가 강이 아니면 동서, 아니면 남북 (README)
						var flow_cell: Vector2i = Vector2i(vx + first_k % 2, vy + first_k / 2)
						if not _flows_east(flow_cell):
							edges[before + 4] += ExploreTiles.river_frames() * 32.0
						_flow_texture = int(edges[before + 2])
				order += 1
	return [base, edges]


## 붉은 강(다리 칸 포함)이 그 칸에서 동서로 흐르는지 (README "river.png").
func _flows_east(cell: Vector2i) -> bool:
	if _is_river(cell + Vector2i.LEFT) and _is_river(cell + Vector2i.RIGHT):
		return true
	return not (_is_river(cell + Vector2i.UP) and _is_river(cell + Vector2i.DOWN))


func _is_river(cell: Vector2i) -> bool:
	var terrain: int = _map.terrain_at(cell)
	return terrain == ExploreMapData.Terrain.RED_RIVER or terrain == ExploreMapData.Terrain.BRIDGE


## 층 타일 하나. region은 그 층인 첫 칸의 지역 (README: 두 지역에 걸치면 첫 칸의 줄).
func _append_edge(list: PackedFloat32Array, order: int, region: int, mask: int, h: int, at: Vector2) -> void:
	var texture: Texture2D = ExploreTiles.layer_texture(order, region)
	if texture == null:
		return
	var rect: Rect2 = ExploreTiles.layer_rect(order, region, mask, h)
	list.append_array([at.x, at.y, _texture_index(texture), rect.position.x, rect.position.y])


## 칸 땅 그림 (ground.png 줄): 수도는 마른 풀에 짓밟힌 땅을 섞고 (북쪽일수록 많이 [임시] 10~45%), 헬그림은 갈라진 땅 20% [임시].
func _ground_tile_for(cell: Vector2i, region: int, h: int) -> Array:
	if region == 0:
		var cracked: bool = (h >> 4) % 100 < 20
		return ExploreTiles.ground_tile("hell_cracked" if cracked else "hell", ORDER_GROUND_HELL, h)
	var top: float = float(_map.region_height)
	var north: float = clampf(1.0 - (cell.y - top) / top, 0.0, 1.0)
	var worn: bool = (h >> 4) % 100 < int(10.0 + 35.0 * north)
	return ExploreTiles.ground_tile("capital_worn" if worn else "capital", ORDER_GROUND_CAPITAL, h)


## 맵 에디터가 칸의 지형을 바꿨다: 그 칸에 닿는 꼭짓점 묶음을 다시 계산하게 한다.
## 칸 둘레(샛길이 옆 칸 모래를 보므로 한 칸 더)의 묶음을 다시 계산하게 한다.
func invalidate_cell(cell: Vector2i) -> void:
	for dy: int in [-2, -1, 0, 1]:
		for dx: int in [-2, -1, 0, 1]:
			var v: Vector2i = cell + Vector2i(dx, dy)
			_surface_chunks.erase(Vector2i(floori(v.x / float(SURFACE_CHUNK)), floori(v.y / float(SURFACE_CHUNK))))


## 안개: 꼭짓점마다 네 칸 중 안 밝혀진 칸으로 모양을 골라 덮는다. 안개 칸은 꽉 차고 밝은 칸 가장자리로 번진다
## (밝혀진 칸 속은 가리지 않는다). 판정은 그대로다.
func _draw_fog(first: Vector2i, last: Vector2i) -> void:
	if editor_mode:
		return
	var size: float = float(_map.cell_size)
	var fog: Texture2D = ExploreTiles.fog_sheet()
	for vy: int in range(first.y - 1, last.y + 1):
		for vx: int in range(first.x - 1, last.x + 1):
			var mask: int = 0
			for k: int in 4:
				var cell: Vector2i = Vector2i(vx + k % 2, vy + k / 2)
				var clamped: Vector2i = Vector2i(clampi(cell.x, 0, _map.width - 1), clampi(cell.y, 0, _map.height - 1))
				if not _revealed(clamped):
					mask |= 1 << k
			if mask == 0:
				continue
			var at: Vector2 = Vector2(vx, vy) * size + Vector2(size, size) * 0.5
			if mask == 15:
				draw_rect(Rect2(at, Vector2(size, size)), ExploreTiles.FOG_COLOR)
			else:
				draw_texture_rect_region(fog, Rect2(at, Vector2(size, size)), Rect2(mask * 32, 0, 32, 32))


## 메르카나의 숲 그림 밖 칸의 물체 (땅은 _draw_surfaces가 깔았다): 나무, 바위, 동굴 입구, 무너진 건물·성벽, 전쟁 흔적,
## 모래 언덕, 다리, 마법 건물, 움직이는 물결·불씨, 드문드문 장식. 높은 것은 오른쪽 아래로 그림자를 드리운다. [임시] 도형 그림.
func _draw_cell_object(cell: Vector2i) -> void:
	if _layer_table.is_empty():
		_build_layer_table()
	var x: int = cell.x
	var y: int = cell.y
	var region: int = _display_region(cell)
	var terrain: int = _map.terrain_at(cell)
	var p: Vector2 = Vector2(cell * _map.cell_size)
	var h: int = _cell_hash(x, y)
	if _dungeon and _cave_wall_bit != 0:
		_draw_dungeon_object(cell, p, terrain, region)
		return
	if ExploreTiles.decor_texture() != null and _draw_decor(cell, p, terrain, region):
		return
	match terrain:
		ExploreMapData.Terrain.RED_RIVER, ExploreMapData.Terrain.LAKE:
			if terrain == ExploreMapData.Terrain.RED_RIVER and _flow_texture >= 0:
				return
			var kinds: Array = [ExploreMapData.Terrain.RED_RIVER, ExploreMapData.Terrain.BRIDGE] if terrain == ExploreMapData.Terrain.RED_RIVER else [terrain]
			if _same_around(cell, kinds):
				var light: Color = COLOR_RED_RIVER_LIGHT if terrain == ExploreMapData.Terrain.RED_RIVER else COLOR_WATER_LIGHT
				var shift: float = fposmod(_time * 6.0 + (x * 7 + y * 3), 22.0)
				draw_rect(Rect2(p + Vector2(shift, 10), Vector2(7, 1)), Color(light, 0.8))
				draw_rect(Rect2(p + Vector2(fposmod(shift + 11.0, 22.0) + 3, 22), Vector2(5, 1)), Color(light, 0.6))
		ExploreMapData.Terrain.BRIDGE:
			_draw_bridge(cell, p)
		ExploreMapData.Terrain.FOREST:
			_draw_cell_trees(p, h, region)
		ExploreMapData.Terrain.ROCK:
			if _art_rock:
				_draw_inner_boulder(cell, p, region)
			elif h % 3 != 0:
				_draw_boulder(p + Vector2((h >> 4) % 9 - 4, (h >> 7) % 7 - 6), h,
						COLOR_RED_ROCK if region == 0 else COLOR_ROCK, COLOR_RED_ROCK_DARK if region == 0 else COLOR_ROCK_DARK)
		ExploreMapData.Terrain.CAVE:
			if _art_rock:
				_draw_object(CAVE_OBJECTS[region], p + Vector2(16, 32))
				return
			# 바위 덩이에 뚫린 입구 (아래가 열린 검은 굴)
			draw_rect(Rect2(p + Vector2(8, 11), Vector2(16, 21)), COLOR_ROCK_DARK.darkened(0.4))
			draw_rect(Rect2(p + Vector2(10, 9), Vector2(12, 3)), COLOR_ROCK_DARK.darkened(0.4))
			draw_rect(Rect2(p + Vector2(10, 13), Vector2(12, 19)), COLOR_CAVE)
			draw_rect(Rect2(p + Vector2(12, 11), Vector2(8, 2)), COLOR_CAVE)
		ExploreMapData.Terrain.PAVED:
			if region == 0 and h % 7 == 0:
				draw_rect(Rect2(p + Vector2(14, 21), Vector2(4, 4)), Color(COLOR_MAGIC_GLOW, 0.5 + 0.3 * sin(_time * 2.0 + x)))
		ExploreMapData.Terrain.RUIN:
			if not _art_ruin:
				_draw_ruin(cell, p, h)
		ExploreMapData.Terrain.WALL_RUIN:
			if not _art_wall_ruin:
				_draw_shadow(Rect2(p + Vector2(3, 10), Vector2(32, 24)))
				_draw_wall_ruin(p, h)
		ExploreMapData.Terrain.SCORCHED:
			if h % 5 == 0:
				draw_rect(Rect2(p + Vector2(h % 24 + 4, 20), Vector2(2, 2)), Color(COLOR_EMBER, 0.4 + 0.4 * sin(_time * 3.0 + y)))
			elif h % 9 == 1:
				# 탄 그루터기
				_draw_shadow(Rect2(p + Vector2(15, 22), Vector2(8, 4)))
				draw_rect(Rect2(p + Vector2(12, 16), Vector2(6, 9)), COLOR_SCORCHED_DARK)
				draw_rect(Rect2(p + Vector2(13, 15), Vector2(4, 2)), COLOR_SCORCHED.lightened(0.15))
		ExploreMapData.Terrain.DEBRIS:
			_draw_debris(p, h)
		ExploreMapData.Terrain.SAND:
			if h % 4 == 0:
				draw_rect(Rect2(p + Vector2(h % 20 + 4, (h >> 4) % 22 + 5), Vector2(8, 1)), COLOR_DUNE)
		ExploreMapData.Terrain.DUNE:
			# 동서로 길쭉한 언덕: 밝은 윗면, 어두운 남쪽 면 (모래 언덕 층 그림이 오면 그것이 그린다)
			if ExploreTiles.has_art(ExploreTiles.order_of("dune")):
				return
			for row: int in 2:
				var offset: int = (x * 5 + row * 11) % 8
				draw_rect(Rect2(p + Vector2(offset - 4, row * 14 + 6), Vector2(30, 3)), COLOR_SAND_A.lightened(0.12))
				draw_rect(Rect2(p + Vector2(offset - 2, row * 14 + 9), Vector2(26, 2)), COLOR_DUNE)
				draw_rect(Rect2(p + Vector2(offset, row * 14 + 11), Vector2(22, 1)), COLOR_DUNE_DARK)
		ExploreMapData.Terrain.MAGIC:
			if _art_magic:
				_draw_magic_objects(cell, p)
			else:
				_draw_magic_building(cell, p)
		ExploreMapData.Terrain.GROUND:
			_draw_ground_deco(p, h, region)


## decor.png 장식 (README "decor.png" 놓는 규칙, 칸 안 자리와 고르기는 칸 좌표 해시, [임시] 비율). 그린 지형이면 true.
## 수도·헬그림의 나무 칸은 나무 하나(칸 위쪽), 60%는 하나 더(아래쪽). 부서진 무기는 물건 하나, 50%는 하나 더.
## 불탄 땅 12%에 그루터기 (약 10%에 불씨), 모래 3%에 뼈, 헬그림 땅 5%에 덤불이나 뼈, 수도 땅 7%에 풀포기나 부스러기.
func _draw_decor(cell: Vector2i, p: Vector2, terrain: int, region: int) -> bool:
	var roll: int = _cell_hash(cell.x, cell.y, 101) % 1000
	var jx: int = _cell_hash(cell.x, cell.y, 102) % 10
	var jy: int = _cell_hash(cell.x, cell.y, 103) % 6
	match terrain:
		ExploreMapData.Terrain.FOREST:
			var trees: Array[String] = DEAD_TREES if region == 0 else DRY_TREES
			_draw_decor_piece(trees[_cell_hash(cell.x, cell.y, 104) % trees.size()], p + Vector2(9 + jx, 18), cell)
			if roll < 600:
				_draw_decor_piece(trees[_cell_hash(cell.x, cell.y, 105) % trees.size()], p + Vector2(18 + (jx >> 1), 31), cell)
		ExploreMapData.Terrain.DEBRIS:
			var items: Array[String] = DEBRIS_ITEMS.duplicate()
			items.append("skull_hell" if region == 0 else "skull_capital")
			_draw_decor_piece(items[_cell_hash(cell.x, cell.y, 106) % items.size()], p + Vector2(10 + jx, 16 + jy), cell)
			if roll < 500:
				_draw_decor_piece(items[_cell_hash(cell.x, cell.y, 107) % items.size()], p + Vector2(20 + (jx >> 1), 28), cell)
		ExploreMapData.Terrain.SCORCHED:
			var foot: Vector2 = p + Vector2(10 + jx, 18 + jy)
			if roll < 120:
				_draw_decor_piece("burnt_stump", foot, cell)
			if _cell_hash(cell.x, cell.y, 108) % 100 < 10:
				# 불씨: 그루터기 위나 땅 위
				var at: Vector2 = foot + Vector2(-2, -12) if roll < 120 else p + Vector2(6 + _cell_hash(cell.x, cell.y, 109) % 20, 10 + jy * 2)
				_draw_anim("ember", at, _cell_hash(cell.x, cell.y, 110))
		ExploreMapData.Terrain.SAND:
			if roll < 30:
				_draw_decor_piece("bones_hell" if roll < 15 else "skull_hell", p + Vector2(10 + jx, 18 + jy), cell)
		ExploreMapData.Terrain.GROUND:
			if region == 0 and roll < 50:
				_draw_decor_piece("thorn_bush" if roll < 30 else "bones_hell", p + Vector2(10 + jx, 18 + jy), cell)
			elif region == 1 and roll < 70:
				_draw_decor_piece("dry_clump" if roll < 50 else "rubble", p + Vector2(10 + jx, 18 + jy), cell)
		_:
			return false
	return true


## decor.png 그림 하나 (아래 가운데 = foot). 찢긴 깃발은 anim.png의 펄럭이는 깃발로 그린다.
func _draw_decor_piece(id: String, foot: Vector2, cell: Vector2i) -> void:
	if id == "banner_torn" and ExploreTiles.anim_rect(id, 0.0) != Rect2i():
		var frame: Rect2i = ExploreTiles.anim_rect(id, _time, _cell_hash(cell.x, cell.y, 111))
		var top: Vector2 = Vector2(roundf(foot.x - floorf(frame.size.x * 0.5)), roundf(foot.y - frame.size.y))
		draw_texture_rect_region(ExploreTiles.anim_texture(), Rect2(top, frame.size), Rect2(frame))
		return
	var rect: Rect2i = ExploreTiles.decor_rect(id)
	if rect.size == Vector2i.ZERO:
		return
	var top_left: Vector2 = Vector2(roundf(foot.x - floorf(rect.size.x * 0.5)), roundf(foot.y - rect.size.y))
	draw_texture_rect_region(ExploreTiles.decor_texture(), Rect2(top_left, rect.size), Rect2(rect))


## anim.png 그림 한 장을 왼쪽 위 = at에 그린다 (offset: 칸마다 시작 장을 비킨다).
func _draw_anim(id: String, at: Vector2, offset: int) -> void:
	var frame: Rect2i = ExploreTiles.anim_rect(id, _time, offset)
	if frame.size == Vector2i.ZERO:
		return
	draw_texture_rect_region(ExploreTiles.anim_texture(), Rect2(at.round(), frame.size), Rect2(frame))


## 더하기 섞기로 그릴 빛 (수정 빛, 창 빛): 이번 그리기에서 모아 두고 _glow_layer가 그린다. center = 그림 가운데.
func _add_glow(id: String, center: Vector2, offset: int) -> void:
	var frame: Rect2i = ExploreTiles.anim_rect(id, _time, offset)
	if frame.size == Vector2i.ZERO:
		return
	_glows.append([Rect2((center - Vector2(frame.size) * 0.5).round(), frame.size), Rect2(frame)])


func _draw_glows() -> void:
	var texture: Texture2D = ExploreTiles.anim_texture()
	if texture == null:
		return
	for glow: Array in _glows:
		_glow_layer.draw_texture_rect_region(texture, glow[0], glow[1])


## objects.png 그림 하나를 아래 가운데가 foot에 오도록 그린다.
func _draw_object(id: String, foot: Vector2) -> void:
	var rect: Rect2i = ExploreTiles.object_rect(id)
	if rect.size == Vector2i.ZERO:
		return
	var top_left: Vector2 = Vector2(roundf(foot.x - floorf(rect.size.x * 0.5)), roundf(foot.y - rect.size.y))
	draw_texture_rect_region(ExploreTiles.objects_texture(), Rect2(top_left, rect.size), Rect2(rect))


## 바위 덩이 안쪽(둘레 8칸이 모두 바위·동굴) 칸에 드문드문 큰 돌 (README: 45%, 칸 안 자리도 해시).
func _draw_inner_boulder(cell: Vector2i, p: Vector2, region: int) -> void:
	var h: int = _cell_hash(cell.x, cell.y, 95)
	if h % 100 >= 45:
		return
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var near: int = _map.terrain_at(cell + Vector2i(dx, dy))
			if near != ExploreMapData.Terrain.ROCK and near != ExploreMapData.Terrain.CAVE:
				return
	var id: String = BOULDER_OBJECTS[region] + ("_a" if (h >> 7) % 2 == 0 else "_b")
	_draw_object(id, p + Vector2(8 + (h >> 8) % 16, 18 + (h >> 12) % 10))


## 마법 건물: 2x2칸 건물(마법 탑)은 가운데에 탑, 큰 건물의 안쪽 칸에는 드문드문 수정 (README "objects.png").
func _draw_magic_objects(cell: Vector2i, p: Vector2) -> void:
	var magic: int = ExploreMapData.Terrain.MAGIC
	var right: bool = _map.terrain_at(cell + Vector2i.RIGHT) == magic
	var down: bool = _map.terrain_at(cell + Vector2i.DOWN) == magic
	var left: bool = _map.terrain_at(cell + Vector2i.LEFT) == magic
	var up: bool = _map.terrain_at(cell + Vector2i.UP) == magic
	if right and down and not left and not up and _map.terrain_at(cell + Vector2i(2, 0)) != magic \
			and _map.terrain_at(cell + Vector2i(0, 2)) != magic:
		_draw_object("magic_tower", p + Vector2(32, 38))
		# 탑 창 둘 (탑 그림의 x 10~11, y 25~29·34~37): 탑 왼쪽 위 = 칸 + (20, -6)
		var tower_h: int = _cell_hash(cell.x, cell.y, 112)
		_add_glow("window_glow", p + Vector2(31, 21), tower_h)
		_add_glow("window_glow", p + Vector2(31, 29.5), tower_h + 1)
	elif left and right and up and down:
		var h: int = _cell_hash(cell.x, cell.y, 93)
		if h % 100 < 12:
			var big: bool = (h >> 7) % 2 == 0
			_draw_object("crystal_big" if big else "crystal_small", p + Vector2(16, 20))
			_add_glow("crystal_glow", p + Vector2(16, 9.0 if big else 13.5), h)


## 네 방향 이웃이 모두 kinds 중 하나인지 (물결은 물가에서 떨어진 칸에만 그린다).
func _same_around(cell: Vector2i, kinds: Array) -> bool:
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not kinds.has(_map.terrain_at(cell + side)):
			return false
	return true


## 높은 것의 그림자 (빛이 왼쪽 위에서 와서 오른쪽 아래 바닥에 진다, docs/art/explore_map.md 2장).
func _draw_shadow(rect: Rect2) -> void:
	draw_rect(rect, COLOR_SHADOW)


## 땅의 드문드문 장식 [임시]: 수도는 마른 풀포기·돌·뼈, 헬그림은 금·돌 부스러기·뼈.
func _draw_ground_deco(p: Vector2, h: int, region: int) -> void:
	var pick: int = h % 9
	var spot: Vector2 = p + Vector2((h >> 4) % 22 + 4, (h >> 8) % 20 + 6)
	if region == 0:
		match pick:
			0, 1:
				draw_rect(Rect2(spot, Vector2(5, 1)), COLOR_RED_ROCK_DARK)
				draw_rect(Rect2(spot + Vector2(4, 1), Vector2(3, 1)), COLOR_RED_ROCK_DARK)
			2:
				draw_rect(Rect2(spot, Vector2(3, 2)), COLOR_RED_ROCK)
				draw_rect(Rect2(spot + Vector2(0, 2), Vector2(3, 1)), COLOR_RED_ROCK_DARK)
			3:
				if (h >> 12) % 3 == 0:
					_draw_bone(spot)
	else:
		match pick:
			0, 1, 2:
				var tuft: Color = COLOR_DRY_GRASS if pick != 1 else COLOR_DRY_GRASS_LIGHT
				draw_rect(Rect2(spot, Vector2(1, 3)), tuft)
				draw_rect(Rect2(spot + Vector2(2, -1), Vector2(1, 4)), tuft)
				draw_rect(Rect2(spot + Vector2(4, 0), Vector2(1, 3)), tuft)
			3:
				draw_rect(Rect2(spot, Vector2(3, 2)), COLOR_ROCK)
				draw_rect(Rect2(spot + Vector2(0, 2), Vector2(3, 1)), COLOR_ROCK_DARK)
			4:
				if (h >> 12) % 4 == 0:
					_draw_bone(spot)


func _draw_bone(spot: Vector2) -> void:
	draw_rect(Rect2(spot, Vector2(6, 1)), COLOR_BONE)
	draw_rect(Rect2(spot + Vector2(-1, -1), Vector2(2, 3)), COLOR_BONE)
	draw_rect(Rect2(spot + Vector2(5, -1), Vector2(2, 3)), COLOR_BONE)


## 다리: 강 방향에 맞춘 나무 널판 (오른쪽 아래로 그림자).
func _draw_bridge(cell: Vector2i, p: Vector2) -> void:
	var sheet: Texture2D = ExploreTiles.bridge_texture()
	if sheet != null:
		# 칸마다 한 장 (README "bridge.png"): 줄 = 방향, 열 = 끝 자리 x 4 + 너비 자리
		var vertical: bool = _is_bridge_vertical(cell)
		var along: Vector2i = Vector2i.DOWN if vertical else Vector2i.RIGHT
		var across: Vector2i = Vector2i.RIGHT if vertical else Vector2i.DOWN
		var end: int = 0 if not _is_bridge(cell - along) else (2 if not _is_bridge(cell + along) else 1)
		var a: bool = _is_bridge(cell - across)
		var b: bool = _is_bridge(cell + across)
		var side: int = 1 if a and b else (2 if a else (0 if b else 3))
		draw_texture_rect_region(sheet, Rect2(p, Vector2(32, 32)), Rect2((end * 4 + side) * 32, (0 if vertical else 1) * 32, 32, 32))
		return
	if _is_bridge_vertical(cell):
		_draw_shadow(Rect2(p + Vector2(6, 2), Vector2(26, 30)))
		draw_rect(Rect2(p + Vector2(3, 0), Vector2(26, 32)), COLOR_BRIDGE_DARK)
		for i: int in 4:
			draw_rect(Rect2(p + Vector2(4, i * 8 + 1), Vector2(24, 6)), COLOR_BRIDGE)
			draw_rect(Rect2(p + Vector2(4, i * 8 + 1), Vector2(24, 1)), COLOR_BRIDGE.lightened(0.15))
	else:
		_draw_shadow(Rect2(p + Vector2(2, 6), Vector2(30, 26)))
		draw_rect(Rect2(p + Vector2(0, 3), Vector2(32, 26)), COLOR_BRIDGE_DARK)
		for i: int in 4:
			draw_rect(Rect2(p + Vector2(i * 8 + 1, 4), Vector2(6, 24)), COLOR_BRIDGE)
			draw_rect(Rect2(p + Vector2(i * 8 + 1, 4), Vector2(1, 24)), COLOR_BRIDGE.lightened(0.15))


## 메르카나의 숲의 샛길 [임시]: 풀밭 위에 밟혀 드러난 좁은 흙 (칸 가운데 덩이와 이웃 샛길·흙길 쪽으로 뻗는 팔).
## 가장자리는 짙은 흙, 군데군데 풀이 덮는다.
func _draw_forest_trail(cell: Vector2i, rect: Rect2, h: int) -> void:
	var p: Vector2 = rect.position
	draw_rect(rect, FOREST_GRASS)
	var half: float = 5.0 + float(h % 3)
	var parts: Array[Rect2] = [Rect2(p + Vector2(16 - half, 16 - half), Vector2(half * 2, half * 2))]
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var near: int = _map.terrain_at(cell + side)
		if near != ExploreMapData.Terrain.TRAIL and near != ExploreMapData.Terrain.ROAD:
			continue
		var w: float = half * 2 - 2
		match side:
			Vector2i.LEFT:
				parts.append(Rect2(p + Vector2(0, 16 - w * 0.5), Vector2(16, w)))
			Vector2i.RIGHT:
				parts.append(Rect2(p + Vector2(16, 16 - w * 0.5), Vector2(16, w)))
			Vector2i.UP:
				parts.append(Rect2(p + Vector2(16 - w * 0.5, 0), Vector2(w, 16)))
			_:
				parts.append(Rect2(p + Vector2(16 - w * 0.5, 16), Vector2(w, 16)))
	for part: Rect2 in parts:
		draw_rect(part.grow(1.0).intersection(rect), FOREST_DIRT_DARK)
	for part: Rect2 in parts:
		draw_rect(part, FOREST_DIRT)
	# 길 위로 조금 덮은 풀
	for i: int in 3:
		var dot: int = _cell_hash(cell.x, cell.y, i + 51)
		draw_rect(Rect2(p + Vector2(dot % 14 + 9, (dot >> 5) % 14 + 9), Vector2(1, 2)), FOREST_GRASS_DARK)


## 메르카나의 숲의 땅 (타일 그림 색): 풀밭과 풀 포기, 숲 바닥, 흙길, 호수와 돌 물가, 바위 칸의 풀밭, 동굴 입구.
## 나무와 바위 그림은 _draw_forest_props가 땅을 다 그린 뒤 그린다.
func _draw_forest_ground(cell: Vector2i, rect: Rect2, terrain: int, h: int) -> void:
	var p: Vector2 = rect.position
	match terrain:
		ExploreMapData.Terrain.ROAD:
			draw_rect(rect, FOREST_DIRT)
			var road: int = ExploreMapData.Terrain.ROAD
			# 길 가장자리: 풀 쪽에 짙은 흙 테두리와 풀이 조금 덮인 모양
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _map.terrain_at(cell + side) == road:
					continue
				draw_rect(_side_rect(p, side, 3.0), FOREST_DIRT_DARK)
				draw_rect(_side_rect(p, side, 2.0), FOREST_GRASS)
			for i: int in 3:
				var dot: int = _cell_hash(cell.x, cell.y, i + 31)
				draw_rect(Rect2(p + Vector2(dot % 22 + 5, (dot >> 5) % 22 + 5), Vector2(2, 1)), FOREST_DIRT_DARK)
			_draw_round_corners(cell, p, "road", [road], ROAD_EDGE, ROAD_EDGE_COLORS, 10)
		ExploreMapData.Terrain.TRAIL:
			if _layer_table.is_empty():
				_build_layer_table()
			if _art_trail_forest:
				draw_rect(rect, FOREST_GRASS)
			else:
				_draw_forest_trail(cell, rect, h)
		_:
			# 풀밭. 숲 칸도 바닥은 같은 풀밭이고 나무(배경이 투명한 타일 그림)만 위에 얹는다:
			# 바닥 색이 다르면 칸 경계가 1자로 드러나기 때문이다.
			draw_rect(rect, FOREST_GRASS)
			for i: int in 2 + h % 3:
				var dot: int = _cell_hash(cell.x, cell.y, i + 41)
				var tuft: Vector2 = p + Vector2(dot % 26 + 2, (dot >> 5) % 24 + 4)
				var color: Color = FOREST_GRASS_DARK if i % 2 == 0 else FOREST_GRASS_LIGHT
				draw_rect(Rect2(tuft, Vector2(1, 2)), color)
				draw_rect(Rect2(tuft + Vector2(2, -1), Vector2(1, 3)), color)
			if h % 11 == 0:
				# 작은 꽃
				var spot: Vector2 = p + Vector2((h >> 3) % 22 + 5, (h >> 6) % 20 + 6)
				draw_rect(Rect2(spot, Vector2(2, 2)), FOREST_FLOWERS[(h >> 2) % FOREST_FLOWERS.size()])
				draw_rect(Rect2(spot + Vector2(5, 3), Vector2(2, 2)), FOREST_FLOWERS[(h >> 5) % FOREST_FLOWERS.size()])


func _in_rects(rects: Array[Rect2], point: Vector2) -> bool:
	for rect: Rect2 in rects:
		if rect.has_point(point):
			return true
	return false


## 메르카나의 숲 호수: 칸 네 개의 가운데마다 물가 타일을 놓아 물가가 칸 모양이 아닌 곡선이 되게 한다.
## 호수 칸의 땅은 풀밭으로 그려 두고(_draw_forest_ground), 그 위에 물과 돌 물가를 덮는다. 안개는 나중에 위에 덮인다.
func _draw_lake_shores(first: Vector2i, last: Vector2i) -> void:
	var size: float = float(_map.cell_size)
	# 칸마다 한 번만 본다 (꼭짓점마다 네 칸, 물결은 다섯 칸을 본다).
	var origin: Vector2i = first - Vector2i(2, 2)
	var span: Vector2i = last - first + Vector2i(5, 5)
	var lakes: PackedByteArray = PackedByteArray()
	lakes.resize(span.x * span.y)
	var any: bool = false
	for j: int in span.y:
		for i: int in span.x:
			if _is_forest_lake(origin + Vector2i(i, j)):
				lakes[j * span.x + i] = 1
				any = true
	if not any:
		return
	for y: int in range(first.y - 1, last.y + 1):
		for x: int in range(first.x - 1, last.x + 1):
			var index: int = 0
			for k: int in 4:
				if lakes[(y + k / 2 - origin.y) * span.x + (x + k % 2 - origin.x)] == 1:
					index |= 1 << k
			if index == 0:
				continue
			var at: Vector2 = Vector2(x, y) * size + Vector2(size, size) * 0.5
			draw_texture_rect_region(LAKE_SHORE_SHEET, Rect2(at, Vector2(32, 32)), Rect2(index * 32, 0, 32, 32))
	# 물결: 둘레가 모두 물인 칸에만 (물가 돌에 겹치지 않게)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			var at: int = (y - origin.y) * span.x + (x - origin.x)
			if lakes[at] != 1 or not _revealed(cell):
				continue
			var open: bool = lakes[at - 1] == 1 and lakes[at + 1] == 1 and lakes[at - span.x] == 1 and lakes[at + span.x] == 1
			if not open:
				continue
			var p: Vector2 = Vector2(cell) * size
			if ExploreTiles.anim_texture() != null:
				if lakes[at - span.x - 1] == 1 and lakes[at - span.x + 1] == 1 and lakes[at + span.x - 1] == 1 and lakes[at + span.x + 1] == 1:
					_draw_anim("lake_ripple", p, _cell_hash(x, y, 113))
				continue
			var shift: float = fposmod(_time * 5.0 + (x * 7 + y * 3), 22.0)
			draw_rect(Rect2(p + Vector2(shift, 9), Vector2(6, 1)), FOREST_WATER_LIGHT)
			draw_rect(Rect2(p + Vector2(fposmod(shift + 11.0, 22.0) + 4, 22), Vector2(5, 1)), FOREST_WATER_LIGHT)


func _is_forest_lake(cell: Vector2i) -> bool:
	return _map.has_cell(cell) and _map.terrain_at(cell) == ExploreMapData.Terrain.LAKE and _display_region(cell) == REGION_FOREST


## 둥근 모서리: 같은 땅이 아닌 쪽 가장자리 띠(직선)가 만나는 모서리를 곡선으로 다듬는다.
## 바깥 모서리(위·옆이 모두 다른 땅)는 반지름 radius로 깎아 바깥을 풀밭으로 칠하고, 안쪽 모서리(위·옆은 같고
## 대각선만 다른 땅)는 모서리 점을 중심으로 띠를 둥글게 이어 칸 경계가 1자로 꺾이지 않게 한다.
## thickness: 바깥(다른 땅 쪽)부터 띠 두께들. colors: [바깥 땅, 띠들 …, 안쪽 땅] (thickness보다 2개 많다).
func _draw_round_corners(cell: Vector2i, p: Vector2, style: String, same: Array, thickness: Array[int], colors: Array[Color], radius: int) -> void:
	for corner: Vector2i in CORNER_DIRS:
		var side_x: bool = same.has(_map.terrain_at(cell + Vector2i(corner.x, 0)))
		var side_y: bool = same.has(_map.terrain_at(cell + Vector2i(0, corner.y)))
		var runs: Array[PackedInt32Array]
		if not side_x and not side_y:
			runs = _corner_runs(style + "_out", thickness, radius, true)
		elif side_x and side_y and not same.has(_map.terrain_at(cell + corner)):
			runs = _corner_runs(style + "_in", thickness, radius, false)
		else:
			continue
		for run: PackedInt32Array in runs:
			var x: int = run[1] if corner.x < 0 else 32 - run[1] - run[2]
			var y: int = run[0] if corner.y < 0 else 31 - run[0]
			draw_rect(Rect2(p + Vector2(x, y), Vector2(run[2], 1)), colors[run[3]])


## 왼쪽 위 모서리의 줄마다 같은 색 구간 [줄, 시작, 길이, 색 번호] (다른 모서리는 거울로 쓴다). 한 번 계산해 둔다.
## 바깥 모서리: 중심 (radius, radius) 원의 안쪽으로 들어온 깊이로 띠를 고른다. 원 밖은 바깥 땅(0).
## 안쪽 모서리: 모서리 점 (0, 0)에서 떨어진 거리로 띠를 고른다. 띠보다 멀면 그리지 않는다.
func _corner_runs(key: String, thickness: Array[int], radius: int, outer: bool) -> Array[PackedInt32Array]:
	if _corner_cache.has(key):
		return _corner_cache[key]
	var total: int = 0
	for t: int in thickness:
		total += t
	var size: int = radius if outer else total
	var runs: Array[PackedInt32Array] = []
	for j: int in size:
		var start: int = 0
		var current: int = -1
		for i: int in size + 1:
			var index: int = -1
			if i < size:
				var depth: float
				if outer:
					depth = float(radius) - Vector2(radius - i - 0.5, radius - j - 0.5).length()
				else:
					depth = Vector2(i + 0.5, j + 0.5).length()
				if outer and depth < 0.0:
					index = 0
				elif not outer and depth >= float(total):
					index = -1
				else:
					index = thickness.size() + 1
					var acc: float = 0.0
					for k: int in thickness.size():
						acc += thickness[k]
						if depth < acc:
							index = k + 1
							break
			if index != current:
				if current >= 0:
					runs.append(PackedInt32Array([j, start, i - start, current]))
				start = i
				current = index
	_corner_cache[key] = runs
	return runs


## 칸의 side 쪽 가장자리에 붙은 두께 thickness의 띠.
func _side_rect(p: Vector2, side: Vector2i, thickness: float) -> Rect2:
	match side:
		Vector2i.UP:
			return Rect2(p, Vector2(32, thickness))
		Vector2i.DOWN:
			return Rect2(p + Vector2(0, 32 - thickness), Vector2(32, thickness))
		Vector2i.LEFT:
			return Rect2(p, Vector2(thickness, 32))
		_:
			return Rect2(p + Vector2(32 - thickness, 0), Vector2(thickness, 32))


## 메르카나의 숲 칸의 물체 (타일 그림에서 잘라 낸 그림): 숲 칸은 나무 두 그루(뒤·앞), 바위 칸은 바위 두세 개,
## 풀밭에는 가끔 덤불·버섯·낙엽·작은 돌. 그림의 아래 가운데를 칸 안의 자리에 맞춘다.
func _draw_forest_props(cell: Vector2i) -> void:
	var terrain: int = _map.terrain_at(cell)
	var p: Vector2 = Vector2(cell * _map.cell_size)
	var h: int = _cell_hash(cell.x, cell.y, 5)
	match terrain:
		ExploreMapData.Terrain.FOREST:
			_draw_sheet(FOREST_TREES[h % FOREST_TREES.size()], p + Vector2(9 + (h >> 4) % 8, 18))
			_draw_sheet(FOREST_TREES[(h >> 3) % FOREST_TREES.size()], p + Vector2(18 + (h >> 7) % 8, 31))
		ExploreMapData.Terrain.GROUND:
			var pick: int = h % 40
			if pick < FOREST_GROUND_PROPS.size():
				_draw_sheet(FOREST_GROUND_PROPS[pick], p + Vector2(10 + (h >> 6) % 12, 26 + (h >> 9) % 4))


## 타일 그림의 한 조각을 아래 가운데가 foot에 오도록 그린다 (도트 1점 = 1px, 크기를 바꾸지 않는다).
func _draw_sheet(region: Rect2i, foot: Vector2) -> void:
	var top_left: Vector2 = foot - Vector2(floorf(region.size.x * 0.5), region.size.y)
	draw_texture_rect_region(FOREST_SHEET, Rect2(top_left, region.size), Rect2(region))


## 다리가 세로(위아래로 건넘)인지: 같은 세로 줄로 이어진 다리 칸 중 하나라도 왼쪽이나 오른쪽이 강이면 세로다
## (칸 하나로만 보면 강가의 다리 칸은 옆이 땅이라 가로로 잘못 골라진다. README "bridge.png").
func _is_bridge_vertical(cell: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
		var at: Vector2i = cell if step == Vector2i.UP else cell + step
		while _is_bridge(at):
			var left: int = _map.terrain_at(at + Vector2i.LEFT)
			var right: int = _map.terrain_at(at + Vector2i.RIGHT)
			if left == ExploreMapData.Terrain.RED_RIVER or right == ExploreMapData.Terrain.RED_RIVER:
				return true
			at += step
	return false


func _is_bridge(cell: Vector2i) -> bool:
	return _map.terrain_at(cell) == ExploreMapData.Terrain.BRIDGE


## 숲 칸 (메르카나의 숲 밖): 나무 두세 그루, 칸마다 자리가 조금씩 다르다. 오른쪽 아래로 그림자 [임시] 도형.
## 수도는 잎이 성긴 마른 나무, 헬그림은 잎 없는 검은 죽은 나무.
func _draw_cell_trees(p: Vector2, h: int, region: int) -> void:
	var spots: Array[Vector2] = [Vector2(8, 14), Vector2(22, 12), Vector2(12, 28), Vector2(25, 27)]
	var count: int = 2 + h % 2
	var used: int = 0
	for i: int in count:
		var pick: int = (h >> (i * 3)) % spots.size()
		while used & (1 << pick):
			pick = (pick + 1) % spots.size()
		used |= 1 << pick
		var foot: Vector2 = p + spots[pick] + Vector2((h >> (i + 5)) % 3 - 1, 0)
		if region == 0:
			_draw_dead_tree(foot, h >> i)
		else:
			_draw_dry_tree(foot, h >> i)


## 마른 나무: 줄기와 성긴 잎 덩이 셋 (외곽선, 왼쪽 위 밝은 면).
func _draw_dry_tree(foot: Vector2, h: int) -> void:
	_draw_shadow(Rect2(foot + Vector2(-2, -2), Vector2(12, 4)))
	draw_rect(Rect2(foot + Vector2(-1, -8), Vector2(3, 8)), COLOR_OBJECT_OUTLINE)
	draw_rect(Rect2(foot + Vector2(0, -8), Vector2(1, 8)), COLOR_DRY_TRUNK)
	var blobs: Array[Vector2] = [Vector2(-6, -15), Vector2(1, -18), Vector2(-2, -11)]
	for k: int in blobs.size():
		if k == 2 and h % 2 == 0:
			continue
		var b: Vector2 = foot + blobs[k] + Vector2((h >> k) % 3 - 1, 0)
		draw_rect(Rect2(b + Vector2(-1, -1), Vector2(9, 7)), COLOR_OBJECT_OUTLINE)
		draw_rect(Rect2(b, Vector2(7, 5)), COLOR_DRY_CROWN)
		draw_rect(Rect2(b + Vector2(0, 4), Vector2(7, 1)), COLOR_DRY_CROWN_DARK)
		draw_rect(Rect2(b + Vector2(1, 0), Vector2(3, 2)), COLOR_DRY_CROWN_LIGHT)


## 죽은 나무: 잎 없는 검은 줄기와 갈라진 가지 (붉은 빛을 받은 가장자리).
func _draw_dead_tree(foot: Vector2, h: int) -> void:
	_draw_shadow(Rect2(foot + Vector2(-1, -2), Vector2(10, 3)))
	draw_rect(Rect2(foot + Vector2(-1, -14), Vector2(2, 14)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(-1, -14), Vector2(1, 12)), COLOR_DEAD_TREE_LIGHT)
	var lean: int = 1 if h % 2 == 0 else -1
	draw_rect(Rect2(foot + Vector2(1 if lean > 0 else -5, -11), Vector2(4, 1)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(4 if lean > 0 else -6, -14), Vector2(1, 3)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(-4 if lean > 0 else 1, -8), Vector2(3, 1)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(-4 if lean > 0 else 3, -10), Vector2(1, 2)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(-2, -17), Vector2(1, 3)), COLOR_DEAD_TREE)
	draw_rect(Rect2(foot + Vector2(1, -16), Vector2(1, 2)), COLOR_DEAD_TREE)


## 바위 덩이 위의 큰 돌 (바위 땅 타일 위에 얹어 덩이가 울퉁불퉁해 보이게).
func _draw_boulder(p: Vector2, h: int, color: Color, dark: Color) -> void:
	_draw_shadow(Rect2(p + Vector2(12, 20), Vector2(16, 5)))
	draw_rect(Rect2(p + Vector2(9, 10), Vector2(16, 13)), COLOR_OBJECT_OUTLINE)
	draw_rect(Rect2(p + Vector2(10, 11), Vector2(14, 11)), color)
	draw_rect(Rect2(p + Vector2(10, 18), Vector2(14, 4)), dark)
	draw_rect(Rect2(p + Vector2(11, 11), Vector2(6, 2)), color.lightened(0.25))
	if h % 4 == 0:
		draw_rect(Rect2(p + Vector2(18, 13), Vector2(1, 4)), dark)


## 무너진 건물: 이어진 건물 칸은 한 채로 보이게, 바깥쪽 둘레에만 벽을 세운다. 벽은 높이가 들쭉날쭉하고 군데군데 무너져 있다.
## 안쪽은 돌 부스러기와 부러진 들보가 흩어진 바닥.
func _draw_ruin(cell: Vector2i, p: Vector2, h: int) -> void:
	var ruin: int = ExploreMapData.Terrain.RUIN
	var up: bool = _map.terrain_at(cell + Vector2i.UP) == ruin
	var down: bool = _map.terrain_at(cell + Vector2i.DOWN) == ruin
	var left: bool = _map.terrain_at(cell + Vector2i.LEFT) == ruin
	var right: bool = _map.terrain_at(cell + Vector2i.RIGHT) == ruin
	# 바닥의 돌 부스러기
	for i: int in 3:
		var dot: int = _cell_hash(cell.x, cell.y, i + 21)
		draw_rect(Rect2(p + Vector2(dot % 24 + 4, (dot >> 5) % 20 + 6), Vector2(3 + dot % 3, 2)), COLOR_RUIN_WALL_DARK)
	if h % 3 == 0:
		# 부러진 들보 (불탄 나무)
		draw_rect(Rect2(p + Vector2(6 + h % 8, 14), Vector2(14, 2)), COLOR_SCORCHED_DARK)
		draw_rect(Rect2(p + Vector2(8 + h % 8, 16), Vector2(2, 2)), COLOR_SCORCHED_DARK)
	# 뒤쪽(위) 벽: 정면이 보이도록 높게, 윗면은 밝게. 칸마다 높이가 달라 무너진 모습이 된다.
	if not up:
		var tall: int = 6 + h % 12
		if (h >> 4) % 4 != 0:
			draw_rect(Rect2(p + Vector2(0, 0), Vector2(32, tall)), COLOR_RUIN_WALL)
			draw_rect(Rect2(p + Vector2(0, 0), Vector2(32, 2)), COLOR_RUIN_WALL_LIGHT)
			draw_rect(Rect2(p + Vector2(0, tall), Vector2(32, 2)), COLOR_RUIN_WALL_DARK)
			if h % 4 == 1:
				# 창 자리
				draw_rect(Rect2(p + Vector2(12, 4), Vector2(6, maxi(tall - 6, 2))), COLOR_RUIN_WALL_DARK)
		else:
			draw_rect(Rect2(p + Vector2(4, tall - 2), Vector2(12, 4)), COLOR_RUIN_WALL)
	# 옆벽: 얇은 벽 윗면
	if not left:
		var gap: bool = (h >> 7) % 4 == 0
		draw_rect(Rect2(p, Vector2(4, 16 if gap else 30)), COLOR_RUIN_WALL)
		draw_rect(Rect2(p, Vector2(2, 16 if gap else 30)), COLOR_RUIN_WALL_LIGHT)
	if not right:
		var gap_r: bool = (h >> 9) % 4 == 0
		draw_rect(Rect2(p + Vector2(28, 0), Vector2(4, 14 if gap_r else 30)), COLOR_RUIN_WALL)
		draw_rect(Rect2(p + Vector2(30, 0), Vector2(2, 14 if gap_r else 30)), COLOR_RUIN_WALL_LIGHT)
	# 앞쪽(아래) 벽: 낮은 벽 조각과 무너져 내린 돌
	if not down:
		var low: int = 3 + (h >> 2) % 4
		if (h >> 11) % 3 != 0:
			draw_rect(Rect2(p + Vector2(0, 32 - low - 2), Vector2(32, low)), COLOR_RUIN_WALL)
			draw_rect(Rect2(p + Vector2(0, 32 - low - 2), Vector2(32, 1)), COLOR_RUIN_WALL_LIGHT)
		else:
			draw_rect(Rect2(p + Vector2(h % 18 + 2, 26), Vector2(6, 4)), COLOR_RUIN_WALL)
			draw_rect(Rect2(p + Vector2(h % 18 + 9, 28), Vector2(4, 3)), COLOR_RUIN_WALL_DARK)
		draw_rect(Rect2(p + Vector2(0, 30), Vector2(32, 2)), COLOR_RUIN_WALL_DARK)


## 무너진 성벽: 성가퀴가 군데군데 빠진 돌벽.
func _draw_wall_ruin(p: Vector2, h: int) -> void:
	var top: int = 6 + h % 6
	draw_rect(Rect2(p + Vector2(0, top), Vector2(32, 30 - top)), COLOR_WALL_EDGE)
	draw_rect(Rect2(p + Vector2(0, top + 2), Vector2(32, 24 - top)), COLOR_WALL_WALK)
	for i: int in 3:
		if (h >> i) % 3 != 0:
			draw_rect(Rect2(p + Vector2(i * 11 + 1, top - 4), Vector2(8, 4)), COLOR_WALL_MERLON)
	draw_rect(Rect2(p + Vector2(0, top + 12), Vector2(32, 1)), COLOR_WALL_LINE)
	draw_rect(Rect2(p + Vector2(h % 20 + 4, top + 3), Vector2(1, 8)), COLOR_WALL_LINE)
	# 무너져 내린 돌
	draw_rect(Rect2(p + Vector2(h % 22 + 2, 27), Vector2(5, 3)), COLOR_WALL_MERLON)
	draw_rect(Rect2(p + Vector2((h >> 4) % 22 + 6, 28), Vector2(4, 3)), COLOR_WALL_EDGE)


## 전쟁 흔적: 꽂힌 칼, 부러진 창, 깨진 방패, 찢긴 깃발.
func _draw_debris(p: Vector2, h: int) -> void:
	match h % 4:
		0:
			draw_rect(Rect2(p + Vector2(15, 8), Vector2(2, 16)), COLOR_METAL)
			draw_rect(Rect2(p + Vector2(11, 12), Vector2(10, 2)), COLOR_DEBRIS_WOOD)
			draw_rect(Rect2(p + Vector2(15, 6), Vector2(2, 2)), COLOR_DEBRIS_WOOD)
		1:
			draw_rect(Rect2(p + Vector2(4, 20), Vector2(20, 2)), COLOR_DEBRIS_WOOD)
			draw_rect(Rect2(p + Vector2(24, 19), Vector2(4, 4)), COLOR_METAL)
		2:
			draw_rect(Rect2(p + Vector2(9, 14), Vector2(12, 12)), COLOR_SHIELD)
			draw_rect(Rect2(p + Vector2(11, 16), Vector2(8, 8)), COLOR_SHIELD_LIGHT)
			draw_rect(Rect2(p + Vector2(15, 14), Vector2(2, 12)), COLOR_SCORCHED_DARK)
		_:
			draw_rect(Rect2(p + Vector2(10, 4), Vector2(2, 22)), COLOR_DEBRIS_WOOD)
			draw_rect(Rect2(p + Vector2(12, 5), Vector2(10, 6)), COLOR_BANNER)
			draw_rect(Rect2(p + Vector2(18, 11), Vector2(4, 3)), COLOR_BANNER)
	if (h >> 6) % 2 == 0:
		draw_rect(Rect2(p + Vector2((h >> 3) % 24 + 3, 27), Vector2(4, 2)), COLOR_METAL.darkened(0.3))


## 마법 건물: 검은 돌탑과 위의 빛나는 수정. 이어진 건물 칸은 한 덩어리로 보이게 벽 테두리를 바깥쪽에만 그린다.
func _draw_magic_building(cell: Vector2i, p: Vector2) -> void:
	var magic: int = ExploreMapData.Terrain.MAGIC
	draw_rect(Rect2(p, Vector2(32, 32)), COLOR_MAGIC_WALL)
	var up: bool = _map.terrain_at(cell + Vector2i.UP) == magic
	var down: bool = _map.terrain_at(cell + Vector2i.DOWN) == magic
	var left: bool = _map.terrain_at(cell + Vector2i.LEFT) == magic
	var right: bool = _map.terrain_at(cell + Vector2i.RIGHT) == magic
	if not up:
		draw_rect(Rect2(p, Vector2(32, 4)), COLOR_MAGIC_ROOF)
	if not down:
		draw_rect(Rect2(p + Vector2(0, 26), Vector2(32, 6)), COLOR_MAGIC_WALL_DARK)
		# 문
		if (cell.x + cell.y) % 2 == 0:
			draw_rect(Rect2(p + Vector2(12, 18), Vector2(8, 14)), COLOR_CAVE)
	if not left:
		draw_rect(Rect2(p, Vector2(3, 32)), COLOR_MAGIC_WALL_DARK)
	if not right:
		draw_rect(Rect2(p + Vector2(29, 0), Vector2(3, 32)), COLOR_MAGIC_WALL_DARK)
	# 빛나는 무늬와 수정
	var glow: float = 0.55 + 0.35 * sin(_time * 2.2 + cell.x * 0.7 + cell.y * 0.4)
	draw_rect(Rect2(p + Vector2(8, 10), Vector2(2, 6)), Color(COLOR_MAGIC_GLOW, glow))
	draw_rect(Rect2(p + Vector2(22, 10), Vector2(2, 6)), Color(COLOR_MAGIC_GLOW, glow))
	if not up and not left:
		draw_rect(Rect2(p + Vector2(4, -8), Vector2(6, 10)), COLOR_MAGIC_WALL)
		draw_rect(Rect2(p + Vector2(5, -14), Vector2(4, 6)), Color(COLOR_MAGIC_CRYSTAL, 0.6 + 0.4 * glow))


func _draw_water(rect: Rect2, x: int, y: int, color: Color = COLOR_WATER, light: Color = COLOR_WATER_LIGHT) -> void:
	draw_rect(rect, color)
	# 물결: 칸마다 조금씩 어긋나게 짧은 밝은 줄 두 개가 천천히 흐른다.
	var shift: float = fposmod(_time * 6.0 + (x * 7 + y * 3), rect.size.x)
	for row: float in [0.3, 0.7]:
		var line_x: float = rect.position.x + fposmod(shift + row * 13.0, rect.size.x - 10.0)
		draw_rect(Rect2(line_x, rect.position.y + rect.size.y * row, 10.0, 1.0), light)


## 성채(디펜스 장소): 디펜스 화면과 같은 성벽, 사다리를 scale배로 그린다. ruined면 안의 성이 무너진 성이다 (튜토리얼 성채).
func _draw_defense_place(origin: Vector2, scale: float, ruined: bool) -> void:
	draw_set_transform(origin, 0.0, Vector2(scale, scale))
	# 숲 띠와 들판은 그리지 않는다: 그 자리에는 맵 자체의 땅(숲 칸의 나무 1배, 풀밭, 보급로)이 그대로 보인다.
	# 줄여 그린 나무는 맵 나무보다 작아 띠처럼 드러났고, 들판은 보급로를 1자로 끊었다. 성벽과 사다리만 그린다.
	FortressArt.draw_wall(self, _time, ruined)
	for x: float in Battlefield.LADDER_X:
		# 사다리는 위에서 보면 꼭지 둘만 보인다: 앞쪽(성 밖)은 흉벽 바깥 끝, 뒤쪽(안뜰로 내려가는 것)은 안쪽 벽 위끝.
		FortressArt.draw_ladder_tips(self, x, Battlefield.WALL_TOP + 2)
		FortressArt.draw_ladder_tips(self, x, Battlefield.WALL_BOTTOM - 11)
	draw_set_transform(Vector2.ZERO)


## 몬스터 근원: 검붉은 소용돌이가 천천히 맥박치듯 커졌다 작아진다.
func _draw_source(cell: Vector2i) -> void:
	var center: Vector2 = cell_center(cell)
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * 0.7)
	draw_circle(center, 12.0 + 2.0 * pulse, COLOR_SOURCE_OUTER)
	draw_circle(center, 8.0, COLOR_SOURCE)
	for k: int in 3:
		var angle: float = _time * 1.5 + TAU * k / 3.0
		draw_circle(center + Vector2.from_angle(angle) * 6.0, 2.0, COLOR_SOURCE_LIGHT)


## 칸에 있는 영웅·NPC: 영웅은 그 영웅의 색 옷, NPC는 갈색 옷. 머리 위에 말을 걸 수 있다는 표시.
func _draw_entity(entity: ExploreEntity) -> void:
	if entity.kind == ExploreEntity.Kind.SIGN:
		_draw_sign(entity.cell)
		return
	if entity.kind == ExploreEntity.Kind.SOURCE:
		_draw_source(entity.cell)
		if entity.statue_monster != null:
			# 그 근원에서 나오는 몬스터의 동상: 돌 받침 위에 회색 돌로 된 몬스터 모양.
			var feet: Vector2 = cell_feet(entity.cell)
			draw_rect(Rect2(feet + Vector2(-9.0, -4.0), Vector2(18.0, 4.0)), COLOR_STATUE_BASE)
			draw_rect(Rect2(feet + Vector2(-7.0, -18.0), Vector2(14.0, 14.0)), COLOR_STATUE)
			draw_rect(Rect2(feet + Vector2(-4.0, -14.0), Vector2(2.0, 2.0)), COLOR_STATUE_DARK)
			draw_rect(Rect2(feet + Vector2(2.0, -14.0), Vector2(2.0, 2.0)), COLOR_STATUE_DARK)
		return
	var body: Color = COLOR_NPC_BODY
	var hero: HeroData = null
	if entity.kind == ExploreEntity.Kind.HERO and entity.hero != null:
		body = entity.hero.color
		hero = entity.hero
	var feet: Vector2 = cell_feet(entity.cell)
	_draw_walker(hero, feet, body, Vector2i.DOWN, 0.5, 1.0, false)
	var top: Vector2 = (feet + Vector2(0.0, -30.0)).round()
	var blink: float = 0.6 + 0.4 * sin(_time * TAU * 1.2)
	draw_rect(Rect2(top + Vector2(-4.0, -2.0), Vector2(8.0, 5.0)), Color(1.0, 1.0, 1.0, blink))
	draw_rect(Rect2(top + Vector2(-1.0, 3.0), Vector2(2.0, 2.0)), Color(1.0, 1.0, 1.0, blink))


## 상하좌우 옆 칸에 갈 수 있는지와 안개 걷기를 쓰는지 테두리로 보인다.
func _draw_steps() -> void:
	var here: Vector2i = GameState.run.explore_cell
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var cell: Vector2i = here + direction
		if not _map.has_cell(cell):
			continue
		if GameState.entity_toward(direction) != null:
			# 영웅·NPC 칸은 테두리 대신 머리 위 말풍선 표시로 보인다.
			continue
		if _map.is_blocked(cell) and _revealed(cell):
			continue  # 강·바위 등은 보이는 그대로 막혀 있다
		var color: Color = COLOR_STEP_FREE
		if not GameState.can_enter(cell):
			color = COLOR_STEP_BLOCKED
		elif GameState.run.fog_clears > 0 and GameState.would_clear_fog(cell):
			color = COLOR_STEP_CLEAR
		var rect: Rect2 = Rect2(Vector2(cell * _map.cell_size), Vector2(_map.cell_size, _map.cell_size)).grow(-2.0)
		draw_rect(rect, color, false, 1.0)


## 일행: 위에 있는 사람(화면 안쪽)부터 그려서 아래(앞쪽) 사람이 겹쳐 보이게 한다.
## 아래를 보고 걸으면 뒤의 영웅이 위쪽(뒤)에 가려지고, 위를 보고 걸으면 뒤의 영웅이 아래쪽(앞)에서 뒷모습으로 보인다.
func _draw_party() -> void:
	var party: Array[HeroData] = _walkers()
	var order: Array[int] = []
	for k: int in party.size():
		order.append(k)
	var feet_of: Callable = func(k: int) -> Vector2: return _hero_feet if k == 0 else _follower_feet[k - 1]
	# 같은 높이(좌우로 걸을 때)이면 뒤의 영웅을 먼저 그려 주인공이 앞에 보이게 한다.
	order.sort_custom(func(a: int, b: int) -> bool:
		var ya: float = (feet_of.call(a) as Vector2).y
		var yb: float = (feet_of.call(b) as Vector2).y
		if absf(ya - yb) > 0.5:
			return ya < yb
		return a > b)
	# 사라지는 중인 영웅: 그 자리에서 흐려진다.
	for leaving: Array in _leaving:
		_person_alpha = float(leaving[3]) / LEAVE_TIME
		_draw_walker(leaving[0], leaving[1], (leaving[0] as HeroData).color, leaving[2], 0.0, _person_scale, false)
	_person_alpha = 1.0
	for k: int in order:
		if k > _follower_feet.size():
			continue
		var walking: bool = k < _walker_walking.size() and _walker_walking[k]
		_draw_walker(party[k], feet_of.call(k), party[k].color, _facing, k * 0.37, _person_scale, walking)


## 일행 한 명씩, 지난 화면보다 발이 움직였으면 걷는 중이다.
func _update_walking() -> void:
	var count: int = _follower_feet.size() + 1
	if _walker_prev.size() != count:
		_walker_prev.resize(count)
		_walker_walking.resize(count)
		for k: int in count:
			_walker_prev[k] = _hero_feet if k == 0 else _follower_feet[k - 1]
	for k: int in count:
		var feet: Vector2 = _hero_feet if k == 0 else _follower_feet[k - 1]
		_walker_walking[k] = feet.distance_squared_to(_walker_prev[k]) > 0.0001
		_walker_prev[k] = feet


## 영웅 한 명: 스프라이트가 있으면 스프라이트(1픽셀 = 크기 배율), 없으면 임시 그림(_draw_person).
func _draw_walker(hero: HeroData, feet: Vector2, body: Color, facing: Vector2i, phase: float, scale: float, walking: bool) -> void:
	if hero == null or hero.sprite_frames == null:
		_draw_person(feet, body, facing, phase, scale)
		return
	var action: StringName = HeroSprite.WALK if walking else HeroSprite.IDLE
	HeroSprite.draw(self, hero.sprite_frames, action, HeroSprite.dir_name(Vector2(facing)), _time + phase,
			feet.round(), scale, Color(1.0, 1.0, 1.0, _person_alpha))


## 사람 하나 (feet: 발 위치). 머리 8x8 + 몸 10x12. 바라보는 방향에 따라 얼굴/뒷모습/옆모습.
## 제자리에서 숨 쉬듯 살짝 움직인다. phase로 서로 박자를 다르게 한다.
func _draw_person(feet: Vector2, body: Color, facing: Vector2i, phase: float, scale: float = 1.0) -> void:
	var bob: float = roundf(sin((_time * 0.8 + phase) * TAU))
	# 크기 배율: 발 위치를 기준으로 키운다 (성벽에 오르며 디펜스 영웅 크기로 커질 때).
	draw_set_transform(feet.round(), 0.0, Vector2(scale, scale))
	var base: Vector2 = Vector2.ZERO
	draw_rect(Rect2(base + Vector2(-6.0, -1.0), Vector2(12.0, 2.0)), _fade(Color(0.0, 0.0, 0.0, 0.25)))
	draw_rect(Rect2(base + Vector2(-5.0, -12.0 + bob), Vector2(10.0, 12.0 - bob)), _fade(body))
	var head: Rect2 = Rect2(base + Vector2(-4.0, -20.0 + bob), Vector2(8.0, 8.0))
	match facing:
		Vector2i.UP:
			# 뒷모습: 머리카락만 보인다.
			draw_rect(head, _fade(COLOR_HAIR))
		Vector2i.DOWN:
			draw_rect(head, _fade(COLOR_SKIN))
			draw_rect(Rect2(head.position, Vector2(8.0, 2.0)), _fade(COLOR_HAIR))
			draw_rect(Rect2(head.position + Vector2(1.0, 4.0), Vector2(2.0, 2.0)), _fade(COLOR_EYE))
			draw_rect(Rect2(head.position + Vector2(5.0, 4.0), Vector2(2.0, 2.0)), _fade(COLOR_EYE))
		_:
			# 옆모습: 바라보는 쪽에 얼굴과 눈, 반대쪽은 머리카락.
			draw_rect(head, _fade(COLOR_SKIN))
			var toward_left: bool = facing == Vector2i.LEFT
			draw_rect(Rect2(head.position + Vector2(4.0 if toward_left else 0.0, 0.0), Vector2(4.0, 8.0)), _fade(COLOR_HAIR))
			draw_rect(Rect2(head.position, Vector2(8.0, 2.0)), _fade(COLOR_HAIR))
			draw_rect(Rect2(head.position + Vector2(1.0 if toward_left else 5.0, 4.0), Vector2(2.0, 2.0)), _fade(COLOR_EYE))
	draw_set_transform(Vector2.ZERO)


## 지금 그리는 사람의 투명도를 색에 곱한다 (사라지는 영웅).
func _fade(color: Color) -> Color:
	return Color(color, color.a * _person_alpha)


## 함께 걷는 사람들: 일행 + 후퇴하는 동안 함께 가는 영웅(첫 성채를 지키던 영웅).
func _walkers() -> Array[HeroData]:
	var list: Array[HeroData] = GameState.run.party.duplicate()
	list.append_array(GameState.run.retreat_companions)
	return list


## 함께 걷던 영웅 하나가 사라진다: 그 자리에서 천천히 흐려진다. index는 함께 걷는 사람 목록에서의 번호(주인공 = 0).
## 이 함수를 부른 뒤 GameState에서 그 영웅을 빼야 한다.
func drop_walker(index: int) -> void:
	if index < 1 or index > _follower_feet.size():
		return
	var hero: HeroData = _walkers()[index]
	_leaving.append([hero, _follower_feet[index - 1], _facing, LEAVE_TIME])
	_follower_feet.remove_at(index - 1)


## 함께 걷는 사람(index, 주인공 = 0)이 지금 서 있는 칸.
func walker_cell(index: int) -> Vector2i:
	if index == 0:
		return cell_at(_hero_feet - Vector2(0.0, 2.0))
	if index > _follower_feet.size():
		return Vector2i(-1, -1)
	return cell_at(_follower_feet[index - 1] - Vector2(0.0, 2.0))


## 후퇴 중 영웅이 사라지는 칸의 표시: 첫째 칸은 바닥의 구멍, 둘째 칸은 몬스터, 셋째 칸은 다른 영웅.
## 밝혀진 칸에만 보이고, 영웅이 사라진 뒤에도 그대로 남는다.
func _draw_dropoff_marks() -> void:
	var dropoffs: Array[Vector2i] = _map.retreat_dropoffs
	for i: int in dropoffs.size():
		var cell: Vector2i = dropoffs[i]
		if not _revealed(cell):
			continue
		var center: Vector2 = cell_center(cell)
		match i:
			0:
				# 바닥의 구멍: 가장자리가 흙빛인 검은 구멍.
				_draw_ellipse(center + Vector2(0.0, 4.0), Vector2(13.0, 8.0), COLOR_HOLE_EDGE)
				_draw_ellipse(center + Vector2(0.0, 5.0), Vector2(10.0, 6.0), COLOR_HOLE)
			1:
				# 몬스터: 디펜스의 시험용 몬스터와 같은 붉은 몸에 노란 눈.
				var body: Rect2 = Rect2(center + Vector2(-8.0, -6.0), Vector2(16.0, 16.0))
				draw_rect(Rect2(body.position + Vector2(-1.0, 15.0), Vector2(18.0, 2.0)), Color(0.0, 0.0, 0.0, 0.25))
				draw_rect(body, COLOR_MARK_MONSTER)
				draw_rect(Rect2(body.position + Vector2(4.0, 5.0), Vector2(2.0, 2.0)), COLOR_MARK_MONSTER_EYE)
				draw_rect(Rect2(body.position + Vector2(10.0, 5.0), Vector2(2.0, 2.0)), COLOR_MARK_MONSTER_EYE)
			_:
				# 다른 영웅 (아직 정해지지 않은 영웅: 회색 옷).
				_draw_person(cell_feet(cell), COLOR_MARK_STRANGER, Vector2i.DOWN, 0.7)


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 20:
		var angle: float = TAU * k / 20.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


## 마우스로 끈 만큼 맵을 본다 (screen_delta: 화면에서 움직인 양, 끈 반대쪽으로 화면이 따라간다).
## 일행에서 상하좌우 각각 VIEW_RANGE_CELLS칸까지 볼 수 있다.
func pan_view(screen_delta: Vector2) -> void:
	if not is_nan(_camera_focus.x):
		return
	var limit: float = VIEW_RANGE_CELLS * _map.cell_size
	_view_offset += screen_delta / _camera.zoom
	_view_offset = _view_offset.clamp(Vector2(-limit, -limit), Vector2(limit, limit))


## 카메라를 일행에게 되돌린다 (일행이 움직일 때).
func recenter_view() -> void:
	if _view_offset == Vector2.ZERO:
		return
	var tween: Tween = create_tween()
	tween.tween_property(self, "_view_offset", Vector2.ZERO, RECENTER_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## 성벽 위에서 일행의 크기 배율: 성채 그림에 대해 디펜스 영웅과 같은 크기 비율이 되게 한다.
## 성채 배율이 0.625(= 20 / 32)면 1이라 탐색 크기 그대로다.
func _wall_person_scale() -> float:
	return _map.place_scale * DEFENSE_HERO_HEIGHT / EXPLORE_PERSON_HEIGHT


## 팻말 (단서): 나무 기둥 위 판자. 다가가면 글이 뜬다는 표시로 판자에 글줄 무늬.
func _draw_sign(cell: Vector2i) -> void:
	var feet: Vector2 = cell_feet(cell)
	draw_rect(Rect2(feet + Vector2(-1.5, -12.0), Vector2(3.0, 12.0)), COLOR_SIGN_POST)
	var board: Rect2 = Rect2(feet + Vector2(-9.0, -22.0), Vector2(18.0, 11.0))
	draw_rect(board, COLOR_SIGN_BOARD)
	draw_rect(board, COLOR_SIGN_POST, false, 1.0)
	for i: int in 3:
		draw_rect(Rect2(board.position + Vector2(3.0, 2.5 + i * 2.5), Vector2(12.0 - i * 3.0, 1.0)), COLOR_SIGN_TEXT)


## 던전 바닥: ground.png 줄 dungeon_<지역> (칸 변형 8장, 좌표 해시). 그림이 없으면 지역 색 흙바닥에 점 몇 개 [임시].
func _draw_dungeon_floor(cell: Vector2i, rect: Rect2) -> void:
	var region: int = clampi(_map.fixed_region, 0, DUNGEON_FLOOR.size() - 1)
	var h: int = _cell_hash(cell.x, cell.y, 57)
	var tile: Array = ExploreTiles.ground_tile("dungeon_" + DUNGEON_REGION_IDS[region], -1, h) if _cave_wall_bit != 0 else []
	if not tile.is_empty() and tile[0] != null:
		draw_texture_rect_region(tile[0], rect, tile[1])
		return
	var colors: Array = DUNGEON_FLOOR[region]
	draw_rect(rect, colors[0])
	for k: int in 5:
		var v: int = (h >> (k * 3)) ^ _cell_hash(cell.x, cell.y, 60 + k)
		var spot: Vector2 = rect.position + Vector2(2 + v % 27, 2 + (v >> 5) % 27)
		var size: Vector2 = Vector2(2, 1) if k % 2 == 0 else Vector2(1, 1)
		draw_rect(Rect2(spot, size), colors[1] if k < 2 else colors[2])


## 던전 칸 물체 (README "던전" 4·5, [임시] 비율): 나가는 곳 빛, 뼈·해골 더미(부서진 무기 칸),
## 북쪽이 바위인 바닥 칸 20%에 석순, 바닥 6%에 자갈, 5%에 숲 버섯·헬그림 수정(수도는 자갈).
func _draw_dungeon_object(cell: Vector2i, p: Vector2, terrain: int, region: int) -> void:
	var id: String = DUNGEON_REGION_IDS[clampi(region, 0, 2)]
	var roll: int = _cell_hash(cell.x, cell.y, 121) % 1000
	var jx: int = _cell_hash(cell.x, cell.y, 122) % 12
	var jy: int = _cell_hash(cell.x, cell.y, 123) % 8
	match terrain:
		ExploreMapData.Terrain.CAVE:
			_draw_object("cave_exit_" + id, p + Vector2(16, 32))
		ExploreMapData.Terrain.DEBRIS:
			_draw_decor_piece("cave_bone_pile" if roll < 600 else "cave_skull_pile", p + Vector2(10 + jx, 18 + jy), cell)
		ExploreMapData.Terrain.PAVED:
			var under_wall: bool = _map.terrain_at(cell + Vector2i.UP) == ExploreMapData.Terrain.ROCK
			if under_wall and roll < 200:
				_draw_decor_piece("cave_stalagmite_%s_%s" % [id, "a" if roll < 100 else "b"], p + Vector2(10 + jx, 14 + (jy >> 1)), cell)
			elif roll >= 200 and roll < 260:
				_draw_decor_piece("cave_pebbles_" + id, p + Vector2(10 + jx, 18 + jy), cell)
			elif roll >= 260 and roll < 310:
				var piece: String = "cave_mushroom" if region == REGION_FOREST else ("cave_crystal" if region == 0 else "cave_pebbles_" + id)
				_draw_decor_piece(piece, p + Vector2(10 + jx, 18 + jy), cell)


## 던전의 바위 속 (둘레 8칸이 모두 바위인 칸)은 어둠으로 덮는다. 바닥과 맞닿은 바위만 바위로 보인다.
func _draw_dungeon_dark(first: Vector2i, last: Vector2i) -> void:
	var size: float = float(_map.cell_size)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not _map.has_cell(cell) or _map.terrain_at(cell) != ExploreMapData.Terrain.ROCK:
				continue
			var deep: bool = true
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var near: Vector2i = cell + Vector2i(dx, dy)
					if _map.has_cell(near) and _map.terrain_at(near) != ExploreMapData.Terrain.ROCK:
						deep = false
			if deep:
				draw_rect(Rect2(Vector2(cell) * size, Vector2(size, size)), DUNGEON_DARK)
