class_name BuffEffect
extends SkillEffect
## 버프: 일정 시간 동안 기본 공격력과 영웅 액티브 스킬 공격력을 올린다.
## 닿는 대상은 스킬을 쓴 영웅(주인공)이 지금 있는 곳에 따라 달라진다 (매 순간 다시 판단한다).
## - 성벽 위: 모든 병사와 성벽 위 영웅. 성벽 아래에 내려간 영웅은 받지 않는다.
## - 성벽 아래: 성벽 아래에 있는 영웅만. 병사는 받지 않는다.
## 사다리를 오르내리는 영웅은 받지 않고, 주인공이 오르내리는 동안에는 아무도 받지 않는다.
## vfx = 쓰는 순간 스킬을 쓴 영웅에게 한 번 보이는 그림, hero_vfx = 버프가 닿는 동안 받는 영웅마다 붙어 있는 되풀이 그림.

@export var duration: float = 0.0
## 병사(화살)와 영웅 기본 공격의 공격력 증가 비율 (0.5 = 50%).
@export var attack_bonus: float = 0.0
## 영웅 액티브 스킬 공격력 증가 비율 (0.5 = 50%).
@export var skill_bonus: float = 0.0
## 버프를 받는 영웅마다 붙는 되풀이 그림 (발밑 기준, 영웅 키에 맞춘다).
@export var hero_vfx: SkillVfx


func apply(context: SkillContext) -> void:
	context.squad.add_buff(attack_bonus, skill_bonus, duration, context.caster_index, hero_vfx)
	if vfx != null:
		context.fx.add_vfx_on_hero(context.caster_index, vfx)
	else:
		context.fx.add_ring_flash(context.squad.get_body_rect(context.caster_index).get_center(),
				400.0, Color(1.0, 0.85, 0.3))
