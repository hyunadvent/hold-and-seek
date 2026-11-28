class_name SkillBar
extends ColorRect
## 하단 스킬바: 영웅 묶음(1~5개, 가운데 정렬). 자동 사용은 묶음마다 따로 켜고 끈다.

@onready var _groups: Array[HeroSkillGroup] = [
	$Row/Hero1, $Row/Hero2, $Row/Hero3, $Row/Hero4, $Row/Hero5
]


## 영웅 수만큼 묶음을 보이고 나머지는 숨긴다. 남은 묶음은 가운데로 모인다.
func setup(heroes: Array[HeroData], caster: SkillCaster, rules: HeroRules) -> void:
	for i: int in _groups.size():
		if i < heroes.size():
			_groups[i].setup(i, heroes[i], caster, rules)
			_groups[i].show()
		else:
			_groups[i].hide()
