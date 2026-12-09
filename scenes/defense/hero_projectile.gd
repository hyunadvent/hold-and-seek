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
## 광선이 보이는 시간(초). 처음 두 화면은 희게 굵고, 그다음 가늘어지며 꼬리가 맞은 곳 쪽으로 빨려 들어간다.
## [임시] 아래 광선 연출 수치는 모두 내가 정했다.
const BEAM_TIME: float = 0.2
## 맞은 곳의 불똥·고리까지 다 끝나는 시간(초).
const BEAM_FX_TIME: float = 0.34
## 처음 희게 번쩍이는 시간(초).
const BEAM_FLASH: float = 0.05
## 광선을 이 길이(px) 마디로 끊어 그린다 (마디마다 굵기가 출렁인다).
const BEAM_STEP: float = 2.0
## 맞은 곳에서 튀는 불똥 수.
const BEAM_SPARKS: int = 6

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
## 광선이 나간 뒤 지난 시간과 불똥들: [방향, 속도, 길이].
var _beam_age: float = 0.0
## 광선이 나가기까지 남은 시간 (BasicAttackData.beam_delay).
var _beam_wait: float = 0.0
var _sparks: Array[Array] = []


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
		_beam_left = BEAM_FX_TIME
		_beam_wait = attack.beam_delay
		# 불똥은 대부분 광선이 온 쪽 반대(맞은 쪽 뒤와 옆)로 튄다.
		for i: int in BEAM_SPARKS:
			var angle: float = _direction.angle() + randf_range(-1.4, 1.4) + (PI if i % 3 == 2 else 0.0)
			_sparks.append([Vector2.from_angle(angle), randf_range(70.0, 150.0), randf_range(2.0, 4.0)])
		if _beam_wait <= 0.0:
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
		if _beam_wait > 0.0:
			# 깃발을 휘두르는 칸까지 기다렸다가 그때 몬스터가 있는 곳으로 쏜다.
			_beam_wait -= delta
			if _beam_wait > 0.0:
				return
			if not is_instance_valid(_target) or _target.is_dying():
				queue_free()
				return
			var goal: Vector2 = _target.get_center()
			_beam_end = goal - position
			_direction = position.direction_to(goal)
			_hit(goal)
		_beam_left -= delta
		_beam_age += delta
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
	if _beam:
		# 깃발 광선 빛 [임시]: 맞은 곳과 깃발 끝이 광선 색으로 잠깐 번쩍인다 (자주 나오므로 작고 약하게).
		var lights: BattleLighting = BattleLighting.of(self)
		if lights != null:
			lights.flash(get_parent().to_global(point), _beam_color, 0.6, 24.0, 0.07)
			lights.flash(global_position, _beam_color, 0.35, 14.0, 0.07)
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


## 군기의 광선 (사용자 요청: 더 멋지게). 색 단계는 어두운 테두리 → 광선 색 → 분홍빛 흰 심.
##  - 쏘는 순간 두 화면은 흰빛으로 굵게 번쩍이고, 깃발 끝에 십자 빛이 튄다.
##  - 굵기가 마디마다 출렁이며 그 물결이 맞은 곳 쪽으로 흘러간다.
##  - 뒤 절반 동안 꼬리가 맞은 곳 쪽으로 빨려 들어가며 가늘어진다 (쏘아 보낸 느낌).
##  - 맞은 곳: 흰 번쩍임, 퍼지는 고리, 흩어지는 불똥.
func _draw_beam() -> void:
	if _beam_wait > 0.0:
		return
	var age: float = _beam_age
	var dark: Color = _beam_color.darkened(0.55)
	var core: Color = _beam_color.lerp(Color.WHITE, 0.8)
	var length: float = _beam_end.length()
	if age < BEAM_TIME and length > 0.5:
		var u: float = age / BEAM_TIME
		var flash: bool = age < BEAM_FLASH
		var tail: float = length * ease(clampf((u - 0.4) / 0.6, 0.0, 1.0), 2.0)
		var width: float = 5.0 if flash else roundf(lerpf(4.0, 1.0, u * u))
		var dir: Vector2 = _beam_end / length
		var d: float = tail
		while d < length:
			var next: float = minf(d + BEAM_STEP, length)
			var wave: float = sin(d * 0.3 - age * 70.0)
			var w: float = width + (1.0 if wave > 0.6 and not flash else 0.0)
			var a: Vector2 = (dir * d).round()
			var b: Vector2 = (dir * next).round()
			draw_line(a, b, Color(dark, 0.7), w + 2.0)
			draw_line(a, b, core if flash else _beam_color, w)
			if w >= 2.0:
				draw_line(a, b, Color.WHITE if flash else core, maxf(w - 2.0, 1.0))
			d = next
		# 깃발 끝의 십자 빛 (꼬리가 떠나기 전까지).
		if tail < 1.0:
			var arm: float = roundf(5.0 * (1.0 - u * 2.0)) if u < 0.5 else 0.0
			if arm >= 1.0:
				draw_rect(Rect2(-arm, -0.5, arm * 2.0 + 1.0, 1.0), Color(core, 0.9))
				draw_rect(Rect2(-0.5, -arm, 1.0, arm * 2.0 + 1.0), Color(core, 0.9))
			draw_rect(Rect2(-1.5, -1.5, 3.0, 3.0), Color.WHITE if flash else _beam_color)
	# 맞은 곳: 처음 두 화면 흰 번쩍임과 십자 빛, 두 겹 고리가 퍼지고, 불똥(2px 점과 꼬리)이 흩어진다.
	var end: Vector2 = _beam_end.round()
	var k: float = clampf(age / BEAM_FX_TIME, 0.0, 1.0)
	if age < 0.07:
		var f: float = 1.0 - age / 0.07
		draw_circle(end, 3.0 + 4.0 * f, Color(_beam_color, 0.9))
		draw_circle(end, 2.0 + 3.0 * f, Color.WHITE)
		var arm: float = roundf(4.0 + 6.0 * f)
		draw_rect(Rect2(end.x - arm, end.y - 0.5, arm * 2.0 + 1.0, 1.0), Color.WHITE)
		draw_rect(Rect2(end.x - 0.5, end.y - arm, 1.0, arm * 2.0 + 1.0), Color.WHITE)
	if age < 0.24:
		var r: float = minf(age / 0.24, 1.0)
		var ring: float = 3.0 + 12.0 * ease(r, 0.4)
		draw_arc(end, ring + 1.0, 0.0, TAU, 20, Color(dark, 0.8 * (1.0 - r)), 1.0)
		draw_arc(end, ring, 0.0, TAU, 20, Color(_beam_color, 1.0 - r * 0.7), 2.0 if r < 0.5 else 1.0)
		draw_arc(end, ring - 1.0, 0.0, TAU, 20, Color(core, 1.0 - r), 1.0)
	for spark: Array in _sparks:
		# 늦게는 깜빡이며 사라진다.
		if k > 0.6 and int(age * 30.0) % 2 == 0:
			continue
		var v: Vector2 = spark[0]
		var travel: float = float(spark[1]) * age * (1.0 - 0.5 * k)
		var p: Vector2 = (end + v * travel).round()
		var color: Color = Color.WHITE if k < 0.25 else (core if k < 0.55 else _beam_color)
		draw_line(p, (p - v * float(spark[2]) * (1.0 - k)).round(), Color(_beam_color, 0.9), 1.0)
		var size: float = 2.0 if k < 0.5 else 1.0
		draw_rect(Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), color)
