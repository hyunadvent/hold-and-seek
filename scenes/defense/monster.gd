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

var _data: MonsterData
var _move_speed: float = 0.0
var _stop_y: float = 0.0
var _hp: float = 0.0
## 이미 날아오고 있는 화살들이 줄 피해의 합. 같은 몬스터에 화살이 몰리지 않게 한다.
var _incoming_damage: float = 0.0
var _attack_timer: float = 0.0
var _lunge_left: float = 0.0


func setup(data: MonsterData, move_speed: float, stop_y: float) -> void:
	_data = data
	_move_speed = move_speed
	_stop_y = stop_y
	_hp = data.max_hp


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
	_hp -= damage
	if _hp <= 0.0:
		died.emit(self)
		queue_free()


func _process(delta: float) -> void:
	if _data == null:
		return
	if position.y < _stop_y:
		position.y = minf(position.y + _move_speed * delta, _stop_y)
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
