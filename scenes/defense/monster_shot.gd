class_name MonsterShot
extends Node2D
## 원거리 몬스터의 투사체. 영웅을 노리면 그 영웅을 따라가고, 아니면 성벽의 한 점으로 날아간다.
## 쏜 몬스터가 죽어도 그대로 날아가서 맞는다. 사다리를 오르내리는 영웅은 맞지 않는다.

const COLOR_SHOT: Color = Color("ff9a5a")
const TRAIL: float = 4.0

var _hero: int = -1
var _point: Vector2 = Vector2.ZERO
var _damage: int = 0
var _speed: float = 0.0
var _squad: HeroSquad
var _wall_hit: Callable
var _direction: Vector2 = Vector2.DOWN


## hero가 -1이면 성벽의 point로 날아가 wall_hit(damage)를 부른다.
func setup(hero: int, point: Vector2, damage: int, speed_px: float, squad: HeroSquad, wall_hit: Callable) -> void:
	_hero = hero
	_point = point
	_damage = damage
	_speed = speed_px
	_squad = squad
	_wall_hit = wall_hit


func _process(delta: float) -> void:
	var goal: Vector2 = _point
	if _hero >= 0:
		if not _squad.is_alive(_hero) or _squad.is_climbing(_hero):
			queue_free()
			return
		goal = _squad.get_body_rect(_hero).get_center()
	var step: float = _speed * delta
	if position.distance_to(goal) <= step:
		if _hero >= 0:
			_squad.damage_hero(_hero, _damage)
		elif _wall_hit.is_valid():
			_wall_hit.call(_damage)
		queue_free()
		return
	_direction = position.direction_to(goal)
	position += _direction * step
	queue_redraw()


func _draw() -> void:
	draw_line(-_direction * TRAIL, Vector2.ZERO, Color(COLOR_SHOT, 0.5), 1.0)
	draw_circle(Vector2.ZERO, 1.5, COLOR_SHOT)
