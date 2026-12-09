class_name BossLaser
extends Node2D
## 보스 레이저 한 줄기: 경고선을 보인 뒤 영웅에게 피해를 주고 잠깐 굵게 번쩍인다.
## 경고 중에는 보스와 영웅을 따라 움직인다. 보스가 먼저 죽으면 사라진다.

const COLOR_WARNING: Color = Color(1.0, 0.25, 0.3, 0.55)
const COLOR_FIRE: Color = Color(1.0, 0.45, 0.4)
const FIRE_TIME: float = 0.25

var _source: Node2D
var _hero: int = -1
var _damage: float = 0.0
var _warning_left: float = 0.0
var _fire_left: float = 0.0
var _squad: HeroSquad
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO


func setup(source: Node2D, hero_index: int, damage: float, warning_time: float, squad: HeroSquad) -> void:
	_source = source
	_hero = hero_index
	_damage = damage
	_warning_left = warning_time
	_squad = squad


func _process(delta: float) -> void:
	if _fire_left > 0.0:
		_fire_left -= delta
		if _fire_left <= 0.0:
			queue_free()
		queue_redraw()
		return
	if not is_instance_valid(_source) or not _squad.is_alive(_hero):
		queue_free()
		return
	_from = (_source as Monster).get_center() if _source is Monster else _source.global_position
	_to = _squad.get_body_rect(_hero).get_center()
	_warning_left -= delta
	if _warning_left <= 0.0:
		if not _squad.is_climbing(_hero):
			_squad.damage_hero(_hero, _damage, true)
		_fire_left = FIRE_TIME
		# 레이저 빛 [임시]: 맞은 영웅 자리와 줄기 가운데가 붉게 번쩍인다.
		var lights: BattleLighting = BattleLighting.of(self)
		if lights != null:
			lights.flash(to_global(_to), COLOR_FIRE, 1.1, 40.0, 0.1)
			lights.flash(to_global((_from + _to) * 0.5), COLOR_FIRE, 0.6, 56.0, 0.1)
	queue_redraw()


func _draw() -> void:
	if _fire_left > 0.0:
		var alpha: float = _fire_left / FIRE_TIME
		draw_line(_from, _to, Color(COLOR_FIRE, alpha), 3.0)
		draw_line(_from, _to, Color(1.0, 1.0, 1.0, alpha), 1.0)
	else:
		draw_dashed_line(_from, _to, COLOR_WARNING, 1.0, 4.0)
