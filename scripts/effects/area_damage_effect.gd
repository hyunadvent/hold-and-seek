class_name AreaDamageEffect
extends SkillEffect
## 범위 피해: 조준한 곳을 중심으로 한 바닥의 원(지름 diameter) 안에 발이 든 몬스터 모두에게 피해를 준다.
## 비스듬히 내려다보는 화면이라 바닥의 원은 세로가 납작한 타원이다 (SkillCaster.ground_squash). 판정과 그림이 같은 타원이다.
## 큰 스킬(메테오 스크롤)은 아래 연출을 더 켤 수 있다: 화면 번쩍임, 충격파 고리, 화면 흔들림, 둘레의 작은 폭발들.

## 범위(지름, 단위).
@export var diameter: float = 0.0
@export var damage: float = 0.0
@export var element: Element.Type = Element.Type.NONE

@export_group("큰 연출")
## 화면 전체 번쩍임 색 (알파 0이면 없음).
@export var screen_flash_color: Color = Color(0, 0, 0, 0)
## 충격파 고리 색 (알파 0이면 없음). 범위보다 ring_scale배 크게 퍼진다.
@export var ring_color: Color = Color(0, 0, 0, 0)
@export var ring_scale: float = 1.25
## 전장 흔들림 (디펜스에서만, px와 초). 0이면 없음.
@export var shake_px: int = 0
@export var shake_time: float = 0.0
## 떨어진 자리에 그을린 자국을 남긴다 (디펜스에서만, 범위만큼).
@export var scorch: bool = false
## 둘레의 작은 폭발: 범위 안 여기저기에 extra_count개를 extra_delay초 안에 차례로 터뜨린다.
@export var extra_vfx: SkillVfx
@export var extra_count: int = 0
## 작은 폭발 하나의 반지름 = 범위 반지름 x 이 값.
@export var extra_size: float = 0.35
@export var extra_delay: float = 0.4
## 맞는 순간: 그림은 바로 시작하고, 피해와 큰 연출은 이만큼(초) 뒤에 들어간다
## (운석 그림이 땅에 닿는 순간에 맞춘다. 피해 숫자가 운석보다 먼저 뜨지 않게).
@export var impact_delay: float = 0.0


func apply(context: SkillContext) -> void:
	var radius: float = get_aim_radius_px()
	if vfx != null:
		context.fx.add_vfx(context.point, radius, vfx)
	else:
		context.fx.add_circle_flash(context.point, radius, Element.COLORS[element])
	if impact_delay > 0.0:
		context.fx.get_tree().create_timer(impact_delay, false).timeout.connect(_impact.bind(context, radius))
	else:
		_impact(context, radius)


func _impact(context: SkillContext, radius: float) -> void:
	if not is_instance_valid(context.fx):
		return
	for monster: Monster in context.monsters.duplicate():
		if not is_instance_valid(monster):
			continue
		if Units.ground_distance(context.point, monster.position, context.fx.ground_squash) <= radius + monster.get_radius():
			var top: Vector2 = monster.get_center() - Vector2(0.0, monster.get_radius())
			context.fx.add_damage_number(top, monster.take_damage((damage + context.damage_bonus) * context.damage_multiplier, element, false))
	_add_big_fx(context, radius)


func _add_big_fx(context: SkillContext, radius: float) -> void:
	if screen_flash_color.a > 0.0:
		context.fx.add_screen_flash(screen_flash_color)
	if ring_color.a > 0.0:
		context.fx.add_ring_flash(context.point, radius * ring_scale, ring_color)
	if scorch and context.field != null and context.field.has_method("add_scorch"):
		context.field.add_scorch(context.point, radius, context.fx.get_effect_squash())
	if shake_px > 0 and context.field != null and context.field.has_method("shake_screen"):
		context.field.shake_screen(shake_px, shake_time)
	if extra_vfx != null:
		for i: int in extra_count:
			# 둘레 쪽에 고르게 흩어 놓는다 (각도는 고르게, 거리는 반지름의 45~85%).
			var angle: float = TAU * (float(i) + randf() * 0.6) / float(extra_count)
			var offset: Vector2 = Vector2.from_angle(angle) * radius * randf_range(0.45, 0.85) * Vector2(1.0, context.fx.get_effect_squash())
			var size: float = radius * extra_size / extra_vfx.blast_radius
			context.fx.add_ground_vfx_at(context.point + offset, size, extra_vfx,
					extra_delay * float(i + 1) / float(extra_count))


func get_aim_radius_px() -> float:
	return Units.to_px(diameter) * 0.5
