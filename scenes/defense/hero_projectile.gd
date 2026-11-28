class_name HeroProjectile
extends Node2D
## 영웅 기본 공격의 투사체. 목표 몬스터를 따라가 맞힌다.
## 광역이면 맞은 곳 둘레(반지름 splash_radius)의 몬스터도 함께 맞는다.

enum Style { ARROW, ORB }

const ARROW_LENGTH: float = 9.0
const COLOR_ARROW: Color = Color("ffe08a")
const COLOR_ORB: Color = Color("8fe3ff")

var _target: Monster
var _damage: float = 0.0
var _element: Element.Type = Element.Type.NONE
var _speed: float = 0.0
var _splash_radius: float = 0.0
var _monsters: Array[Monster] = []
var _style: Style = Style.ARROW
var _direction: Vector2 = Vector2.UP


func setup(target: Monster, damage: float, element: Element.Type, speed_px: float,
		splash_radius_px: float, monsters: Array[Monster]) -> void:
	_target = target
	_damage = damage
	_element = element
	_speed = speed_px
	_splash_radius = splash_radius_px
	_monsters = monsters
	_style = Style.ORB if splash_radius_px > 0.0 else Style.ARROW
	if _splash_radius <= 0.0:
		# 한 마리만 맞히는 공격은 다른 공격이 같은 몬스터에 몰리지 않게 미리 잡아 둔다.
		_target.reserve_damage(damage)


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		queue_free()
		return
	var goal: Vector2 = _target.get_center()
	var step: float = _speed * delta
	if position.distance_to(goal) <= step:
		_hit(goal)
		queue_free()
		return
	_direction = position.direction_to(goal)
	position += _direction * step
	queue_redraw()


func _hit(point: Vector2) -> void:
	if _splash_radius <= 0.0:
		_target.take_damage(_damage, _element, true)
		return
	for monster: Monster in _monsters.duplicate():
		if point.distance_to(monster.get_center()) <= _splash_radius + monster.get_radius():
			monster.take_damage(_damage, _element, false)


func _draw() -> void:
	if _style == Style.ORB:
		draw_circle(Vector2.ZERO, 2.0, COLOR_ORB)
	else:
		draw_line(-_direction * ARROW_LENGTH, Vector2.ZERO, COLOR_ARROW, 1.0)
