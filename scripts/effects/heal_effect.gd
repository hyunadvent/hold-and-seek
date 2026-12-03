class_name HealEffect
extends SkillEffect
## 치유: 영웅의 체력을 회복한다. 최대 체력을 넘지 않는다.

## 누구를 치유하는지.
## - SELECTED: 스킬을 쓸 때 고른 영웅
## - OTHERS: 고른 영웅을 뺀 나머지 영웅 모두 (스킬을 쓴 영웅 포함)
## - SELF: 스킬을 쓴 영웅
enum Target { SELECTED, OTHERS, SELF }

@export var amount: float = 0.0
@export var target: Target = Target.SELECTED


func apply(context: SkillContext) -> void:
	match target:
		Target.SELECTED:
			if context.target_hero >= 0:
				_heal(context, context.target_hero)
		Target.OTHERS:
			for i: int in context.squad.count():
				if i != context.target_hero:
					_heal(context, i)
		Target.SELF:
			_heal(context, context.caster_index)


func _heal(context: SkillContext, hero_index: int) -> void:
	if not context.squad.is_alive(hero_index):
		return
	context.squad.heal(hero_index, amount)
	if vfx != null:
		context.fx.add_vfx_on_hero(hero_index, vfx)
