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
	if vfx != null:
		# 루이 발밑에서 퍼지는 충격파. 크기는 그림의 기본 크기(vfx.hero_scale)로 둔다 (사거리는 화면보다 넓을 수 있다).
		context.fx.add_vfx_on_hero(context.caster_index, vfx)
	else:
		context.fx.add_ring_flash(context.origin, reach, Color(1.0, 0.4, 0.3))
