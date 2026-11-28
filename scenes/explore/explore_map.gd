class_name ExploreMap
extends Node2D
## 탐색 맵 그리기: 밝혀진 칸, 안개, 첫 성채(디펜스 장소), 영웅·NPC, 주인공 일행. 카메라가 일행을 따라간다.
## 맵 좌표 1 = 디펜스 화면 1px이다. 탐색 화면은 view_zoom(0.5)으로 줄여 디펜스보다 넓게 보이고,
## 성벽에 올라 디펜스로 넘어갈 때 1로 확대되어 디펜스 화면과 같은 모습이 된다.
## 그림은 아직 도형과 색이다 (나중에 마을 지도 같은 픽셀 아트로 바꾼다).

## 확대가 끝났다 (디펜스로 넘어가도 된다).
signal zoom_in_finished

const COLOR_GROUND_A: Color = Color("5f9e4a")
const COLOR_GROUND_B: Color = Color("588f45")
const COLOR_GRID: Color = Color(0.0, 0.0, 0.0, 0.12)
const COLOR_FOG: Color = Color("12141c")
const COLOR_FOG_EDGE: Color = Color("1d212c")
const COLOR_WALL: Color = Color("9a9aa6")
const COLOR_WALL_DARK: Color = Color("62626e")
const COLOR_HERO_BODY: Color = Color("3d4a7a")
const COLOR_HERO_SKIN: Color = Color("e0c9a6")
const COLOR_NPC_BODY: Color = Color("7a5a3a")
## 옆 칸 표시: 안개 걷기 없이 갈 수 있음 / 안개 걷기 1회를 씀 / 횟수가 없어 못 감.
const COLOR_STEP_FREE: Color = Color(1.0, 1.0, 1.0, 0.35)
const COLOR_STEP_CLEAR: Color = Color(1.0, 0.85, 0.35, 0.8)
const COLOR_STEP_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.6)
## 칸 사이를 걸어가는 시간(초).
const STEP_TIME: float = 0.12
## 선 두께(맵 좌표). 줄여 보이므로 2로 그려야 화면에서 1px이 된다.
const LINE: float = 2.0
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

var _map: ExploreMapData
## 일행의 발 위치 (맵 좌표).
var _hero_feet: Vector2 = Vector2.ZERO
var _time: float = 0.0
## 연출 중에는 카메라가 일행 대신 이 곳을 본다 (NAN이면 일행).
var _camera_focus: Vector2 = Vector2(NAN, NAN)

@onready var _camera: Camera2D = $Camera


func setup(map: ExploreMapData) -> void:
	_map = map
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = map.width * map.cell_size
	_camera.limit_bottom = map.height * map.cell_size
	_camera.zoom = Vector2(map.view_zoom, map.view_zoom)
	_hero_feet = cell_feet(GameState.run.explore_cell)
	_camera.position = _hero_feet
	_camera.reset_smoothing()
	queue_redraw()


func cell_center(cell: Vector2i) -> Vector2:
	return _map.cell_center(cell)


## 칸에 선 사람의 발 위치 (칸 아래쪽).
func cell_feet(cell: Vector2i) -> Vector2:
	return cell_center(cell) + Vector2(0.0, _map.cell_size * 0.5 - 2.0)


## 맵 좌표의 점이 어느 칸인지.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / _map.cell_size), floori(point.y / _map.cell_size))


## 일행이 지금 칸으로 걸어간다.
func walk_to_current(time: float = STEP_TIME) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_feet", cell_feet(GameState.run.explore_cell), time)


## 첫 성채: 왼쪽 사다리를 타고 성벽 위로 올라간 뒤, 디펜스 화면 크기로 확대한다.
func climb_and_zoom_in(climb_time: float, zoom_time: float) -> void:
	var origin: Vector2 = _map.get_first_wall_origin()
	var ladder_bottom: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y)
	var wall_top: Vector2 = origin + Vector2(Battlefield.LADDER_X[0], Battlefield.WALL_FEET_Y)
	var screen_center: Vector2 = origin + Vector2(Battlefield.SCREEN_WIDTH * 0.5, 180.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_feet", ladder_bottom, STEP_TIME)
	tween.tween_property(self, "_hero_feet", wall_top, climb_time)
	tween.tween_callback(func() -> void: _camera_focus = _camera.get_screen_center_position())
	tween.tween_property(self, "_camera_focus", screen_center, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_camera, "zoom", Vector2.ONE, zoom_time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: zoom_in_finished.emit())


func _process(delta: float) -> void:
	if _map == null:
		return
	_time += delta
	_camera.position = (_hero_feet if is_nan(_camera_focus.x) else _camera_focus).round()
	queue_redraw()


func _draw() -> void:
	if _map == null:
		return
	var size: int = _map.cell_size
	var center: Vector2i = cell_at(_camera.get_screen_center_position())
	# 화면에 보이는 칸만 그린다 (줄여 보이는 만큼 넓게).
	var view: Vector2 = Vector2(640.0, 360.0) / _camera.zoom
	var half: Vector2i = Vector2i(ceili(view.x * 0.5 / size) + 1, ceili(view.y * 0.5 / size) + 1)
	var first: Vector2i = center - half
	var last: Vector2i = center + half
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if _map.has_cell(cell) and GameState.is_revealed(cell):
				var rect: Rect2 = Rect2(Vector2(cell * size), Vector2(size, size))
				draw_rect(rect, COLOR_GROUND_A if (x + y) % 2 == 0 else COLOR_GROUND_B)
				draw_rect(rect, COLOR_GRID, false, LINE)
	_draw_defense_place(_map.get_first_wall_origin())
	_draw_wall_marker(_map.last_wall, 0.9)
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
	if is_nan(_camera_focus.x):
		_draw_steps()
	_draw_person(_hero_feet, COLOR_HERO_BODY, 0.0)


## 첫 성채의 디펜스 장소: 디펜스 화면과 같은 숲, 들판, 성벽, 사다리 (origin = 디펜스 화면 왼쪽 위).
func _draw_defense_place(origin: Vector2) -> void:
	draw_set_transform(origin)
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
	draw_set_transform(Vector2.ZERO)


## 최후의 성채 (아직 표시만): 밝혀졌을 때만 보인다.
func _draw_wall_marker(cell: Vector2i, scale_ratio: float) -> void:
	if not GameState.is_revealed(cell):
		return
	var size: float = _map.cell_size
	var w: float = size * scale_ratio
	var base: Vector2 = Vector2(cell * _map.cell_size) + Vector2((size - w) * 0.5, size * 0.3)
	draw_rect(Rect2(base, Vector2(w, size * 0.55)), COLOR_WALL)
	draw_rect(Rect2(base + Vector2(0.0, size * 0.45), Vector2(w, size * 0.1)), COLOR_WALL_DARK)
	var tooth: float = w / 5.0
	for i: int in [0, 2, 4]:
		draw_rect(Rect2(base + Vector2(tooth * i, -size * 0.12), Vector2(tooth, size * 0.12)), COLOR_WALL)


## 칸에 있는 영웅·NPC: 영웅은 등급 색 옷, NPC는 갈색 옷. 머리 위에 말을 걸 수 있다는 표시.
func _draw_entity(entity: ExploreEntity) -> void:
	var body: Color = COLOR_NPC_BODY
	if entity.kind == ExploreEntity.Kind.HERO and entity.hero != null:
		body = (HeroGrade.COLORS[entity.hero.grade] as Color).darkened(0.35)
	var feet: Vector2 = cell_feet(entity.cell)
	_draw_person(feet, body, 0.5)
	var top: Vector2 = (feet + Vector2(0.0, -44.0)).round()
	var blink: float = 0.6 + 0.4 * sin(_time * TAU * 1.2)
	draw_rect(Rect2(top + Vector2(-8.0, -4.0), Vector2(16.0, 8.0)), Color(1.0, 1.0, 1.0, blink))
	draw_rect(Rect2(top + Vector2(-2.0, 4.0), Vector2(4.0, 4.0)), Color(1.0, 1.0, 1.0, blink))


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
		var color: Color = COLOR_STEP_FREE
		if not GameState.can_enter(cell):
			color = COLOR_STEP_BLOCKED
		elif GameState.run.fog_clears > 0 and GameState.would_clear_fog(cell):
			color = COLOR_STEP_CLEAR
		var rect: Rect2 = Rect2(Vector2(cell * _map.cell_size), Vector2(_map.cell_size, _map.cell_size)).grow(-3.0)
		draw_rect(rect, color, false, LINE)


## 사람 하나 (feet: 발 위치). 디펜스 영웅과 같은 크기(높이 32: 머리 12 + 몸 20). 숨 쉬듯 살짝 움직인다.
func _draw_person(feet: Vector2, body: Color, phase: float) -> void:
	var bob: float = roundf(sin((_time * 0.8 + phase) * TAU))
	var base: Vector2 = feet.round()
	draw_rect(Rect2(base + Vector2(-10.0, -20.0 + bob), Vector2(20.0, 20.0)), body)
	draw_rect(Rect2(base + Vector2(-6.0, -32.0 + bob), Vector2(12.0, 12.0)), COLOR_HERO_SKIN)
	draw_rect(Rect2(base + Vector2(-12.0, -2.0), Vector2(24.0, 3.0)), Color(0.0, 0.0, 0.0, 0.25))
