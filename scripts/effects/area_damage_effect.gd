class_name AreaDamageEffect
extends SkillEffect
## 범위 피해: 조준한 곳을 중심으로 한 원(지름 diameter) 안의 몬스터 모두에게 피해를 준다.

## 범위(지름, 단위).
@export var diameter: float = 0.0
@export var damage: float = 0.0
@export var element: Element.Type = Element.Type.NONE


func apply(context: SkillContext) -> void:
	var radius: float = get_aim_radius_px()
	for monster: Monster in context.monsters.duplicate():
		if context.point.distance_to(monster.get_center()) <= radius + monster.get_radius():
			var top: Vector2 = monster.get_center() - Vector2(0.0, monster.get_radius())
			context.fx.add_damage_number(top, monster.take_damage((damage + context.damage_bonus) * context.damage_multiplier, element, false))
	if vfx != null:
		context.fx.add_vfx(context.point, radius, vfx)
	else:
		context.fx.add_circle_flash(context.point, radius, Element.COLORS[element])


func get_aim_radius_px() -> float:
	return Units.to_px(diameter) * 0.5
