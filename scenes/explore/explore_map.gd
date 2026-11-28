class_name ExploreMap
extends Node2D
## 탐색 맵 그리기: 밝혀진 칸, 안개, 성채, 주인공 일행. 카메라가 일행을 따라간다.
## 그림은 아직 도형과 색이다 (나중에 마을 지도 같은 픽셀 아트로 바꾼다).

const COLOR_GROUND_A: Color = Color("5f9e4a")
const COLOR_GROUND_B: Color = Color("588f45")
const COLOR_GRID: Color = Color(0.0, 0.0, 0.0, 0.12)
const COLOR_FOG: Color = Color("12141c")
const COLOR_FOG_EDGE: Color = Color("1d212c")
const COLOR_WALL: Color = Color("9a9aa6")
const COLOR_WALL_DARK: Color = Color("62626e")
const COLOR_HERO_BODY: Color = Color("2c4a8a")
const COLOR_HERO_SKIN: Color = Color("e8c39e")
const COLOR_NPC_BODY: Color = Color("7a5a3a")
## 옆 칸 표시: 안개 걷기 없이 갈 수 있음 / 안개 걷기 1회를 씀 / 횟수가 없어 못 감.
const COLOR_STEP_FREE: Color = Color(1.0, 1.0, 1.0, 0.35)
const COLOR_STEP_CLEAR: Color = Color(1.0, 0.85, 0.35, 0.8)
const COLOR_STEP_BLOCKED: Color = Color(1.0, 0.35, 0.3, 0.6)
## 칸 사이를 걸어가는 시간(초).
const STEP_TIME: float = 0.12

var _map: ExploreMapData
var _hero_pos: Vector2 = Vector2.ZERO
var _time: float = 0.0

@onready var _camera: Camera2D = $Camera


func setup(map: ExploreMapData) -> void:
	_map = map
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = map.width * map.cell_size
	_camera.limit_bottom = map.height * map.cell_size
	_hero_pos = cell_center(GameState.run.explore_cell)
	_camera.position = _hero_pos
	_camera.reset_smoothing()
	queue_redraw()


func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * _map.cell_size


## 맵 좌표의 점이 어느 칸인지.
func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / _map.cell_size), floori(point.y / _map.cell_size))


## 일행이 지금 칸으로 걸어간다.
func walk_to_current() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_hero_pos", cell_center(GameState.run.explore_cell), STEP_TIME)


func _process(delta: float) -> void:
	if _map == null:
		return
	_time += delta
	_camera.position = _hero_pos.round()
	queue_redraw()


func _draw() -> void:
	if _map == null:
		return
	var size: int = _map.cell_size
	var center: Vector2i = cell_at(_hero_pos)
	# 화면에 보이는 칸만 그린다 (640x360 = 가로 20칸, 세로 12칸 남짓). 맵 끝에서는 카메라가 멈추므로 넉넉히 그린다.
	var half: Vector2i = Vector2i(ceili(640.0 / size) + 1, ceili(360.0 / size) + 1)
	for y: int in range(center.y - half.y, center.y + half.y + 1):
		for x: int in range(center.x - half.x, center.x + half.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if not _map.has_cell(cell):
				continue
			var rect: Rect2 = Rect2(Vector2(cell * size), Vector2(size, size))
			if GameState.is_revealed(cell):
				draw_rect(rect, COLOR_GROUND_A if (x + y) % 2 == 0 else COLOR_GROUND_B)
				draw_rect(rect, COLOR_GRID, false, 1.0)
			else:
				draw_rect(rect, COLOR_FOG)
				draw_rect(rect.grow(-size * 0.35), COLOR_FOG_EDGE)
	_draw_wall(_map.first_wall, 0.7)
	_draw_wall(_map.last_wall, 0.9)
	for entity: ExploreEntity in _map.entities:
		if GameState.entity_at(entity.cell) != entity:
			continue  # 합류해서 사라진 영웅
		_draw_entity(entity)
	_draw_steps()
	_draw_hero()


## 칸에 있는 영웅·NPC: 밝혀졌을 때만 보인다. 영웅은 등급 색 옷, NPC는 갈색 옷.
func _draw_entity(entity: ExploreEntity) -> void:
	if not GameState.is_revealed(entity.cell):
		return
	var body: Color = COLOR_NPC_BODY
	if entity.kind == ExploreEntity.Kind.HERO and entity.hero != null:
		body = (HeroGrade.COLORS[entity.hero.grade] as Color).darkened(0.35)
	_draw_person(cell_center(entity.cell), body, 0.5)
	# 말을 걸 수 있다는 표시 (머리 위 말풍선 점).
	var top: Vector2 = (cell_center(entity.cell) + Vector2(0.0, _map.cell_size * 0.35 - 30.0)).round()
	var blink: float = 0.6 + 0.4 * sin(_time * TAU * 1.2)
	draw_rect(Rect2(top + Vector2(-4.0, -2.0), Vector2(8.0, 5.0)), Color(1.0, 1.0, 1.0, blink))
	draw_rect(Rect2(top + Vector2(-1.0, 3.0), Vector2(2.0, 2.0)), Color(1.0, 1.0, 1.0, blink))


## 성채: 밝혀졌을 때만 보인다.
func _draw_wall(cell: Vector2i, scale_ratio: float) -> void:
	if not GameState.is_revealed(cell):
		return
	var size: float = _map.cell_size
	var w: float = size * scale_ratio
	var base: Vector2 = Vector2(cell * _map.cell_size) + Vector2((size - w) * 0.5, size * 0.3)
	draw_rect(Rect2(base, Vector2(w, size * 0.55)), COLOR_WALL)
	draw_rect(Rect2(base + Vector2(0.0, size * 0.45), Vector2(w, size * 0.1)), COLOR_WALL_DARK)
	# 성가퀴
	var tooth: float = w / 5.0
	for i: int in [0, 2, 4]:
		draw_rect(Rect2(base + Vector2(tooth * i, -size * 0.12), Vector2(tooth, size * 0.12)), COLOR_WALL)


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
		var rect: Rect2 = Rect2(Vector2(cell * _map.cell_size), Vector2(_map.cell_size, _map.cell_size)).grow(-2.0)
		draw_rect(rect, color, false, 1.0)


## 주인공 일행 (지금은 주인공 하나로 그린다).
func _draw_hero() -> void:
	_draw_person(_hero_pos, COLOR_HERO_BODY, 0.0)


## 사람 하나 (center: 칸 가운데). 제자리에서 살짝 숨 쉬듯 움직인다. phase로 서로 박자를 다르게 한다.
func _draw_person(center: Vector2, body: Color, phase: float) -> void:
	var bob: float = roundf(sin((_time * 0.8 + phase) * TAU))
	var feet: Vector2 = (center + Vector2(0.0, _map.cell_size * 0.35)).round()
	draw_rect(Rect2(feet + Vector2(-5.0, -16.0 + bob), Vector2(10.0, 12.0)), body)
	draw_rect(Rect2(feet + Vector2(-4.0, -24.0 + bob), Vector2(8.0, 8.0)), COLOR_HERO_SKIN)
	draw_rect(Rect2(feet + Vector2(-6.0, -4.0), Vector2(12.0, 2.0)), Color(0.0, 0.0, 0.0, 0.25))
