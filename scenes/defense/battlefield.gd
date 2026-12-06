class_name Battlefield
extends Node2D
## 디펜스 전장의 임시 그림과 영웅의 위치. 실제 아트가 들어오기 전까지 도형과 색으로 대체한다.
## 좌표는 모두 640x360 기준이다.
##
## 영웅은 성벽 위 자기 자리에 서 있고, 양쪽 끝 사다리로 성벽 앞(전장)에 내려갈 수 있다.
## 내려가거나 올라가는 동안 크기가 점점 바뀌고, 전장에서는 작게(기본 1/2) 보인다.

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
## 성벽 위 영웅 자리 칸 수.
const SLOT_COUNT: int = 5
## 영웅이 걸어갈 수 있는 성벽 좌우 끝 여유(px).
const HERO_EDGE_MARGIN: float = 10.0
## 영웅 발 위치의 높이: 성벽 위 통로 / 성벽 바로 앞 전장.
const WALL_FEET_Y: float = WALL_BOTTOM - 12
const FIELD_FEET_Y: float = WALL_TOP - 2
## 전장에서 영웅이 걸어갈 수 있는 가장 위쪽 발 높이.
const FIELD_FEET_MIN_Y: float = FIELD_TOP + 16
## 사다리: 성벽 양쪽 끝. 성벽 앞 전장에서 성벽 위 통로까지 걸쳐 있다.
const LADDER_X: Array[float] = [14.0, 626.0]
const LADDER_HALF_WIDTH: float = 6.0
const LADDER_TOP_Y: float = WALL_TOP - 14
const LADDER_BOTTOM_Y: float = WALL_BOTTOM - 8

const COLOR_HERO_SLOT: Color = Color("3d4a7a")
const COLOR_HERO_SLOT_HEAD: Color = Color("e0c9a6")
const COLOR_HERO_DOWN: Color = Color("55555f")
const COLOR_LADDER: Color = Color("8a5a2b")
const COLOR_LADDER_DARK: Color = Color("5c3a17")
const COLOR_MOVE_SELECT: Color = Color(0.45, 0.9, 1.0)

# 영웅이 살아 있는 듯 보이게 하는 제자리 움직임 (연출 값).
const HERO_WANDER_RANGE: float = 6.0      # 자리에서 좌우로 벗어나는 최대 거리(px)
const HERO_WANDER_SPEED: float = 10.0     # 좌우로 걷는 속도(px/초)
const HERO_WAIT_MIN: float = 0.6          # 다음 움직임까지 쉬는 시간(초)
const HERO_WAIT_MAX: float = 3.0
const HERO_BREATH_PERIOD: float = 1.4     # 숨쉬기 한 번 주기(초)
## 영웅 스프라이트 1픽셀을 성벽 위에서 화면 몇 픽셀로 그리는지 (몸 약 18px → 36px로, 영웅 높이 32px에 맞춘다).
## 성벽 앞(전장)에서는 크기 배율(기본 1/2)을 곱해 1배가 된다.
const HERO_SPRITE_SCALE: float = 2.0

## 영웅이 어디에 있는지.
## WALL: 성벽 위 (자기 자리, 근접 쫓기, 돌아오기) / TO_LADDER: 성벽 위를 뛰어 사다리로 가는 중
## DESCEND: 사다리로 내려가는 중 / FIELD: 성벽 앞 전장 / FIELD_TO_LADDER: 전장에서 사다리로 가는 중
## ASCEND: 사다리로 올라가는 중
enum HeroMode { WALL, TO_LADDER, DESCEND, FIELD, FIELD_TO_LADDER, ASCEND }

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

var _hero_count: int = 0
## 영웅이 살아 있는지. 쓰러진 영웅은 회색으로 누워 있다.
var _hero_alive: Array[bool] = []
## 영웅마다 옷 색 (영웅 데이터의 color). 없으면 기본 색.
var _hero_colors: Array[Color] = []
## 영웅마다 성벽 위 자기 자리(가로 중심). 비어 있으면 영웅 수에 맞춰 가운데 기준 좌우 대칭으로 선다.
var _hero_home_x: Array[float] = []
var _hero_mode: Array[HeroMode] = []
## 영웅 발 위치(아래쪽 가운데)와 크기 배율.
var _hero_pos: Array[Vector2] = []
var _hero_scale: Array[float] = []
## 오르내리기 진행도(0~1)와 쓰는 사다리 번호.
var _hero_climb: Array[float] = []
var _hero_ladder: Array[int] = []
## 전장에서 걸어갈 곳 (없으면 NAN).
var _hero_field_goal: Array[Vector2] = []
## 성벽 위: 자기 자리에서 벗어난 거리, 쫓아가는 x (쫓지 않으면 NAN), 돌아오는 중인지, 걷는 속도(px/초).
var _hero_offset: Array[float] = []
var _hero_chase_x: Array[float] = []
var _hero_returning: Array[bool] = []
var _hero_move_speed: Array[float] = []
var _hero_target: Array[float] = []
var _hero_wait: Array[float] = []
var _hero_breath: Array[float] = []
## 영웅 스프라이트 (없으면 null, 임시 그림). 걷는 중인지, 바라보는 방향(HeroSprite 방향 이름), 지난 화면의 발 위치.
var _hero_frames: Array[SpriteFrames] = []
var _hero_walking: Array[bool] = []
var _hero_dir: Array[String] = []
var _hero_prev_pos: Array[Vector2] = []
## 영웅 상태(공격·스킬·쓰러짐 동작)를 읽어 오는 곳. 디펜스 화면이 정해 준다.
var squad: HeroSquad

## 사다리 이동 규칙 (HeroRules에서 받는다).
var _run_speed: float = 100.0
var _climb_time: float = 2.0
var _field_scale: float = 0.5
## 옮기려고 고른 영웅 (없으면 -1). 테두리와 사다리를 강조해서 그린다.
var _move_selected: int = -1
var _time: float = 0.0


## 성벽 위에 세울 영웅 수를 정한다 (1~5명).
func set_hero_count(count: int) -> void:
	_hero_count = count
	for list: Array in [_hero_alive, _hero_mode, _hero_pos, _hero_scale, _hero_climb, _hero_ladder,
			_hero_field_goal, _hero_offset, _hero_chase_x, _hero_returning, _hero_move_speed,
			_hero_target, _hero_wait, _hero_breath, _hero_walking, _hero_dir, _hero_prev_pos]:
		list.clear()
	for i: int in count:
		_hero_alive.append(true)
		_hero_mode.append(HeroMode.WALL)
		_hero_pos.append(Vector2(get_hero_x(i), WALL_FEET_Y))
		_hero_scale.append(1.0)
		_hero_climb.append(0.0)
		_hero_ladder.append(0)
		_hero_field_goal.append(Vector2(NAN, NAN))
		_hero_offset.append(0.0)
		_hero_chase_x.append(NAN)
		_hero_returning.append(false)
		_hero_move_speed.append(0.0)
		_hero_target.append(0.0)
		_hero_wait.append(randf_range(0.0, HERO_WAIT_MAX))
		_hero_breath.append(randf_range(0.0, HERO_BREATH_PERIOD))
		_hero_walking.append(false)
		_hero_dir.append("back")
		_hero_prev_pos.append(_hero_pos[i])
	queue_redraw()


## 사다리로 오르내리는 규칙. run_speed는 px/초.
func set_movement_rules(run_speed: float, climb_time: float, field_scale: float) -> void:
	_run_speed = run_speed
	_climb_time = maxf(climb_time, 0.01)
	_field_scale = field_scale


func set_hero_colors(colors: Array[Color]) -> void:
	_hero_colors = colors
	queue_redraw()


func set_hero_frames(frames: Array[SpriteFrames]) -> void:
	_hero_frames = frames
	queue_redraw()


func set_hero_alive(i: int, alive: bool) -> void:
	_hero_alive[i] = alive
	queue_redraw()


func set_move_selected(i: int) -> void:
	_move_selected = i
	queue_redraw()


## 성벽 위 자리 칸(0~4)의 가로 중심. 5칸이 가운데 기준 좌우 대칭으로 있다.
static func slot_x(slot: int) -> float:
	return HERO_CENTER_X + (slot - (SLOT_COUNT - 1) * 0.5) * HERO_SPACING


## 영웅마다 자리를 정한다 (배치 단계에서 고른 자리의 가로 중심).
func set_hero_homes(xs: Array[float]) -> void:
	_hero_home_x = xs
	for i: int in mini(_hero_count, xs.size()):
		_hero_pos[i] = Vector2(xs[i], WALL_FEET_Y)
	queue_redraw()


## i번째 영웅의 성벽 위 자기 자리(가로 중심).
func get_hero_x(i: int) -> float:
	if i < _hero_home_x.size():
		return _hero_home_x[i]
	return HERO_CENTER_X + (i - (_hero_count - 1) * 0.5) * HERO_SPACING


func get_hero_mode(i: int) -> HeroMode:
	return _hero_mode[i]


## 성벽 위에 있는지 (자기 자리, 근접 쫓기, 돌아오기 포함. 사다리로 뛰어가는 중은 아니다).
func is_hero_on_wall(i: int) -> bool:
	return _hero_mode[i] == HeroMode.WALL


## 성벽 앞 전장에 내려가 있는지 (사다리를 오르내리는 중은 아니다).
func is_hero_in_field(i: int) -> bool:
	return _hero_mode[i] == HeroMode.FIELD or _hero_mode[i] == HeroMode.FIELD_TO_LADDER


## 사다리를 오르내리는 중인지.
func is_hero_climbing(i: int) -> bool:
	return _hero_mode[i] == HeroMode.DESCEND or _hero_mode[i] == HeroMode.ASCEND


## i번째 영웅의 몸이 지금 차지하는 사각형 (크기 배율 포함, 640x360 좌표).
func get_hero_body_rect(i: int) -> Rect2:
	var s: float = _hero_scale[i]
	var feet: Vector2 = _hero_pos[i].round()
	return Rect2(feet.x - 10.0 * s, feet.y - 32.0 * s, 20.0 * s, 32.0 * s)


## i번째 영웅 그림을 그리는 발 위치(feet), 바라보는 방향(dir), 그림 배율(scale). 그림 위의 한 점을 화면 좌표로 바꿀 때 쓴다.
func get_hero_sprite_point(i: int) -> Dictionary:
	return { "feet": _hero_pos[i].round(), "dir": _hero_dir[i], "scale": HERO_SPRITE_SCALE * _hero_scale[i] }


## 사다리 k의 영역 (누를 수 있는 곳).
func get_ladder_rect(k: int) -> Rect2:
	return Rect2(LADDER_X[k] - LADDER_HALF_WIDTH - 2.0, LADDER_TOP_Y,
			(LADDER_HALF_WIDTH + 2.0) * 2.0, LADDER_BOTTOM_Y - LADDER_TOP_Y)


## 그 위치의 사다리 번호. 없으면 -1.
func ladder_at_point(point: Vector2) -> int:
	for k: int in LADDER_X.size():
		if get_ladder_rect(k).has_point(point):
			return k
	return -1


## 영웅을 사다리 k로 보낸다. 성벽 위면 뛰어가서 내려가고, 전장이면 걸어가서 올라간다.
## 오르내리는 중이거나 쓰러진 영웅은 받지 않는다. 받았으면 true.
func order_hero_ladder(i: int, k: int) -> bool:
	if not _hero_alive[i] or is_hero_climbing(i):
		return false
	_hero_ladder[i] = k
	if is_hero_in_field(i):
		_hero_mode[i] = HeroMode.FIELD_TO_LADDER
	else:
		_hero_mode[i] = HeroMode.TO_LADDER
		_hero_chase_x[i] = NAN
		_hero_returning[i] = false
	return true


## 전장에 내려가 있는 영웅을 그 위치로 걸어가게 한다. 받았으면 true.
func order_hero_walk(i: int, point: Vector2) -> bool:
	if not _hero_alive[i] or not is_hero_in_field(i):
		return false
	_hero_mode[i] = HeroMode.FIELD
	_hero_field_goal[i] = Vector2(
		clampf(point.x, HERO_EDGE_MARGIN, SCREEN_WIDTH - HERO_EDGE_MARGIN),
		clampf(point.y, FIELD_FEET_MIN_Y, FIELD_FEET_Y))
	return true


## 성벽 위에서 영웅을 x 위치로 걸어가게 한다 (근접 영웅이 성벽에 붙은 몬스터에게 갈 때).
## speed는 px/초. 성벽 위(WALL)에 있을 때만 받는다.
func set_hero_chase(i: int, x: float, speed: float) -> void:
	if _hero_mode[i] != HeroMode.WALL:
		return
	_hero_chase_x[i] = clampf(x, HERO_EDGE_MARGIN, SCREEN_WIDTH - HERO_EDGE_MARGIN)
	_hero_move_speed[i] = speed


## 쫓기를 멈추고 자기 자리로 걸어 돌아가게 한다.
func clear_hero_chase(i: int) -> void:
	if not is_nan(_hero_chase_x[i]):
		_hero_chase_x[i] = NAN
		_hero_returning[i] = true


## 영웅이 성벽 위 자기 자리를 떠나 있는지.
func is_hero_away(i: int) -> bool:
	return _hero_mode[i] != HeroMode.WALL or not is_nan(_hero_chase_x[i]) or _hero_returning[i]


func _process(delta: float) -> void:
	_time += delta
	for i: int in _hero_count:
		if not _hero_alive[i]:
			continue
		_hero_breath[i] = fmod(_hero_breath[i] + delta, HERO_BREATH_PERIOD)
		match _hero_mode[i]:
			HeroMode.WALL:
				_update_on_wall(i, delta)
			HeroMode.TO_LADDER:
				var goal: Vector2 = Vector2(LADDER_X[_hero_ladder[i]], WALL_FEET_Y)
				_hero_pos[i] = _hero_pos[i].move_toward(goal, _run_speed * delta)
				if _hero_pos[i].is_equal_approx(goal):
					_hero_mode[i] = HeroMode.DESCEND
					_hero_climb[i] = 0.0
			HeroMode.DESCEND:
				_update_climb(i, delta, true)
			HeroMode.FIELD:
				if not is_nan(_hero_field_goal[i].x):
					_hero_pos[i] = _hero_pos[i].move_toward(_hero_field_goal[i], _run_speed * delta)
					if _hero_pos[i].is_equal_approx(_hero_field_goal[i]):
						_hero_field_goal[i] = Vector2(NAN, NAN)
			HeroMode.FIELD_TO_LADDER:
				var goal: Vector2 = Vector2(LADDER_X[_hero_ladder[i]], FIELD_FEET_Y)
				_hero_pos[i] = _hero_pos[i].move_toward(goal, _run_speed * delta)
				if _hero_pos[i].is_equal_approx(goal):
					_hero_mode[i] = HeroMode.ASCEND
					_hero_climb[i] = 0.0
			HeroMode.ASCEND:
				_update_climb(i, delta, false)
		_update_facing(i)
	queue_redraw()


## 지난 화면보다 움직였으면 걷는 중이고, 움직인 쪽을 본다. 서 있으면 몬스터 쪽(위)을 본다.
func _update_facing(i: int) -> void:
	var step: Vector2 = _hero_pos[i] - _hero_prev_pos[i]
	_hero_prev_pos[i] = _hero_pos[i]
	_hero_walking[i] = step.length_squared() > 0.0001
	if is_hero_climbing(i):
		_hero_dir[i] = "back"
	elif _hero_walking[i]:
		_hero_dir[i] = HeroSprite.dir_name(step)
	else:
		_hero_dir[i] = "back"


## 사다리 오르내리기: _climb_time초 동안 위치와 크기가 바뀐다.
func _update_climb(i: int, delta: float, down: bool) -> void:
	_hero_climb[i] = minf(_hero_climb[i] + delta / _climb_time, 1.0)
	var t: float = _hero_climb[i] if down else 1.0 - _hero_climb[i]
	var x: float = LADDER_X[_hero_ladder[i]]
	_hero_pos[i] = Vector2(x, lerpf(WALL_FEET_Y, FIELD_FEET_Y, t))
	_hero_scale[i] = lerpf(1.0, _field_scale, t)
	if _hero_climb[i] < 1.0:
		return
	if down:
		_hero_mode[i] = HeroMode.FIELD
		_hero_field_goal[i] = Vector2(NAN, NAN)
	else:
		# 성벽 위에 올라오면 자기 자리로 걸어 돌아간다.
		_hero_mode[i] = HeroMode.WALL
		_hero_offset[i] = x - get_hero_x(i)
		_hero_target[i] = _hero_offset[i]
		_hero_chase_x[i] = NAN
		_hero_returning[i] = true
		_hero_move_speed[i] = _run_speed


func _update_on_wall(i: int, delta: float) -> void:
	if not is_nan(_hero_chase_x[i]):
		# 쫓기: 목표 x까지 걷는다.
		var goal: float = _hero_chase_x[i] - get_hero_x(i)
		_hero_offset[i] = move_toward(_hero_offset[i], goal, _hero_move_speed[i] * delta)
		_hero_target[i] = _hero_offset[i]
	elif _hero_returning[i]:
		# 돌아오기: 자기 자리(가운데)로 걷고, 도착하면 다시 제자리 움직임을 한다.
		_hero_offset[i] = move_toward(_hero_offset[i], 0.0, _hero_move_speed[i] * delta)
		_hero_target[i] = _hero_offset[i]
		if is_zero_approx(_hero_offset[i]):
			_hero_returning[i] = false
	elif is_equal_approx(_hero_offset[i], _hero_target[i]):
		# 잠깐 서 있다가 새 위치를 고른다.
		_hero_wait[i] -= delta
		if _hero_wait[i] <= 0.0:
			_hero_target[i] = round(randf_range(-HERO_WANDER_RANGE, HERO_WANDER_RANGE))
			_hero_wait[i] = randf_range(HERO_WAIT_MIN, HERO_WAIT_MAX)
	else:
		_hero_offset[i] = move_toward(_hero_offset[i], _hero_target[i], HERO_WANDER_SPEED * delta)
	_hero_pos[i] = Vector2(get_hero_x(i) + _hero_offset[i], WALL_FEET_Y)
	_hero_scale[i] = 1.0


func _draw() -> void:
	_draw_forest()
	_draw_field()
	_draw_wall()
	_draw_ladders()
	_draw_heroes()


func _draw_forest() -> void:
	draw_rect(Rect2(0, FOREST_TOP, SCREEN_WIDTH, FIELD_TOP - FOREST_TOP), COLOR_FOREST_GROUND)
	var row: int = 0
	for y: int in range(FOREST_TOP, FIELD_TOP, TILE):
		# 줄마다 반 칸씩 어긋나게 심는다.
		@warning_ignore("integer_division")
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


func _draw_ladders() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * 2.0)
	for k: int in LADDER_X.size():
		var x: float = LADDER_X[k]
		var rail: Color = COLOR_LADDER_DARK
		var rung: Color = COLOR_LADDER
		if _move_selected >= 0:
			# 영웅을 골랐을 때는 사다리가 밝게 깜빡여 누를 곳을 알려 준다.
			rail = COLOR_LADDER_DARK.lerp(COLOR_MOVE_SELECT, 0.5 * pulse)
			rung = COLOR_LADDER.lerp(COLOR_MOVE_SELECT, 0.6 * pulse)
		draw_rect(Rect2(x - LADDER_HALF_WIDTH, LADDER_TOP_Y, 2, LADDER_BOTTOM_Y - LADDER_TOP_Y), rail)
		draw_rect(Rect2(x + LADDER_HALF_WIDTH - 2, LADDER_TOP_Y, 2, LADDER_BOTTOM_Y - LADDER_TOP_Y), rail)
		var y: float = LADDER_TOP_Y + 3.0
		while y < LADDER_BOTTOM_Y:
			draw_rect(Rect2(x - LADDER_HALF_WIDTH + 2, y, LADDER_HALF_WIDTH * 2.0 - 4.0, 1), rung)
			y += 5.0


func _draw_heroes() -> void:
	# 영웅 임시 그림: 높이 32px (타일 2칸). 머리 12x12 + 몸 20x20. 크기 배율만큼 줄여 그린다.
	for i: int in _hero_count:
		var feet: Vector2 = _hero_pos[i].round()
		var s: float = _hero_scale[i]
		if i < _hero_frames.size() and _hero_frames[i] != null:
			# 앞 영웅의 임시 그림이 바꾼 그리기 위치·배율을 되돌리고 그린다.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_draw_hero_sprite(i, _hero_frames[i], feet, s)
			continue
		draw_set_transform(feet, 0.0, Vector2(s, s))
		if not _hero_alive[i]:
			# 쓰러진 영웅: 회색으로 옆으로 누운 모습.
			draw_rect(Rect2(-16, -12, 12, 10), COLOR_HERO_DOWN)
			draw_rect(Rect2(-4, -14, 20, 12), COLOR_HERO_DOWN.darkened(0.2))
			continue
		# 숨쉬기: 주기의 절반 동안 머리와 어깨가 1px 내려간다 (성벽 위에서만).
		var breath: int = 0
		if _hero_mode[i] == HeroMode.WALL and _hero_breath[i] > HERO_BREATH_PERIOD * 0.5:
			breath = 1
		draw_rect(Rect2(-6, -32 + breath, 12, 12), COLOR_HERO_SLOT_HEAD)
		var body: Color = _hero_colors[i] if i < _hero_colors.size() else COLOR_HERO_SLOT
		draw_rect(Rect2(-10, -20 + breath, 20, 20 - breath), body)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _move_selected >= 0 and _move_selected < _hero_count and _hero_alive[_move_selected]:
		var body: Rect2 = get_hero_body_rect(_move_selected)
		var pulse: float = 0.55 + 0.45 * sin(_time * TAU * 2.0)
		draw_rect(body.grow(2.0), Color(COLOR_MOVE_SELECT, pulse), false, 1.0)
		draw_rect(body.grow(3.0), Color(COLOR_MOVE_SELECT, pulse * 0.4), false, 1.0)


## 영웅 스프라이트: 공격·스킬·쓰러짐 동작 중이면 그 동작, 아니면 오르기 / 걷기 / 서 있기.
func _draw_hero_sprite(i: int, frames: SpriteFrames, feet: Vector2, s: float) -> void:
	var dir: String = _hero_dir[i]
	var action: StringName = &""
	var time: float = _time
	if squad != null and i < squad.count():
		var state: HeroSquad.HeroState = squad.get_state(i)
		if state.action != &"" and (not _hero_alive[i] or not HeroSprite.is_finished(frames, state.action, dir, state.action_time)):
			action = state.action
			time = state.action_time
	if not _hero_alive[i]:
		action = HeroSprite.DEATH
	if action == &"":
		if is_hero_climbing(i):
			action = HeroSprite.CLIMB
		elif _hero_walking[i]:
			action = HeroSprite.WALK
		else:
			action = HeroSprite.IDLE
	HeroSprite.draw(self, frames, action, dir, time, feet, HERO_SPRITE_SCALE * s)
