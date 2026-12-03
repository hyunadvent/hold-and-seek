class_name LineDamageEffect
extends SkillEffect
## 직선 피해: 영웅 자리에서 고른 방향으로 화면 끝까지, 너비 width 안의 몬스터 모두에게 피해를 준다.

## 화면 끝까지 닿도록 충분히 긴 길이(px).
const LENGTH_PX: float = 1000.0

## 너비(단위).
@export var width: float = 0.0
@export var damage: float = 0.0
@export var element: Element.Type = Element.Type.NONE


func apply(context: SkillContext) -> void:
	var from: Vector2 = context.origin
	var to: Vector2 = from + context.direction * LENGTH_PX
	var half: float = get_line_width_px() * 0.5
	for monster: Monster in context.monsters.duplicate():
		var center: Vector2 = monster.get_center()
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(center, from, to)
		if closest.distance_to(center) <= half + monster.get_radius():
			var top: Vector2 = monster.get_center() - Vector2(0.0, monster.get_radius())
			context.fx.add_damage_number(top, monster.take_damage((damage + context.damage_bonus) * context.damage_multiplier, element, false))
	if vfx != null:
		# 영웅 자리에서 그 방향으로 날아가는 그림 (피해는 쏘는 순간 들어간다).
		context.fx.add_vfx_travel(from, to, vfx)
	else:
		context.fx.add_line_flash(from, to, maxf(get_line_width_px(), 1.0), Element.COLORS[element])


func get_line_width_px() -> float:
	return Units.to_px(width)
