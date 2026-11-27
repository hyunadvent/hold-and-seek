class_name Battlefield
extends Node2D
## 디펜스 전장의 임시 그림. 실제 아트가 들어오기 전까지 도형과 색으로 대체한다.
## 좌표는 모두 640x360 기준이다.

const TILE: int = 16
const SCREEN_WIDTH: int = 640

# 세로 배치 (위에서 아래로). HUD(0~24)와 스킬바(304~360)는 UI가 덮는다.
const FOREST_TOP: int = 24
const FIELD_TOP: int = 88
const WALL_TOP: int = 248
const WALL_BOTTOM: int = 304

# 성벽 위 영웅 자리: 영웅 수(1~5)에 상관없이 화면 정가운데(320)를 기준으로 좌우 대칭으로 선다.
# 간격은 스킬바 묶음 너비(104)와 같아서, 각 영웅이 자기 스킬바 묶음 바로 위에 온다.
const HERO_CENTER_X: int = 320
const HERO_SPACING: int = 104
const COLOR_HERO_SLOT: Color = Color("3d4a7a")
const COLOR_HERO_SLOT_HEAD: Color = Color("e0c9a6")

# 영웅이 살아 있는 듯 보이게 하는 제자리 움직임 (임시. 실제 영웅은 5번에서 만든다).
const HERO_WANDER_RANGE: float = 6.0      # 자리에서 좌우로 벗어나는 최대 거리(px)
const HERO_WANDER_SPEED: float = 10.0     # 좌우로 걷는 속도(px/초)
const HERO_WAIT_MIN: float = 0.6          # 다음 움직임까지 쉬는 시간(초)
const HERO_WAIT_MAX: float = 3.0
const HERO_BREATH_PERIOD: float = 1.4     # 숨쉬기 한 번 주기(초)

var _hero_count: int = 0
var _hero_offset: Array[float] = []
var _hero_target: Array[float] = []
var _hero_wait: Array[float] = []
var _hero_breath: Array[float] = []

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


## 성벽 위에 세울 영웅 수를 정한다 (1~5명).
func set_hero_count(count: int) -> void:
	_hero_count = count
	_hero_offset.clear()
	_hero_target.clear()
	_hero_wait.clear()
	_hero_breath.clear()
	for i: int in count:
		_hero_offset.append(0.0)
		_hero_target.append(0.0)
		_hero_wait.append(randf_range(0.0, HERO_WAIT_MAX))
		_hero_breath.append(randf_range(0.0, HERO_BREATH_PERIOD))
	queue_redraw()


## i번째 영웅이 서는 자리의 가로 중심.
func get_hero_x(i: int) -> float:
	return HERO_CENTER_X + (i - (_hero_count - 1) * 0.5) * HERO_SPACING


func _process(delta: float) -> void:
	for i: int in _hero_count:
		_hero_breath[i] = fmod(_hero_breath[i] + delta, HERO_BREATH_PERIOD)
		if is_equal_approx(_hero_offset[i], _hero_target[i]):
			# 잠깐 서 있다가 새 위치를 고른다.
			_hero_wait[i] -= delta
			if _hero_wait[i] <= 0.0:
				_hero_target[i] = round(randf_range(-HERO_WANDER_RANGE, HERO_WANDER_RANGE))
				_hero_wait[i] = randf_range(HERO_WAIT_MIN, HERO_WAIT_MAX)
		else:
			_hero_offset[i] = move_toward(_hero_offset[i], _hero_target[i], HERO_WANDER_SPEED * delta)
	queue_redraw()


func _draw() -> void:
	_draw_forest()
	_draw_field()
	_draw_wall()


func _draw_forest() -> void:
	draw_rect(Rect2(0, FOREST_TOP, SCREEN_WIDTH, FIELD_TOP - FOREST_TOP), COLOR_FOREST_GROUND)
	var row: int = 0
	for y: int in range(FOREST_TOP, FIELD_TOP, TILE):
		# 줄마다 반 칸씩 어긋나게 심는다.
		var shift: int = 0 if row % 2 == 0 else -TILE / 2
		for x: int in range(shift, SCREEN_WIDTH, TILE):
			_draw_tree(Vector2i(x, y))
		row += 1


func _draw_tree(cell: Vector2i) -> void:
	draw_rect(Rect2(cell.x + 7, cell.y + 11, 2, 4), COLOR_TREE_TRUNK)
	draw_rect(Rect2(cell.x + 2, cell.y + 3, 12, 9), COLOR_TREE_CROWN)
	draw_rect(Rect2(cell.x + 4, cell.y + 1, 8, 2), COLOR_TREE_CROWN)
	draw_rect(Rect2(cell.x + 4, cell.y + 3, 4, 3), COLOR_TREE_CROWN_LIGHT)


func _draw_field() -> void:
	var row: int = 0
	for y: int in range(FIELD_TOP, WALL_TOP, TILE):
		var column: int = 0
		for x: int in range(0, SCREEN_WIDTH, TILE):
			var color: Color = COLOR_FIELD_A if (row + column) % 2 == 0 else COLOR_FIELD_B
			draw_rect(Rect2(x, y, TILE, TILE), color)
			column += 1
		row += 1


func _draw_wall() -> void:
	# 위쪽(몬스터가 오는 쪽) 가장자리: 총안이 있는 흉벽.
	draw_rect(Rect2(0, WALL_TOP, SCREEN_WIDTH, 8), COLOR_WALL_EDGE)
	for x: int in range(0, SCREEN_WIDTH, TILE):
		draw_rect(Rect2(x, WALL_TOP, 10, 8), COLOR_WALL_MERLON)

	# 영웅이 서는 성벽 위 통로.
	var walk_top: int = WALL_TOP + 8
	var walk_bottom: int = WALL_BOTTOM - 8
	draw_rect(Rect2(0, walk_top, SCREEN_WIDTH, walk_bottom - walk_top), COLOR_WALL_WALK)
	for x: int in range(0, SCREEN_WIDTH, TILE * 2):
		draw_rect(Rect2(x, walk_top, 1, walk_bottom - walk_top), COLOR_WALL_LINE)
	draw_rect(Rect2(0, walk_top + TILE, SCREEN_WIDTH, 1), COLOR_WALL_LINE)

	# 아래쪽(성 안쪽) 가장자리.
	draw_rect(Rect2(0, walk_bottom, SCREEN_WIDTH, WALL_BOTTOM - walk_bottom), COLOR_WALL_EDGE)

	# 영웅 자리 표시 (임시. 실제 영웅은 5번에서 만든다).
	for i: int in _hero_count:
		var x: int = roundi(get_hero_x(i) + _hero_offset[i])
		# 숨쉬기: 주기의 절반 동안 머리와 어깨가 1px 내려간다.
		var breath: int = 0
		if i < _hero_breath.size() and _hero_breath[i] > HERO_BREATH_PERIOD * 0.5:
			breath = 1
		# 높이 32px (타일 2칸). 머리 12x12 + 몸 20x20.
		draw_rect(Rect2(x - 6, walk_bottom - 36 + breath, 12, 12), COLOR_HERO_SLOT_HEAD)
		draw_rect(Rect2(x - 10, walk_bottom - 24 + breath, 20, 20 - breath), COLOR_HERO_SLOT)
