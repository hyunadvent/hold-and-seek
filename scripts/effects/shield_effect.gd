class_name ShieldEffect
extends SkillEffect
## 보호막: 스킬을 쓴 영웅의 체력이 일정 시간 동안 amount만큼 늘어난다.
## 늘어난 체력이 먼저 깎이고, 시간이 지나면 남은 만큼 사라진다.

@export var amount: float = 0.0
@export var duration: float = 0.0


func apply(context: SkillContext) -> void:
	context.squad.add_shield(context.caster_index, amount, duration)
	if vfx != null:
		context.fx.add_vfx_on_hero(context.caster_index, vfx)
