class_name SkillBar
extends ColorRect
## 하단 스킬바: 영웅 묶음(1~5개, 가운데 정렬) + 자동/수동 전환 버튼.

@onready var _groups: Array[HeroSkillGroup] = [
	$Row/Hero1, $Row/Hero2, $Row/Hero3, $Row/Hero4, $Row/Hero5
]
@onready var _mode_button: Button = $ModeToggle

var _caster: SkillCaster


## 영웅 수만큼 묶음을 보이고 나머지는 숨긴다. 남은 묶음은 가운데로 모인다.
func setup(heroes: Array[HeroData], caster: SkillCaster) -> void:
	_caster = caster
	for i: int in _groups.size():
		if i < heroes.size():
			_groups[i].setup(i, heroes[i], caster)
			_groups[i].show()
		else:
			_groups[i].hide()
	_mode_button.pressed.connect(func() -> void: _caster.set_auto_mode(not _caster.auto_mode))
	_caster.state_changed.connect(_refresh_mode)
	_refresh_mode()


func _refresh_mode() -> void:
	_mode_button.text = "스킬: 자동" if _caster.auto_mode else "스킬: 수동"
