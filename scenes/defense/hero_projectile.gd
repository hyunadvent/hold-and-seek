class_name HeroProjectile
extends Node2D
## 영웅 기본 공격의 투사체. 목표 몬스터를 따라가 맞힌다.
## 광역이면 맞은 곳 둘레(반지름 splash_radius)의 몬스터도 함께 맞는다.
## 이펙트 그림(BasicAttackData.vfx)이 있으면 도형 대신 그 그림을 날아가는 쪽으로 돌려 그린다.
## 곧은 광선(BasicAttackData.beam)이면 날아가지 않고 바로 맞히고, 맞은 곳까지 광선을 잠깐 그린다.

enum Style { ARROW, ORB }

const ARROW_LENGTH: float = 9.0
const COLOR_ARROW: Color = Color("ffe08a")
const COLOR_ORB: Color = Color("8fe3ff")
## 광선이 보이는 시간(초). 그동안 가늘어지며 흐려진다.
const BEAM_TIME: float = 0.18

var _target: Monster
var _damage: float = 0.0
var _element: Element.Type = Element.Type.NONE
var _speed: float = 0.0
var _splash_radius: float = 0.0
var _monsters: Array[Monster] = []
var _style: Style = Style.ARROW
var _direction: Vector2 = Vector2.UP
var _sprite: VfxSprite
var _beam: bool = false
var _beam_color: Color = Color.RED
## 광선이 닿은 곳 (이 노드 기준)과 남은 시간.
var _beam_end: Vector2 = Vector2.ZERO
var _beam_left: float = 0.0


## position을 먼저 정한 뒤 부른다 (그림을 처음부터 목표 쪽으로 돌린다).
func setup(target: Monster, damage: float, attack: BasicAttackData, monsters: Array[Monster]) -> void:
	_target = target
	_damage = damage
	_element = attack.element
	_speed = Units.to_px(attack.projectile_speed)
	_splash_radius = Units.to_px(attack.area) * 0.5
	_monsters = monsters
	_style = Style.ORB if _splash_radius > 0.0 else Style.ARROW
	var goal: Vector2 = target.get_center()
	_direction = position.direction_to(goal)
	if attack.beam:
		_beam = true
		_beam_color = attack.beam_color
		_beam_end = goal - position
		_beam_left = BEAM_TIME
		_hit(goal)
		return
	if _splash_radius <= 0.0:
		# 한 마리만 맞히는 공격은 다른 공격이 같은 몬스터에 몰리지 않게 미리 잡아 둔다.
		_target.reserve_damage(damage)
	if attack.vfx != null:
		# 그림의 pivot(화살촉, 구슬 가운데)이 투사체 자리에 온다. 크기는 vfx.hero_scale배, 맞을 때까지 되풀이한다.
		_sprite = VfxSprite.new()
		_sprite.setup(attack.vfx, Vector2.ZERO, attack.vfx.hero_scale, _direction.angle())
		_sprite.set_end_time(INF)
		add_child(_sprite)


func _process(delta: float) -> void:
	if _beam:
		_beam_left -= delta
		if _beam_left <= 0.0:
			queue_free()
		else:
			queue_redraw()
		return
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
	if _sprite != null:
		_sprite.rotation = _direction.angle()
	else:
		queue_redraw()


func _hit(point: Vector2) -> void:
	if _splash_radius <= 0.0:
		# 광선은 미리 잡아 두지 않고 바로 맞힌다.
		_target.take_damage(_damage, _element, not _beam)
		return
	for monster: Monster in _monsters.duplicate():
		if point.distance_to(monster.get_center()) <= _splash_radius + monster.get_radius():
			monster.take_damage(_damage, _element, false)


func _draw() -> void:
	if _beam:
		_draw_beam()
		return
	if _sprite != null:
		return
	if _style == Style.ORB:
		draw_circle(Vector2.ZERO, 2.0, COLOR_ORB)
	else:
		draw_line(-_direction * ARROW_LENGTH, Vector2.ZERO, COLOR_ARROW, 1.0)


## 바깥은 어두운 붉은 빛, 그 안은 광선 색, 가운데는 거의 흰 심. 처음 한순간이 가장 굵고 밝다.
func _draw_beam() -> void:
	var k: float = _beam_left / BEAM_TIME
	var glow: Color = _beam_color.darkened(0.3)
	glow.a = 0.45 * k
	var body: Color = _beam_color
	body.a = minf(1.0, 0.4 + k)
	var core: Color = _beam_color.lerp(Color.WHITE, 0.75)
	core.a = k
	var width: float = 1.0 + roundf(2.0 * k)
	draw_line(Vector2.ZERO, _beam_end, glow, width + 2.0)
	draw_line(Vector2.ZERO, _beam_end, body, width)
	if k > 0.4:
		draw_line(Vector2.ZERO, _beam_end, core, 1.0)
	# 깃발 끝과 맞은 곳의 작은 빛.
	draw_circle(Vector2.ZERO, 1.0 + 1.5 * k, body)
	draw_circle(_beam_end, 1.0 + 2.0 * k, body)
	draw_circle(_beam_end, 1.0 * k, core)
