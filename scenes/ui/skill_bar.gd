class_name SkillBar
extends Panel
## 하단 스킬바: 영웅 묶음(1~5개). 자동 사용은 묶음마다 따로 켜고 끈다.
## 묶음 줄(Row)은 위 6px, 아래 16px를 비워 두고, 그 자리에 묶음마다 체력 막대를 그린다 (HeroSkillGroup).
## 묶음 하나의 너비가 성벽 위 자리 간격과 같아서, 묶음이 각 영웅 바로 아래에 온다.

@onready var _row: HBoxContainer = $Row
@onready var _groups: Array[HeroSkillGroup] = [
	$Row/Hero1, $Row/Hero2, $Row/Hero3, $Row/Hero4, $Row/Hero5
]
## 영웅 묶음을 눌렀다 (조준 중이 아닐 때). hero_index는 영웅 번호.
signal hero_clicked(hero_index: int)
## 빈 자리 아래를 비워 두는 칸 (묶음 하나만큼의 너비).
var _spacers: Array[Control] = []


func _ready() -> void:
	for group: HeroSkillGroup in _groups:
		group.hero_clicked.connect(func(hero_index: int) -> void: hero_clicked.emit(hero_index))
		var spacer: Control = Control.new()
		spacer.custom_minimum_size = Vector2(group.custom_minimum_size.x, 0.0)
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.hide()
		_row.add_child(spacer)
		_row.move_child(spacer, group.get_index() + 1)
		_spacers.append(spacer)


## slots가 비어 있으면: 영웅 수만큼 묶음을 보이고 나머지는 숨긴다. 남은 묶음은 가운데로 모인다.
## slots가 있으면: i번째 영웅의 묶음을 성벽 위 자리 slots[i](0~4) 아래에 두고, 빈 자리 아래는 비워 둔다.
func setup(heroes: Array[HeroData], caster: SkillCaster, rules: HeroRules, slots: Array[int] = []) -> void:
	if slots.is_empty():
		for i: int in _groups.size():
			_spacers[i].hide()
			if i < heroes.size():
				_groups[i].setup(i, heroes[i], caster, rules)
				_groups[i].show()
			else:
				_groups[i].hide()
		return
	for slot: int in _groups.size():
		var hero_index: int = slots.find(slot)
		if hero_index >= 0 and hero_index < heroes.size():
			_groups[slot].setup(hero_index, heroes[hero_index], caster, rules)
			_groups[slot].show()
			_spacers[slot].hide()
		else:
			_groups[slot].hide()
			_spacers[slot].show()


## 전장에서 고른 영웅(hero_index, 없으면 -1)의 묶음을 표시한다.
func set_picked(hero_index: int) -> void:
	for group: HeroSkillGroup in _groups:
		group.picked = group.visible and group.get_hero_index() == hero_index and hero_index >= 0


## 오른쪽 끝 width px를 비워 둔다 (디펜스의 인스턴트 아이템 칸 자리). 영웅 묶음들은 그 절반만큼 왼쪽으로 간다.
func reserve_right(width: float) -> void:
	_row.offset_right = -width
