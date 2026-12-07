class_name LineDamageEffect
extends SkillEffect
## 직선 피해: 영웅 자리에서 고른 방향으로 화면 끝까지, 너비 width 안의 몬스터 모두에게 피해를 준다.

## 화면 끝까지 닿도록 충분히 긴 길이(px).
const LENGTH_PX: float = 1000.0

## 너비(단위).
@export var width: float = 0.0
@export var damage: float = 0.0
@export var element: Element.Type = Element.Type.NONE
## 지나간 자리에 남는 띠의 색 (투명이면 띠가 없다). 너비는 피해 범위 너비, 앞끝은 vfx와 같은 속도로 나아간다.
@export var trail_color: Color = Color(0, 0, 0, 0)
## 맞은 몬스터마다 보이는 그림. 날아가는 그림(vfx)이 그 몬스터를 지나갈 때 나온다.
@export var hit_vfx: SkillVfx


func apply(context: SkillContext) -> void:
	var from: Vector2 = context.origin
	var to: Vector2 = from + context.direction * LENGTH_PX
	var half: float = get_line_width_px() * 0.5
	var speed: float = maxf(vfx.travel_speed, 1.0) if vfx != null else INF
	for monster: Monster in context.monsters.duplicate():
		var center: Vector2 = monster.get_center()
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(center, from, to)
		if closest.distance_to(center) <= half + monster.get_radius():
			var top: Vector2 = monster.get_center() - Vector2(0.0, monster.get_radius())
			if hit_vfx != null:
				# 맞은 자리는 피해를 주기 전에 잰다 (죽으면 사라진다).
				# 날아가는 그림은 꼬리 길이만큼 앞에서 시작하므로 (SkillCaster.add_vfx_travel) 그만큼 먼저 닿는다.
				var ahead: float = SkillCaster.travel_tail_px(vfx) if vfx != null else 0.0
				context.fx.add_vfx_at(center, hit_vfx.hero_scale, hit_vfx, 0.0, maxf(from.distance_to(closest) - ahead, 0.0) / speed)
			context.fx.add_damage_number(top, monster.take_damage((damage + context.damage_bonus) * context.damage_multiplier, element, false))
	if vfx != null:
		# 영웅 자리에서 그 방향으로 날아가는 그림 (피해는 쏘는 순간 들어간다).
		context.fx.add_vfx_travel(from, to, vfx)
		if trail_color.a > 0.0:
			context.fx.add_trail(from, context.direction, LENGTH_PX, get_line_width_px(), speed, trail_color)
	else:
		context.fx.add_line_flash(from, to, maxf(get_line_width_px(), 1.0), Element.COLORS[element])


func get_line_width_px() -> float:
	return Units.to_px(width)
