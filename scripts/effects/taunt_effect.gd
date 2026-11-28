class_name TauntEffect
extends SkillEffect
## 도발: 쓰는 순간 사거리 안의 몬스터들이 방향을 바꿔 이 영웅에게 온다. 지속 시간은 없다.
## 도발된 몬스터는 그 영웅이 쓰러질 때까지 그 영웅을 노린다.

## 사거리(단위).
@export var taunt_range: float = 0.0


func apply(context: SkillContext) -> void:
	var reach: float = Units.to_px(taunt_range)
	for monster: Monster in context.monsters:
		if context.origin.distance_to(monster.get_center()) <= reach + monster.get_radius():
			monster.taunt(context.caster_index)
	context.fx.add_ring_flash(context.origin, reach, Color(1.0, 0.4, 0.3))
