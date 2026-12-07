class_name TauntEffect
extends SkillEffect
## 도발: 쓰는 순간 사거리 안의 몬스터들이 방향을 바꿔 이 영웅에게 온다. 지속 시간은 없다.
## 사거리는 다른 원형 스킬과 달리 바닥 타원이 아니라 화면의 정원이다 (사용자 결정: 타원으로 바꾸기 전과 같은 범위). 고리 그림도 정원이다.
## 도발된 몬스터는 그 영웅이 쓰러질 때까지 그 영웅을 노린다.

## 사거리(단위).
@export var taunt_range: float = 0.0


func apply(context: SkillContext) -> void:
	var reach: float = Units.to_px(taunt_range)
	for monster: Monster in context.monsters:
		if context.origin.distance_to(monster.get_center()) <= reach + monster.get_radius():
			monster.taunt(context.caster_index)
	if vfx != null:
		# 루이 자리에서 퍼지는 붉은 함성 고리. 바깥 고리가 도발 사거리(reach)까지 닿는다 (vfx.blast_radius = 고리 끝).
		context.fx.add_vfx_at(context.origin, reach / vfx.blast_radius, vfx)
	else:
		context.fx.add_ring_flash(context.origin, reach, Color(1.0, 0.4, 0.3), false)
