class_name Monster
extends Node2D
## 위에서 내려와 성벽에 닿으면 멈추고 일정 간격으로 성벽을 때린다.
## 위치의 기준점은 몸의 아래쪽 가운데다.

## 성벽을 한 번 때릴 때마다 보낸다.
signal attacked(damage: int)
## 체력이 0이 되어 죽을 때 보낸다.
signal died(monster: Monster)

## 때릴 때 앞으로 내미는 연출 (수치가 아니라 연출 값).
const LUNGE_TIME: float = 0.12
const LUNGE_DISTANCE: int = 2
const COLOR_EYE: Color = Color("f6e27a")
## 판의 기울기(아래로 향하는 성분)가 이보다 작으면 수평 판으로 보고 가까운 끝으로 돌아간다.
const SLIDE_MIN_SLOPE: float = 0.2

var _data: MonsterData
var _move_speed: float = 0.0
var _stop_y: float = 0.0
var _hp: float = 0.0
## 이미 날아오고 있는 화살들이 줄 피해의 합. 같은 몬스터에 화살이 몰리지 않게 한다.
var _incoming_damage: float = 0.0
var _attack_timer: float = 0.0
var _lunge_left: float = 0.0
## 놓인 장애물(판)들.
var _obstacles: ObstacleLayer
## 판에 막혀 옆으로 돌아가는 방향. -1 왼쪽, 1 오른쪽, 0은 막히지 않음.
var _slide_direction: int = 0


func setup(data: MonsterData, move_speed: float, stop_y: float, obstacles: ObstacleLayer) -> void:
	_data = data
	_move_speed = move_speed
	_stop_y = stop_y
	_hp = data.max_hp
	_obstacles = obstacles


## 몸의 가운데 (화살이 노리는 곳).
func get_center() -> Vector2:
	return position + Vector2(0.0, -_data.size * 0.5)


## 날아오는 화살만으로 이미 죽게 되어 있는지.
func is_doomed() -> bool:
	return _incoming_damage >= _hp


func reserve_damage(damage: float) -> void:
	_incoming_damage += damage


func take_damage(damage: float, was_reserved: bool) -> void:
	if was_reserved:
		_incoming_damage -= damage
	if _hp <= 0.0:
		# 이미 죽었다 (스킬과 화살이 같은 프레임에 맞힌 경우). 처치를 두 번 세지 않는다.
		return
	_hp -= damage
	if _hp <= 0.0:
		died.emit(self)
		queue_free()


func _process(delta: float) -> void:
	if _data == null:
		return
	if position.y < _stop_y:
		_move(delta)
		return

	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		_lunge_left = LUNGE_TIME
		attacked.emit(_data.attack_damage)
		queue_redraw()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		if _lunge_left <= 0.0:
			queue_redraw()


## 아래로 내려간다. 판에 막히면 판의 기울기를 따라 미끄러져 내려가고,
## 판이 거의 수평이면 가까운 쪽 끝으로 돌아간다.
func _move(delta: float) -> void:
	var step: float = _move_speed * delta
	var radius: float = _data.size * 0.5
	var center: Vector2 = get_center()
	var plank: ObstacleLayer.Plank = _obstacles.find_blocking(center + Vector2(0.0, step), radius)
	if plank == null:
		position.y = minf(position.y + step, _stop_y)
		_slide_direction = 0
		return

	# 판에 막혀 있는 동안은 느려진다.
	step *= _obstacles.slow_multiplier
	# 판을 따라 아래로 내려가는 방향.
	var along: Vector2 = (plank.b - plank.a).normalized()
	if along.y < 0.0:
		along = -along
	if along.y < SLIDE_MIN_SLOPE:
		if _slide_direction == 0:
			var left_x: float = minf(plank.a.x, plank.b.x)
			var right_x: float = maxf(plank.a.x, plank.b.x)
			_slide_direction = -1 if center.x - left_x <= right_x - center.x else 1
		along = Vector2(_slide_direction, 0.0)
	else:
		_slide_direction = 1 if along.x > 0.0 else -1

	var next_center: Vector2 = _obstacles.push_out(center + along * step, radius)
	if next_center.x < radius or next_center.x > Battlefield.SCREEN_WIDTH - radius:
		# 화면 끝에 막히면 반대쪽으로 돌아간다.
		_slide_direction = -_slide_direction
		return
	position = next_center + Vector2(0.0, radius)
	position.y = minf(position.y, _stop_y)


func _draw() -> void:
	if _data == null:
		return
	var size: int = _data.size
	var lunge: int = LUNGE_DISTANCE if _lunge_left > 0.0 else 0
	@warning_ignore("integer_division")
	var left: int = -size / 2
	var top: int = -size + lunge
	draw_rect(Rect2(left, top, size, size), _data.color)
	# 아래(성벽 쪽)를 보는 눈.
	@warning_ignore("integer_division")
	var eye: int = maxi(size / 8, 1)
	draw_rect(Rect2(left + eye * 2, top + size - eye * 4, eye, eye), COLOR_EYE)
	draw_rect(Rect2(left + size - eye * 3, top + size - eye * 4, eye, eye), COLOR_EYE)
