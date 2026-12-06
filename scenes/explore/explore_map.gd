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

const COLOR_GROUND_A: Color = Color("5f9e4a")
const COLOR_GROUND_B: Color = Color("588f45")
const COLOR_GRID: Color = Color(0.0, 0.0, 0.0, 0.12)
const COLOR_FOG: Color = Color("12141c")
const COLOR_FOG_EDGE: Color = Color("1d212c")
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
## 디펜스 장소 그림 (디펜스 화면과 같은 색).
const TILE: int = Battlefield.TILE
const COLOR_FOREST_GROUND: Color = Color("1f4d2b")
const COLOR_TREE_CROWN: Color = Color("2f7d3a")
const COLOR_TREE_CROWN_LIGHT: Color = Color("46a04a")
const COLOR_TREE_TRUNK: Color = Color("5a3a1e")
const COLOR_FIELD_A: Color = Color("6fb04a")
const COLOR_FIELD_B: Color = Color("68a845")
const COLOR_WALL_MERLON: Color = Color("b9b9c2")
const COLOR_WALL_WALK: Color = Color("8e8e9a")
const COLOR_WALL_EDGE: Color = Color("5c5c6a")
const COLOR_WALL_LINE: Color = Color("74747f")
const COLOR_LADDER: Color = Color("8a5a2b")
const COLOR_LADDER_DARK: Color = Color("5c3a17")
## 성채 뒤쪽(성 안쪽) 사다리 길이 (성벽 아래끝부터, 디펜스 화면 px).
const BACK_LADDER_LENGTH: float = 36.0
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
const FOREST_SHEET: Texture2D = preload("res://assets/tiles/mercana_forest/sheet.png")
## 타일 그림으로 그리는 지형 (나머지는 지역 공통 그림).
const FOREST_TILED: Array[int] = [ExploreMapData.Terrain.GROUND, ExploreMapData.Terrain.FOREST, ExploreMapData.Terrain.LAKE,
		ExploreMapData.Terrain.ROCK, ExploreMapData.Terrain.CAVE, ExploreMapData.Terrain.ROAD]
## 타일 그림 안의 조각 자리 (도트 단위). import_forest_tiles.gd가 찾은 물체 상자다.
const SHEET_PINE_BIG: Rect2i = Rect2i(1, 42, 18, 29)
const SHEET_PINE_LAYERED: Rect2i = Rect2i(21, 44, 18, 27)
const SHEET_TREE_TWISTED: Rect2i = Rect2i(40, 49, 17, 22)
const SHEET_PINE_SMALL: Rect2i = Rect2i(58, 53, 10, 17)
const SHEET_TREE_OAK: Rect2i = Rect2i(80, 49, 15, 19)
const SHEET_ROCK_A: Rect2i = Rect2i(112, 53, 8, 7)
const SHEET_ROCK_MOSS: Rect2i = Rect2i(123, 50, 8, 8)
const SHEET_ROCK_SMALL: Rect2i = Rect2i(132, 54, 5, 4)
const SHEET_LEAVES_A: Rect2i = Rect2i(141, 52, 8, 5)
const SHEET_LEAVES_B: Rect2i = Rect2i(150, 52, 7, 7)
const SHEET_MUSHROOMS_A: Rect2i = Rect2i(121, 64, 10, 8)
const SHEET_MUSHROOMS_B: Rect2i = Rect2i(132, 61, 16, 10)
const SHEET_BUSH: Rect2i = Rect2i(148, 64, 9, 7)
const FOREST_TREES: Array[Rect2i] = [SHEET_PINE_BIG, SHEET_PINE_LAYERED, SHEET_PINE_SMALL, SHEET_TREE_OAK,
		SHEET_PINE_BIG, SHEET_TREE_TWISTED, SHEET_PINE_SMALL, SHEET_PINE_LAYERED]
const FOREST_ROCKS: Array[Rect2i] = [SHEET_ROCK_A, SHEET_ROCK_MOSS]
## 풀밭 칸에 가끔 놓이는 것 (40칸에 이만큼).
const FOREST_GROUND_PROPS: Array[Rect2i] = [SHEET_BUSH, SHEET_BUSH, SHEET_MUSHROOMS_A, SHEET_MUSHROOMS_B,
		SHEET_LEAVES_A, SHEET_LEAVES_B, SHEET_ROCK_SMALL, SHEET_BUSH]
## 타일 그림에서 잰 색.
const FOREST_GRASS: Color = Color("b8e03d")
const FOREST_GRASS_DARK: Color = Color("9cc43a")
const FOREST_GRASS_LIGHT: Color = Color("d6eb3d")
const FOREST_DIRT: Color = Color("e0a352")
const FOREST_DIRT_DARK: Color = Color("b88f29")
const FOREST_WATER: Color = Color("3db8e0")
const FOREST_WATER_LIGHT: Color = Color("5ce0ff")
const FOREST_STONE_LIGHT: Color = Color("ebebd6")
const FOREST_STONE_MID: Color = Color("b8ada3")
const FOREST_STONE_DARK: Color = Color("7a7a66")
const FOREST_OUTLINE: Color = Color("293d47")
const FOREST_FLOWERS: Array[Color] = [Color("fff5eb"), Color("f08cb4"), Color("ffe047"), Color("8cb4ff")]
## 물가 타일 16종 (tools/explore_map/lake_tiles.js가 만든다). 칸 네 개의 가운데에 놓이고, 번호는 네 모서리 칸이
## 호수인지로 정한다 (왼쪽 위 1 + 오른쪽 위 2 + 왼쪽 아래 4 + 오른쪽 아래 8). 물이 아닌 곳은 투명하다.
const LAKE_SHORE_SHEET: Texture2D = preload("res://assets/tiles/mercana_forest/lake_shore.png")
## 둥근 모서리의 띠 (바깥 = 풀밭 쪽부터 두께, 색은 [풀밭, 띠들, 안쪽 땅]). 직선 가장자리 띠와 같은 순서다.
const ROCK_EDGE: Array[int] = [1, 1, 1]
const ROCK_EDGE_COLORS: Array[Color] = [FOREST_GRASS, FOREST_GRASS_DARK, FOREST_OUTLINE, FOREST_STONE_DARK, FOREST_STONE_MID]
const ROAD_EDGE: Array[int] = [2, 1]
const ROAD_EDGE_COLORS: Array[Color] = [FOREST_GRASS, FOREST_GRASS, FOREST_DIRT_DARK, FOREST_DIRT]
const CORNER_DIRS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
# 지형 색 (임시 그림). 땅 색은 지역마다 [밝은 칸, 어두운 칸]: 헬그림, 잃어버린 수도, 메르카나의 숲.
const TERRAIN_GROUND: Array = [
	[Color("8a5a44"), Color("82543f")],
	[Color("8d9a5c"), Color("869356")],
	[Color("4f8f3e"), Color("4a883a")],
]
const COLOR_FOREST_FLOOR: Color = Color("2f5f2c")
const COLOR_DRY_CROWN: Color = Color("6a7440")
const COLOR_DRY_CROWN_LIGHT: Color = Color("858f52")
const COLOR_ROCK: Color = Color("8a8a8e")
const COLOR_ROCK_LIGHT: Color = Color("a8a8ac")
const COLOR_ROCK_DARK: Color = Color("55555c")
const COLOR_RED_ROCK: Color = Color("9c4a36")
const COLOR_RED_ROCK_DARK: Color = Color("5e2a20")
const COLOR_CAVE: Color = Color("0e0c10")
const COLOR_ROAD: Color = Color("9c7b4f")
const COLOR_ROAD_DARK: Color = Color("7d6040")
const COLOR_PAVED: Color = Color("9a958a")
const COLOR_PAVED_DARKLAND: Color = Color("3c3240")
const COLOR_RUIN_FLOOR: Color = Color("6e6a60")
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
const COLOR_SAND_B: Color = Color("d2b273")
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
## 일행 한 명씩 지난 화면의 발 위치와 걷는 중인지 (스프라이트를 걷는 그림으로 그린다).
var _walker_prev: Array[Vector2] = []
var _walker_walking: Array[bool] = []

@onready var _camera: Camera2D = $Camera


func setup(map: ExploreMapData) -> void:
	_map = map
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
	_camera.position = (_hero_feet + _view_offset if is_nan(_camera_focus.x) else _camera_focus).round()
	queue_redraw()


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
			if not _map.has_cell(cell) or not GameState.is_revealed(cell):
				continue
			var rect: Rect2 = Rect2(Vector2(cell * size), Vector2(size, size))
			if _map.is_water(cell):
				_draw_water(rect, x, y)
			else:
				_draw_terrain(cell, rect)
				if _map.region_at(cell) != REGION_FOREST:
					draw_rect(rect, COLOR_GRID, false, 1.0)
	_draw_lake_shores(first, last)
	# 메르카나의 숲의 나무·바위 같은 물체: 땅을 다 그린 뒤 위 줄부터 그려서 아래 줄 물체가 앞에 보이게 한다
	# (물체가 칸 위·옆으로 넘쳐도 땅에 덮이지 않는다).
	for y: int in range(first.y, last.y + 2):
		for x: int in range(first.x - 1, last.x + 2):
			var cell: Vector2i = Vector2i(x, y)
			if _map.has_cell(cell) and GameState.is_revealed(cell) and _map.region_at(cell) == REGION_FOREST:
				_draw_forest_props(cell)
	for wall: Vector2i in [_map.first_wall, _map.last_wall]:
		_draw_defense_place(_map.get_wall_origin(wall), _map.place_scale)
	_draw_dropoff_marks()
	# 디펜스에서 몬스터가 떨어뜨린 아이템 (밝혀진 칸에만 보인다).
	for cell: Vector2i in GameState.run.dropped_cells:
		if GameState.is_revealed(cell):
			ItemDropLayer.draw_item_bag(self, cell_center(cell) + Vector2(0, 7), _time, 1.6)
	for entity: ExploreEntity in _map.entities:
		if GameState.entity_at(entity.cell) != entity:
			continue  # 합류해서 사라진 영웅
		_draw_entity(entity)
	# 안개는 맨 위에 덮는다 (디펜스 장소도 밝혀진 칸만 보인다).
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if _map.has_cell(cell) and not GameState.is_revealed(cell):
				var rect: Rect2 = Rect2(Vector2(cell * size), Vector2(size, size))
				draw_rect(rect, COLOR_FOG)
				draw_rect(rect.grow(-size * 0.35), COLOR_FOG_EDGE)
	if is_nan(_camera_focus.x) and show_steps:
		_draw_steps()
	_draw_party()


## 칸마다 정해진 0~65535 사이의 수 (같은 칸은 늘 같은 모습으로 그린다).
func _cell_hash(x: int, y: int, salt: int = 0) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0xffff


## 지역에 따라 다른 땅 색: [밝은 칸, 어두운 칸].
func _ground_colors(region: int) -> Array[Color]:
	var pair: Array = TERRAIN_GROUND[clampi(region, 0, TERRAIN_GROUND.size() - 1)]
	var colors: Array[Color] = [pair[0], pair[1]]
	return colors


## 칸 하나의 지형을 그린다. 지역(0 헬그림, 1 잃어버린 수도, 2 메르카나의 숲)에 따라 색이 다르다.
func _draw_terrain(cell: Vector2i, rect: Rect2) -> void:
	var x: int = cell.x
	var y: int = cell.y
	var region: int = _map.region_at(cell)
	var terrain: int = _map.terrain_at(cell)
	var ground: Array[Color] = _ground_colors(region)
	var base: Color = ground[0] if (x + y) % 2 == 0 else ground[1]
	var p: Vector2 = rect.position
	var h: int = _cell_hash(x, y)
	if region == REGION_FOREST and FOREST_TILED.has(terrain):
		_draw_forest_ground(cell, rect, terrain, h)
		return
	match terrain:
		ExploreMapData.Terrain.LAKE:
			_draw_water(rect, x, y)
		ExploreMapData.Terrain.RED_RIVER:
			_draw_water(rect, x, y, COLOR_RED_RIVER, COLOR_RED_RIVER_LIGHT)
		ExploreMapData.Terrain.BRIDGE:
			_draw_water(rect, x, y, COLOR_RED_RIVER, COLOR_RED_RIVER_LIGHT)
			var vertical: bool = _is_bridge_vertical(cell)
			for i: int in 4:
				if vertical:
					draw_rect(Rect2(p + Vector2(4, i * 8 + 1), Vector2(24, 6)), COLOR_BRIDGE)
					draw_rect(Rect2(p + Vector2(4, i * 8 + 6), Vector2(24, 1)), COLOR_BRIDGE_DARK)
				else:
					draw_rect(Rect2(p + Vector2(i * 8 + 1, 4), Vector2(6, 24)), COLOR_BRIDGE)
					draw_rect(Rect2(p + Vector2(i * 8 + 6, 4), Vector2(1, 24)), COLOR_BRIDGE_DARK)
			if vertical:
				draw_rect(Rect2(p + Vector2(3, 0), Vector2(2, 32)), COLOR_BRIDGE_DARK)
				draw_rect(Rect2(p + Vector2(27, 0), Vector2(2, 32)), COLOR_BRIDGE_DARK)
			else:
				draw_rect(Rect2(p + Vector2(0, 3), Vector2(32, 2)), COLOR_BRIDGE_DARK)
				draw_rect(Rect2(p + Vector2(0, 27), Vector2(32, 2)), COLOR_BRIDGE_DARK)
		ExploreMapData.Terrain.FOREST:
			draw_rect(rect, COLOR_FOREST_FLOOR if region == 2 else base.darkened(0.15))
			_draw_cell_trees(p, h, region)
		ExploreMapData.Terrain.ROCK:
			draw_rect(rect, base)
			_draw_boulder(p, h, COLOR_RED_ROCK if region == 0 else COLOR_ROCK,
					COLOR_RED_ROCK_DARK if region == 0 else COLOR_ROCK_DARK)
		ExploreMapData.Terrain.CAVE:
			draw_rect(rect, base)
			draw_rect(Rect2(p + Vector2(1, 4), Vector2(30, 27)), COLOR_ROCK_DARK)
			draw_rect(Rect2(p + Vector2(3, 2), Vector2(26, 28)), COLOR_ROCK)
			draw_rect(Rect2(p + Vector2(6, 4), Vector2(12, 4)), COLOR_ROCK_LIGHT)
			# 입구: 아래가 열린 검은 굴
			draw_rect(Rect2(p + Vector2(9, 13), Vector2(14, 19)), COLOR_CAVE)
			draw_rect(Rect2(p + Vector2(11, 10), Vector2(10, 3)), COLOR_CAVE)
			draw_rect(Rect2(p + Vector2(8, 30), Vector2(16, 2)), COLOR_ROCK_DARK)
		ExploreMapData.Terrain.ROAD:
			draw_rect(rect, COLOR_ROAD)
			for i: int in 3:
				var dot: int = _cell_hash(x, y, i + 1)
				draw_rect(Rect2(p + Vector2(dot % 28 + 2, (dot >> 5) % 28 + 2), Vector2(2, 1)), COLOR_ROAD_DARK)
		ExploreMapData.Terrain.PAVED:
			var stone: Color = COLOR_PAVED_DARKLAND if region == 0 else COLOR_PAVED
			draw_rect(rect, stone)
			var line: Color = stone.darkened(0.25)
			draw_rect(Rect2(p + Vector2(0, 15), Vector2(32, 1)), line)
			draw_rect(Rect2(p + Vector2(0, 31), Vector2(32, 1)), line)
			draw_rect(Rect2(p + Vector2(10 + (y % 2) * 8, 0), Vector2(1, 15)), line)
			draw_rect(Rect2(p + Vector2(2 + (y % 2) * 8, 16), Vector2(1, 15)), line)
			draw_rect(Rect2(p + Vector2(26 - (y % 2) * 8, 16), Vector2(1, 15)), line)
			if h % 3 == 0:
				# 금 간 돌
				draw_rect(Rect2(p + Vector2(h % 20 + 4, 5), Vector2(5, 1)), line)
				draw_rect(Rect2(p + Vector2(h % 20 + 8, 6), Vector2(1, 4)), line)
			if region == 0 and h % 7 == 0:
				draw_rect(Rect2(p + Vector2(14, 21), Vector2(4, 4)), Color(COLOR_MAGIC_GLOW, 0.5 + 0.3 * sin(_time * 2.0 + x)))
		ExploreMapData.Terrain.RUIN:
			draw_rect(rect, COLOR_RUIN_FLOOR)
			_draw_ruin(cell, p, h)
		ExploreMapData.Terrain.WALL_RUIN:
			draw_rect(rect, base)
			_draw_wall_ruin(p, h)
		ExploreMapData.Terrain.SCORCHED:
			draw_rect(rect, COLOR_SCORCHED)
			for i: int in 4:
				var dot: int = _cell_hash(x, y, i + 7)
				draw_rect(Rect2(p + Vector2(dot % 26 + 3, (dot >> 5) % 26 + 3), Vector2(3, 2)), COLOR_SCORCHED_DARK)
			if h % 5 == 0:
				draw_rect(Rect2(p + Vector2(h % 24 + 4, 20), Vector2(2, 2)), Color(COLOR_EMBER, 0.4 + 0.4 * sin(_time * 3.0 + y)))
		ExploreMapData.Terrain.DEBRIS:
			draw_rect(rect, base.lerp(COLOR_SCORCHED, 0.35))
			_draw_debris(p, h)
		ExploreMapData.Terrain.SAND:
			draw_rect(rect, COLOR_SAND_A if (x + y) % 2 == 0 else COLOR_SAND_B)
			if h % 4 == 0:
				draw_rect(Rect2(p + Vector2(h % 24 + 2, (h >> 4) % 24 + 4), Vector2(6, 1)), COLOR_DUNE)
		ExploreMapData.Terrain.DUNE:
			draw_rect(rect, COLOR_SAND_A)
			for row: int in 3:
				var offset: int = (x * 5 + row * 11) % 10
				draw_rect(Rect2(p + Vector2(offset, row * 10 + 6), Vector2(18, 2)), COLOR_DUNE)
				draw_rect(Rect2(p + Vector2(offset + 2, row * 10 + 8), Vector2(14, 1)), COLOR_DUNE_DARK)
		ExploreMapData.Terrain.MAGIC:
			draw_rect(rect, COLOR_PAVED_DARKLAND)
			_draw_magic_building(cell, p)
		_:
			draw_rect(rect, base)
			if h % 6 == 0:
				# 풀 포기 (헬그림은 마른 땅의 돌 부스러기)
				var tuft: Color = base.darkened(0.2) if region != 0 else COLOR_RED_ROCK_DARK
				draw_rect(Rect2(p + Vector2(h % 24 + 3, (h >> 5) % 22 + 6), Vector2(1, 3)), tuft)
				draw_rect(Rect2(p + Vector2(h % 24 + 5, (h >> 5) % 22 + 5), Vector2(1, 4)), tuft)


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
		ExploreMapData.Terrain.CAVE:
			# 바위 지대와 같은 돌바닥 위에 입구만 (따로 네모 돌덩이로 그리면 바위 지대 안에서 칸이 드러난다)
			_draw_forest_rock(cell, rect)
			draw_rect(Rect2(p + Vector2(4, 5), Vector2(14, 4)), FOREST_STONE_LIGHT)
			draw_rect(Rect2(p + Vector2(22, 8), Vector2(6, 3)), FOREST_STONE_LIGHT)
			draw_rect(Rect2(p + Vector2(9, 13), Vector2(14, 18)), FOREST_OUTLINE)
			draw_rect(Rect2(p + Vector2(11, 11), Vector2(10, 3)), FOREST_OUTLINE)
			draw_rect(Rect2(p + Vector2(10, 14), Vector2(12, 17)), COLOR_CAVE)
		ExploreMapData.Terrain.ROCK:
			_draw_forest_rock(cell, rect)
			for i: int in 3:
				var dot: int = _cell_hash(cell.x, cell.y, i + 51)
				draw_rect(Rect2(p + Vector2(dot % 22 + 3, (dot >> 5) % 22 + 3), Vector2(6, 3)), FOREST_STONE_LIGHT)
				draw_rect(Rect2(p + Vector2(dot % 22 + 3, (dot >> 5) % 22 + 6), Vector2(6, 1)), FOREST_STONE_DARK)
			_draw_forest_rock_edges(cell, p)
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


## 바위 지대(동굴 입구 칸 포함)의 돌바닥.
func _draw_forest_rock(cell: Vector2i, rect: Rect2) -> void:
	draw_rect(rect, FOREST_STONE_MID)
	if _map.terrain_at(cell) == ExploreMapData.Terrain.CAVE:
		_draw_forest_rock_edges(cell, rect.position)


## 바위 지대 가장자리: 바위·동굴이 아닌 쪽에 어두운 테두리와 풀, 모서리는 둥글게.
func _draw_forest_rock_edges(cell: Vector2i, p: Vector2) -> void:
	var rocky: Array = [ExploreMapData.Terrain.ROCK, ExploreMapData.Terrain.CAVE]
	for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if rocky.has(_map.terrain_at(cell + side)):
			continue
		draw_rect(_side_rect(p, side, 3.0), FOREST_STONE_DARK)
		draw_rect(_side_rect(p, side, 2.0), FOREST_OUTLINE)
		draw_rect(_side_rect(p, side, 1.0), FOREST_GRASS_DARK)
	_draw_round_corners(cell, p, "rock", rocky, ROCK_EDGE, ROCK_EDGE_COLORS, 10)


## 메르카나의 숲 호수: 칸 네 개의 가운데마다 물가 타일을 놓아 물가가 칸 모양이 아닌 곡선이 되게 한다.
## 호수 칸의 땅은 풀밭으로 그려 두고(_draw_forest_ground), 그 위에 물과 돌 물가를 덮는다. 안개는 나중에 위에 덮인다.
func _draw_lake_shores(first: Vector2i, last: Vector2i) -> void:
	var size: float = float(_map.cell_size)
	for y: int in range(first.y - 1, last.y + 1):
		for x: int in range(first.x - 1, last.x + 1):
			var index: int = 0
			for k: int in 4:
				if _is_forest_lake(Vector2i(x + k % 2, y + k / 2)):
					index |= 1 << k
			if index == 0:
				continue
			var at: Vector2 = Vector2(x, y) * size + Vector2(size, size) * 0.5
			draw_texture_rect_region(LAKE_SHORE_SHEET, Rect2(at, Vector2(32, 32)), Rect2(index * 32, 0, 32, 32))
	# 물결: 둘레가 모두 물인 칸에만 (물가 돌에 겹치지 않게)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not _is_forest_lake(cell) or not GameState.is_revealed(cell):
				continue
			var open: bool = true
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not _is_forest_lake(cell + side):
					open = false
			if not open:
				continue
			var p: Vector2 = Vector2(cell) * size
			var shift: float = fposmod(_time * 5.0 + (x * 7 + y * 3), 22.0)
			draw_rect(Rect2(p + Vector2(shift, 9), Vector2(6, 1)), FOREST_WATER_LIGHT)
			draw_rect(Rect2(p + Vector2(fposmod(shift + 11.0, 22.0) + 4, 22), Vector2(5, 1)), FOREST_WATER_LIGHT)


func _is_forest_lake(cell: Vector2i) -> bool:
	return _map.has_cell(cell) and _map.terrain_at(cell) == ExploreMapData.Terrain.LAKE and _map.region_at(cell) == REGION_FOREST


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
		ExploreMapData.Terrain.ROCK:
			_draw_sheet(FOREST_ROCKS[h % 2], p + Vector2(10, 14))
			_draw_sheet(FOREST_ROCKS[(h >> 2) % 2], p + Vector2(21, 22))
			_draw_sheet(FOREST_ROCKS[h % 2], p + Vector2(9 + (h >> 5) % 4, 30))
			if h % 3 == 0:
				_draw_sheet(SHEET_ROCK_SMALL, p + Vector2(26, 31))
		ExploreMapData.Terrain.GROUND:
			var pick: int = h % 40
			if pick < FOREST_GROUND_PROPS.size():
				_draw_sheet(FOREST_GROUND_PROPS[pick], p + Vector2(10 + (h >> 6) % 12, 26 + (h >> 9) % 4))


## 타일 그림의 한 조각을 아래 가운데가 foot에 오도록 그린다 (도트 1점 = 1px, 크기를 바꾸지 않는다).
func _draw_sheet(region: Rect2i, foot: Vector2) -> void:
	var top_left: Vector2 = foot - Vector2(floorf(region.size.x * 0.5), region.size.y)
	draw_texture_rect_region(FOREST_SHEET, Rect2(top_left, region.size), Rect2(region))


## 다리가 세로(위아래로 건넘)인지: 위나 아래에 다리나 땅이 이어지면 세로다.
func _is_bridge_vertical(cell: Vector2i) -> bool:
	var left: int = _map.terrain_at(cell + Vector2i.LEFT)
	var right: int = _map.terrain_at(cell + Vector2i.RIGHT)
	return left == ExploreMapData.Terrain.RED_RIVER or right == ExploreMapData.Terrain.RED_RIVER


## 숲 칸: 나무 두세 그루 (칸마다 자리가 조금씩 다르다). 수도 쪽은 잎이 성긴 마른 나무.
func _draw_cell_trees(p: Vector2, h: int, region: int) -> void:
	var crown: Color = COLOR_TREE_CROWN if region == 2 else COLOR_DRY_CROWN
	var light: Color = COLOR_TREE_CROWN_LIGHT if region == 2 else COLOR_DRY_CROWN_LIGHT
	var spots: Array[Vector2] = [Vector2(2, 2), Vector2(16, 6), Vector2(6, 16), Vector2(18, 18)]
	var count: int = 2 + h % 2
	for i: int in count:
		var spot: Vector2 = spots[(h >> (i * 2) + i) % spots.size()] if i > 0 else spots[h % spots.size()]
		var q: Vector2 = p + spot
		draw_rect(Rect2(q + Vector2(5, 10), Vector2(2, 4)), COLOR_TREE_TRUNK)
		draw_rect(Rect2(q + Vector2(0, 2), Vector2(12, 9)), crown)
		draw_rect(Rect2(q + Vector2(2, 0), Vector2(8, 2)), crown)
		draw_rect(Rect2(q + Vector2(2, 2), Vector2(4, 3)), light)
		draw_rect(Rect2(q + Vector2(0, 10), Vector2(12, 1)), crown.darkened(0.3))


func _draw_boulder(p: Vector2, h: int, color: Color, dark: Color) -> void:
	var shift: float = float(h % 5) - 2.0
	draw_rect(Rect2(p + Vector2(3 + shift, 9), Vector2(26, 20)), dark)
	draw_rect(Rect2(p + Vector2(5 + shift, 6), Vector2(22, 20)), color)
	draw_rect(Rect2(p + Vector2(8 + shift, 4), Vector2(14, 3)), color)
	draw_rect(Rect2(p + Vector2(8 + shift, 7), Vector2(8, 3)), color.lightened(0.25))
	draw_rect(Rect2(p + Vector2(18 + shift, 14), Vector2(1, 6)), dark)
	if h % 3 == 0:
		# 작은 돌 하나 더
		draw_rect(Rect2(p + Vector2(24, 24), Vector2(6, 5)), color)
		draw_rect(Rect2(p + Vector2(24, 28), Vector2(6, 2)), dark)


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


## 첫 성채의 디펜스 장소: 디펜스 화면과 같은 숲, 들판, 성벽, 사다리를 scale배로 그린다.
func _draw_defense_place(origin: Vector2, scale: float) -> void:
	draw_set_transform(origin, 0.0, Vector2(scale, scale))
	var width: int = Battlefield.SCREEN_WIDTH
	draw_rect(Rect2(0, Battlefield.FOREST_TOP, width, Battlefield.FIELD_TOP - Battlefield.FOREST_TOP), COLOR_FOREST_GROUND)
	var row: int = 0
	for y: int in range(Battlefield.FOREST_TOP, Battlefield.FIELD_TOP, TILE):
		@warning_ignore("integer_division")
		var shift: int = 0 if row % 2 == 0 else -TILE / 2
		for x: int in range(shift, width, TILE):
			draw_rect(Rect2(x + 7, y + 11, 2, 4), COLOR_TREE_TRUNK)
			draw_rect(Rect2(x + 2, y + 3, 12, 9), COLOR_TREE_CROWN)
			draw_rect(Rect2(x + 4, y + 1, 8, 2), COLOR_TREE_CROWN)
			draw_rect(Rect2(x + 4, y + 3, 4, 3), COLOR_TREE_CROWN_LIGHT)
		row += 1
	row = 0
	for y: int in range(Battlefield.FIELD_TOP, Battlefield.WALL_TOP, TILE):
		var column: int = 0
		for x: int in range(0, width, TILE):
			draw_rect(Rect2(x, y, TILE, TILE), COLOR_FIELD_A if (row + column) % 2 == 0 else COLOR_FIELD_B)
			column += 1
		row += 1
	var wall_top: int = Battlefield.WALL_TOP
	var wall_bottom: int = Battlefield.WALL_BOTTOM
	draw_rect(Rect2(0, wall_top, width, 8), COLOR_WALL_EDGE)
	for x: int in range(0, width, TILE):
		draw_rect(Rect2(x, wall_top, 10, 8), COLOR_WALL_MERLON)
	var walk_top: int = wall_top + 8
	var walk_bottom: int = wall_bottom - 8
	draw_rect(Rect2(0, walk_top, width, walk_bottom - walk_top), COLOR_WALL_WALK)
	for x: int in range(0, width, TILE * 2):
		draw_rect(Rect2(x, walk_top, 1, walk_bottom - walk_top), COLOR_WALL_LINE)
	draw_rect(Rect2(0, walk_top + TILE, width, 1), COLOR_WALL_LINE)
	draw_rect(Rect2(0, walk_bottom, width, wall_bottom - walk_bottom), COLOR_WALL_EDGE)
	for x: float in Battlefield.LADDER_X:
		var half: float = Battlefield.LADDER_HALF_WIDTH
		var top: float = Battlefield.LADDER_TOP_Y
		var bottom: float = Battlefield.LADDER_BOTTOM_Y
		draw_rect(Rect2(x - half, top, 2, bottom - top), COLOR_LADDER_DARK)
		draw_rect(Rect2(x + half - 2, top, 2, bottom - top), COLOR_LADDER_DARK)
		var y: float = top + 3.0
		while y < bottom:
			draw_rect(Rect2(x - half + 2, y, half * 2.0 - 4.0, 1), COLOR_LADDER)
			y += 5.0
		# 뒤쪽(성 안쪽) 사다리: 성벽 아래끝에서 성 안 땅으로 내려간다 (디펜스 화면에서는 스킬바에 가려 보이지 않는다).
		var back_top: float = Battlefield.WALL_BOTTOM - 8.0
		var back_bottom: float = Battlefield.WALL_BOTTOM + BACK_LADDER_LENGTH
		draw_rect(Rect2(x - half, back_top, 2, back_bottom - back_top), COLOR_LADDER_DARK)
		draw_rect(Rect2(x + half - 2, back_top, 2, back_bottom - back_top), COLOR_LADDER_DARK)
		y = back_top + 3.0
		while y < back_bottom:
			draw_rect(Rect2(x - half + 2, y, half * 2.0 - 4.0, 1), COLOR_LADDER)
			y += 5.0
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
		if _map.is_blocked(cell) and GameState.is_revealed(cell):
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
		if not GameState.is_revealed(cell):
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
