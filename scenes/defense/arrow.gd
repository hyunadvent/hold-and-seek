class_name Arrow
extends Node2D
## 병력이 쏜 화살 (무속성). 화면 밖 좌우 성벽에서 날아와 목표 몬스터를 맞힌다.

const LENGTH: float = 10.0
const COLOR_SHAFT: Color = Color("f2e6c8")
const COLOR_TIP: Color = Color("3a3a44")

var _target: Monster
var _damage: float = 0.0
var _speed: float = 0.0
var _direction: Vector2 = Vector2.RIGHT


func setup(target: Monster, damage: float, speed: float) -> void:
	_target = target
	_damage = damage
	_speed = speed
	_target.reserve_damage(damage)


func _process(delta: float) -> void:
	if not is_instance_valid(_target) or _target.is_dying():
		# 목표가 먼저 쓰러졌다: 그 자리 앞 땅에 박힌다 (사용자 요청 "실제 전장", 잠시 남는다).
		var field: Battlefield = BattleFx.find_battlefield(self)
		if field != null:
			field.add_stuck_arrow(position + _direction * 6.0, _direction)
		queue_free()
		return
	var goal: Vector2 = _target.get_center()
	var step: float = _speed * delta
	if position.distance_to(goal) <= step:
		_target.take_damage(_damage, Element.Type.NONE, true)
		queue_free()
		return
	_direction = position.direction_to(goal)
	position += _direction * step
	queue_redraw()


func _draw() -> void:
	draw_line(-_direction * LENGTH, Vector2.ZERO, COLOR_SHAFT, 1.0)
	draw_line(-_direction * 2.0, Vector2.ZERO, COLOR_TIP, 1.0)
