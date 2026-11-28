class_name BuffEffect
extends SkillEffect
## 버프: 일정 시간 동안 병사와 영웅의 기본 공격력, 영웅 액티브 스킬 공격력을 올린다.
## 거리 제한 없이 화면 전체에 걸린다.

@export var duration: float = 0.0
## 병사(화살)와 영웅 기본 공격의 공격력 증가 비율 (0.5 = 50%).
@export var attack_bonus: float = 0.0
## 영웅 액티브 스킬 공격력 증가 비율 (0.5 = 50%).
@export var skill_bonus: float = 0.0


func apply(context: SkillContext) -> void:
	context.squad.add_buff(attack_bonus, skill_bonus, duration)
	context.fx.add_screen_flash(Color(1.0, 0.85, 0.3))
