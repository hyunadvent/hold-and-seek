class_name EquipmentScreen
extends Control
## 장비 화면 (탐색 중에 연다). 영웅마다 장비 칸 5개(왼손, 오른손, 갑옷, 반지, 목걸이)가 있다.
##  - 위쪽 영웅 이름을 눌러 영웅을 고른다.
##  - 장비 칸을 눌러 고르면, 오른쪽 가방 목록에 그 칸에 낄 수 있는 아이템만 보인다. 아이템을 누르면 낀다.
##  - 고른 칸에 장비가 있으면 "빼기"로 가방에 돌려놓는다.
##  - 양손 무기는 왼손과 오른손을 모두 차지한다. 한손 무기를 끼면 들고 있던 양손 무기는 가방으로 돌아간다.
## 닫기: "닫기" 버튼, Esc, I.

signal closed

const COLOR_BACK: Color = Color(0.06, 0.07, 0.1, 0.94)
const COLOR_SELECTED: Color = Color(1.0, 0.9, 0.35)
const FONT: int = 9

var _hero_index: int = 0
var _slot: int = -1
var _hero_row: HBoxContainer
var _slot_buttons: Array[Button] = []
var _stats: Label
var _bag_title: Label
var _bag_list: VBoxContainer
var _info: Label
var _unequip: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back: ColorRect = ColorRect.new()
	back.color = COLOR_BACK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)

	var title: Label = _label("장비", 14)
	title.position = Vector2(16, 10)
	add_child(title)
	var close: Button = _button("닫기 (I)")
	close.position = Vector2(560, 10)
	close.size = Vector2(64, 20)
	close.pressed.connect(close_screen)
	add_child(close)

	_hero_row = HBoxContainer.new()
	_hero_row.position = Vector2(16, 36)
	_hero_row.add_theme_constant_override("separation", 4)
	add_child(_hero_row)

	# 왼쪽: 장비 칸 5개와 수치.
	var slots: VBoxContainer = VBoxContainer.new()
	slots.position = Vector2(16, 66)
	slots.custom_minimum_size = Vector2(290, 0)
	slots.add_theme_constant_override("separation", 4)
	add_child(slots)
	for i: int in EquipSlot.COUNT:
		var button: Button = _button("")
		button.custom_minimum_size = Vector2(290, 24)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_select_slot.bind(i))
		slots.add_child(button)
		_slot_buttons.append(button)
	_unequip = _button("빼기")
	_unequip.custom_minimum_size = Vector2(80, 22)
	_unequip.pressed.connect(_on_unequip)
	slots.add_child(_unequip)
	_stats = _label("", FONT)
	_stats.position = Vector2(16, 250)
	_stats.size = Vector2(290, 60)
	add_child(_stats)

	# 오른쪽: 가방.
	_bag_title = _label("", 10)
	_bag_title.position = Vector2(324, 40)
	add_child(_bag_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.position = Vector2(324, 60)
	scroll.size = Vector2(300, 220)
	add_child(scroll)
	_bag_list = VBoxContainer.new()
	_bag_list.custom_minimum_size = Vector2(290, 0)
	_bag_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_bag_list)
	_info = _label("", FONT)
	_info.position = Vector2(324, 290)
	_info.size = Vector2(300, 60)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_info)
	hide()


func open() -> void:
	_hero_index = clampi(_hero_index, 0, maxi(GameState.run.party.size() - 1, 0))
	_slot = -1
	show()
	_refresh()


func close_screen() -> void:
	hide()
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and (key.keycode == KEY_ESCAPE or key.keycode == KEY_I):
		get_viewport().set_input_as_handled()
		close_screen()


func get_hero() -> HeroData:
	var party: Array[HeroData] = GameState.run.party
	return party[_hero_index] if _hero_index < party.size() else null


func _select_hero(index: int) -> void:
	_hero_index = index
	_slot = -1
	_refresh()


func _select_slot(slot: int) -> void:
	_slot = -1 if _slot == slot else slot
	_refresh()


## 가방의 아이템을 고른 칸에 낀다 (테스트에서도 부른다).
func equip_item(item: ItemData) -> void:
	if _slot < 0 or get_hero() == null:
		return
	GameState.equip(get_hero(), _slot, item)
	_refresh()


func _on_unequip() -> void:
	if _slot < 0 or get_hero() == null:
		return
	GameState.unequip(get_hero(), _slot)
	_refresh()


func _refresh() -> void:
	for child: Node in _hero_row.get_children():
		child.queue_free()
	var party: Array[HeroData] = GameState.run.party
	for i: int in party.size():
		var tab: Button = _button(party[i].display_name)
		tab.custom_minimum_size = Vector2(64, 22)
		if i == _hero_index:
			tab.add_theme_color_override("font_color", COLOR_SELECTED)
		tab.pressed.connect(_select_hero.bind(i))
		_hero_row.add_child(tab)
	var hero: HeroData = get_hero()
	if hero == null:
		return
	var equipment: Array = GameState.get_equipment(hero)
	for i: int in EquipSlot.COUNT:
		var item: ItemData = equipment[i]
		var text: String = "%s:  %s" % [EquipSlot.NAMES[i], "(비어 있음)" if item == null else item.display_name]
		if item != null and item.kind == ItemData.Kind.TWO_HAND:
			text += "  (양손)"
		var button: Button = _slot_buttons[i]
		button.text = text
		if i == _slot:
			button.add_theme_color_override("font_color", COLOR_SELECTED)
		else:
			button.remove_theme_color_override("font_color")
	_unequip.disabled = _slot < 0 or equipment[_slot] == null
	_refresh_stats(hero)
	_refresh_bag(equipment)


func _refresh_stats(hero: HeroData) -> void:
	var stats: Dictionary = GameState.get_item_stats(hero)
	var max_hp: float = hero.max_hp + float(stats["max_hp"])
	var hp: float = max_hp * GameState.get_hero_hp_rate(hero)
	var lines: PackedStringArray = [
		"%s  Lv%d" % [hero.display_name, hero.level],
		"체력 %d / %d (장비 %+d)" % [roundi(hp), roundi(max_hp), roundi(float(stats["max_hp"]))],
		"방어력 %d (장비 %+d)" % [roundi(hero.defense + float(stats["defense"])), roundi(float(stats["defense"]))],
		"기본 공격 %d (장비 %+d)" % [roundi(hero.get_basic_damage() + float(stats["attack"])), roundi(float(stats["attack"]))],
		"스킬 공격 보너스 %d (장비 %+d)" % [roundi(hero.get_skill_damage_bonus() + float(stats["skill_damage"])), roundi(float(stats["skill_damage"]))],
	]
	var cuts: PackedStringArray = []
	if float(stats["basic_cooldown_cut"]) > 0.0:
		cuts.append("기본 공격 -%d%%" % roundi(float(stats["basic_cooldown_cut"]) * 100.0))
	if float(stats["skill_cooldown_cut"]) > 0.0:
		cuts.append("스킬 -%d%%" % roundi(float(stats["skill_cooldown_cut"]) * 100.0))
	if not cuts.is_empty():
		lines.append("쿨타임 감소: " + ", ".join(cuts))
	_stats.text = "\n".join(lines)


func _refresh_bag(equipment: Array) -> void:
	for child: Node in _bag_list.get_children():
		child.queue_free()
	var items: Array[ItemData] = GameState.run.inventory
	if _slot >= 0:
		_bag_title.text = "가방 — %s에 낄 수 있는 것" % EquipSlot.NAMES[_slot]
		var current: ItemData = equipment[_slot]
		_info.text = "" if current == null else "%s\n%s\n%s" % [current.display_name, current.get_stats_text(), current.description]
	else:
		_bag_title.text = "가방 (%d)" % items.size()
		_info.text = "장비 칸을 누르면 그 칸에 낄 수 있는 아이템이 보입니다."
	var shown: int = 0
	for item: ItemData in items:
		if _slot >= 0 and not item.fits(_slot):
			continue
		var button: Button = _button("%s   %s" % [item.display_name, item.get_stats_text()])
		button.custom_minimum_size = Vector2(290, 22)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# 직업 아이템은 그 직업 영웅만 낀다 (다른 영웅에게는 흐리게 보인다).
		var wearable: bool = get_hero() != null and item.can_wear(get_hero())
		if not wearable:
			button.text += "   (착용 불가)"
		button.disabled = _slot < 0 or not wearable
		button.tooltip_text = item.description
		button.pressed.connect(equip_item.bind(item))
		_bag_list.add_child(button)
		shown += 1
	if shown == 0:
		_bag_list.add_child(_label("가진 아이템이 없습니다." if items.is_empty() else "이 칸에 낄 수 있는 아이템이 없습니다.", FONT))


func _label(text: String, size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", FONT)
	return button
