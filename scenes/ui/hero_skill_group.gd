class_name HeroSkillGroup
extends HBoxContainer
## 스킬바의 영웅 한 명 묶음: 얼굴 자리 + 스킬 버튼 3개.
## 버튼에는 쓸 수 있으면 스킬 번호, 쿨타임 중이면 남은 초, 스킬이 없으면 "-"가 보인다.

const COLOR_AIMING: Color = Color(1.0, 0.9, 0.4)

var _hero_index: int = -1
var _caster: SkillCaster

@onready var _portrait_text: Label = $Portrait/Text
@onready var _buttons: Array[Button] = [$Skills/Slot1, $Skills/Slot2, $Skills/Slot3]


func setup(hero_index: int, hero: HeroData, caster: SkillCaster) -> void:
	_hero_index = hero_index
	_caster = caster
	_portrait_text.text = hero.short_name if hero.short_name != "" else hero.display_name
	tooltip_text = "%s Lv%d" % [hero.display_name, hero.level]
	for i: int in _buttons.size():
		var slot: SkillCaster.Slot = caster.get_slot(hero_index, i)
		if slot != null:
			_buttons[i].tooltip_text = slot.skill.display_name
		_buttons[i].pressed.connect(_on_button_pressed.bind(i))
	_refresh()


func _process(_delta: float) -> void:
	if _caster != null:
		_refresh()


func _refresh() -> void:
	for i: int in _buttons.size():
		var button: Button = _buttons[i]
		var slot: SkillCaster.Slot = _caster.get_slot(_hero_index, i)
		if slot == null:
			button.text = "-"
			button.disabled = true
			button.modulate = Color.WHITE
			continue
		var cooling: bool = slot.cooldown_left > 0.0
		button.text = str(ceili(slot.cooldown_left)) if cooling else str(i + 1)
		# 자동일 때와 쿨타임 중에는 누를 수 없다.
		button.disabled = _caster.auto_mode or cooling or not _caster.active
		button.modulate = COLOR_AIMING if _caster.is_aiming_slot(slot) else Color.WHITE


func _on_button_pressed(skill_index: int) -> void:
	_caster.request_aim(_hero_index, skill_index)
