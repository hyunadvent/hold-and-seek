class_name HeroSkillGroup
extends HBoxContainer
## 스킬바의 영웅 한 명 묶음: 얼굴 자리 + 액티브 스킬 버튼 하나 + 단계 표시.
## 버튼: 아이콘 + 스킬 이름. 단축키 숫자는 아이콘 왼쪽 위 모서리에 작게. 쿨타임 중이면 아이콘 위에 "7초"와
## 남은 비율만큼 어두운 막, 자동이 켜져 있으면 누를 수 없다. 설명은 버튼에 마우스를 올리면 나온다.
## 바탕: 영웅마다 모서리 깎은 카드 하나에 얼굴·버튼·체력 막대를 담는다.
## 자동 토글: 켜면 이 영웅은 쿨타임마다 스킬을 알아서 쓴다. 처음에는 꺼져 있다.
## 단계: "Lv1 기본" / "Lv10 특수" / "Lv20 진화" (색으로도 구분한다).
## 체력: 묶음 아래쪽에 체력 막대와 "420/600" 숫자 (디펜스와 탐색 전투 모두). 보호막은 막대 끝에 흰색.
## 얼굴 자리: 치유처럼 영웅을 고르는 스킬을 조준 중이면 눌러서 이 영웅에게 쓴다 (디펜스와 탐색 전투 모두).
## 조준 중이 아니면 얼굴 자리나 묶음 빈 곳을 왼쪽 클릭해 hero_clicked를 낸다 (디펜스: 그 영웅을 고른다, 영웅 옮기기).

signal hero_clicked(hero_index: int)

const COLOR_AIMING: Color = Color(1.0, 0.9, 0.4)
const COLOR_PORTRAIT_SELECTED: Color = Color(1.6, 1.45, 0.7)
## 치유처럼 영웅을 고르는 스킬을 조준 중일 때 마우스를 올린 얼굴 자리 (전장의 대상 테두리처럼 초록).
const COLOR_PORTRAIT_HEAL_TARGET: Color = Color(0.8, 1.6, 0.8)
## 쿨타임 막: 단추 테두리 안쪽(2px)을 어두운 쇠빛으로 덮고, 막 끝에 청동 줄 하나. [임시]
const COLOR_COOLDOWN_FILL: Color = Color(0.047, 0.039, 0.063, 0.78)
const COLOR_COOLDOWN_EDGE: Color = Color(0.847, 0.722, 0.471, 0.7)
const COOLDOWN_INSET: float = 2.0
## 쿨타임 글자 ("7초")는 아이콘 위에 따로 얹어 막에 어두워지지 않게 한다 (아이콘 자리 너비).
const COOLDOWN_TEXT_WIDTH: float = 20.0
## 스킬 이름 글자 크기: 8로 넘치면 7로 줄인다 ("도발의 함성").
const NAME_FONT_SIZE: int = 8
const NAME_FONT_SIZE_SMALL: int = 7
## 체력 막대: 어두운 홈 안의 색 경사 (UiStyle.RAMP_HP, 30% 아래는 피 경사, 보호막은 쇠빛). [임시] 크기.
const HP_BAR_HEIGHT: float = 8.0
## 묶음 아래 끝에서 막대까지 (스킬바가 묶음 아래에 비워 둔 16px 안에 그린다).
const HP_BAR_GAP: float = 2.0
## 카드: 묶음 양옆 1px 안쪽, 위로 2px, 체력 막대 아래로 2px. [임시]
const CARD_TOP: float = 2.0
const CARD_BOTTOM: float = 2.0
## 자동 토글: 꺼지면 어두운 홈, 켜지면 청동빛 표. [임시]
const AUTO_OFF_BG: Color = Color("121016")
const AUTO_ON_BG: Color = Color("7a5a32")
const HP_FONT_SIZE: int = 8
const STAGE_TEXT: Dictionary = {
	HeroRules.Stage.BASE: "기본",
	HeroRules.Stage.SPECIAL: "특수",
	HeroRules.Stage.EVOLVED: "진화",
}
const STAGE_COLOR: Dictionary = {
	HeroRules.Stage.BASE: UiStyle.PARCHMENT_DIM,
	HeroRules.Stage.SPECIAL: Color("8cc8e0"),
	HeroRules.Stage.EVOLVED: Color("f5c35a"),
}

var _hero_index: int = -1
var _caster: SkillCaster
var _cooldown_fill: ColorRect
var _cooldown_edge: ColorRect
var _cooldown_label: Label
## 아이콘 왼쪽 위 단축키 숫자.
var _key_label: Label
## 장비 아이템이 준 스킬 버튼 (그 스킬이 있을 때만 보인다). 단축키 Shift+숫자.
var _item_button: Button
## 마우스가 얼굴 자리 위에 있는지 (치유 대상 고르기 강조).
var _portrait_hovered: bool = false
## 이 영웅이 전장에서 골라져 있는지 (영웅 옮기기). 묶음 둘레가 전장의 고르기 테두리처럼 깜빡인다 (SkillBar.set_picked).
var picked: bool = false
const COLOR_PICKED: Color = Color(0.45, 0.9, 1.0)

@onready var _portrait: Panel = $Portrait
@onready var _portrait_text: Label = $Portrait/Text
@onready var _button: Button = $Skill/Button
@onready var _stage_label: Label = $Skill/Row/Stage
@onready var _auto_toggle: Button = $Skill/Row/AutoToggle


func get_hero_index() -> int:
	return _hero_index


func setup(hero_index: int, hero: HeroData, caster: SkillCaster, _rules: HeroRules) -> void:
	_hero_index = hero_index
	_caster = caster
	_portrait_text.text = hero.short_name if hero.short_name != "" else hero.display_name
	HeroSprite.set_portrait(_portrait, _portrait_text, hero.portrait)
	tooltip_text = "%s (%s, %s) Lv%d  체력 %d  방어력 %d" % [hero.display_name, HeroGrade.NAMES[hero.grade],
			hero.role, hero.level, hero.max_hp, hero.defense]
	# 얼굴 자리 테두리를 등급 색으로 칠하고 모서리를 둥글게 깎는다.
	var portrait_style: StyleBoxFlat = (_portrait.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	portrait_style.set_border_width_all(1)
	portrait_style.border_color = HeroGrade.COLORS[hero.grade]
	portrait_style.set_corner_radius_all(2)
	portrait_style.anti_aliasing = false
	_portrait.add_theme_stylebox_override("panel", portrait_style)
	_style_auto_toggle()

	var slot: SkillCaster.Slot = caster.get_slot(hero_index)
	if slot != null:
		_stage_label.text = "Lv%d %s" % [hero.level, STAGE_TEXT[slot.stage]]
		_stage_label.add_theme_color_override("font_color", STAGE_COLOR[slot.stage])
		# 설명은 마우스를 올리면: 이름(단계), 쿨타임·단축키, 설명.
		var tip: String = "%s (%s)\n쿨타임 %s초 · 단축키 %d" % [slot.skill.display_name, STAGE_TEXT[slot.stage],
				String.num(slot.skill.cooldown, 1).trim_suffix(".0"), hero_index + 1]
		if slot.skill.description != "":
			tip += "\n" + slot.skill.description
		_button.tooltip_text = tip
		_button.icon = slot.skill.icon
		_set_skill_name(slot.skill.display_name)
	else:
		_stage_label.text = "Lv%d" % hero.level
		_auto_toggle.hide()

	_button.pressed.connect(func() -> void: _caster.request_aim(_hero_index))
	# 치유처럼 영웅을 고르는 스킬을 조준 중이면 얼굴을 눌러 이 영웅에게 쓴다.
	if not _portrait.gui_input.is_connected(_on_portrait_input):
		_portrait.gui_input.connect(_on_portrait_input)
		_portrait.mouse_entered.connect(func() -> void: _portrait_hovered = true)
		_portrait.mouse_exited.connect(func() -> void: _portrait_hovered = false)
		# 묶음의 빈 곳을 눌러도 고른다 (버튼·자동 켜기는 자기 일을 한다).
		mouse_filter = Control.MOUSE_FILTER_PASS
		gui_input.connect(_on_group_input)
	_auto_toggle.tooltip_text = "켜면 이 영웅은 쿨타임마다 스킬을 알아서 씁니다"
	_auto_toggle.toggled.connect(func(on: bool) -> void: _caster.set_auto(_hero_index, on))
	# 쿨타임 막: 버튼 위에 겹쳐 그리고, 클릭은 막지 않는다.
	_cooldown_fill = ColorRect.new()
	_cooldown_fill.color = COLOR_COOLDOWN_FILL
	_cooldown_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_fill.visible = false
	_button.add_child(_cooldown_fill)
	_cooldown_edge = ColorRect.new()
	_cooldown_edge.color = COLOR_COOLDOWN_EDGE
	_cooldown_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_fill.add_child(_cooldown_edge)
	_cooldown_label = Label.new()
	_cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_label.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_cooldown_label.offset_right = COOLDOWN_TEXT_WIDTH
	_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cooldown_label.add_theme_font_size_override("font_size", 8)
	_cooldown_label.add_theme_color_override("font_color", UiStyle.PARCHMENT)
	_cooldown_label.visible = false
	_button.add_child(_cooldown_label)
	_key_label = Label.new()
	_key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_label.text = str(hero_index + 1)
	_key_label.position = Vector2(1.0, -2.0)
	_key_label.add_theme_font_size_override("font_size", 7)
	_key_label.add_theme_color_override("font_color", UiStyle.BRONZE_3)
	_button.add_child(_key_label)
	_build_item_button(hero_index)
	_refresh()


func _process(_delta: float) -> void:
	if _caster != null:
		_refresh()
		if _portrait_hovered and _caster.is_aiming_hero_target() and _caster.is_hero_alive(_hero_index):
			_portrait.modulate = COLOR_PORTRAIT_HEAL_TARGET
		queue_redraw()


## 얼굴 자리 누르기: 치유처럼 영웅을 고르는 스킬을 조준 중이면 이 영웅에게 쓴다 (전장에서 영웅을 누른 것과 같다).
## 오른쪽 클릭은 전장처럼 조준을 취소한다.
func _on_portrait_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or _caster == null:
		return
	if not _caster.is_aiming():
		if button.button_index == MOUSE_BUTTON_LEFT:
			hero_clicked.emit(_hero_index)
			accept_event()
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		if _caster.confirm_aim_hero(_hero_index):
			accept_event()
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		_caster.cancel_aim()
		accept_event()


func _on_group_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT \
			and _caster != null and not _caster.is_aiming():
		hero_clicked.emit(_hero_index)
		accept_event()


## 체력 막대: 묶음 아래쪽에 묶음 너비로, 위에 "420/600"처럼 숫자를 겹쳐 보인다.
## 보호막은 체력 끝에 흰색으로 이어 붙인다 (막대 끝까지).
func _draw() -> void:
	if _caster == null:
		return
	var state: HeroSquad.HeroState = _caster.get_hero_state(_hero_index)
	if state == null or state.max_hp <= 0.0:
		return
	# 바탕 카드 (얼굴·버튼·체력 막대를 한 판에 담는다).
	var card: Rect2 = Rect2(1.0, -CARD_TOP, size.x - 2.0, CARD_TOP + size.y + HP_BAR_GAP + HP_BAR_HEIGHT + CARD_BOTTOM)
	UiStyle.draw_card(self, card)
	if picked:
		var pulse: float = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 2.0)
		draw_rect(card, Color(COLOR_PICKED, pulse), false, 1.0)
		draw_rect(card.grow(-1.0), Color(COLOR_PICKED, pulse * 0.6), false, 1.0)
	var left: float = _portrait.position.x
	var right: float = $Skill.position.x + $Skill.size.x
	var bar: Rect2 = Rect2(left, size.y + HP_BAR_GAP, right - left, HP_BAR_HEIGHT)
	var inner: Rect2 = UiStyle.draw_groove(self, bar)
	var ratio: float = clampf(state.hp / state.max_hp, 0.0, 1.0)
	UiStyle.draw_ramp_bar(self, inner, 0.0, ratio, UiStyle.RAMP_HP_LOW if ratio < UiStyle.LOW_RATIO else UiStyle.RAMP_HP)
	if state.shield > 0.0:
		var shield_ratio: float = minf(state.shield / state.max_hp, 1.0 - ratio)
		UiStyle.draw_ramp_bar(self, inner, ratio, shield_ratio, UiStyle.RAMP_SHIELD)
	var font: Font = get_theme_default_font()
	var text: String = "%d/%d" % [ceili(state.hp), roundi(state.max_hp)]
	# 숫자를 막대 가운데 높이에 맞춘다.
	var baseline: float = roundf(bar.get_center().y + (font.get_ascent(HP_FONT_SIZE) - font.get_descent(HP_FONT_SIZE)) * 0.5)
	draw_string_outline(font, Vector2(bar.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x,
			HP_FONT_SIZE, 2, UiStyle.IRON_DEEP)
	draw_string(font, Vector2(bar.position.x, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x,
			HP_FONT_SIZE, UiStyle.PARCHMENT)


func _refresh() -> void:
	_refresh_item_button()
	var slot: SkillCaster.Slot = _caster.get_slot(_hero_index)
	if slot == null:
		_button.text = "-"
		_button.disabled = true
		_cooldown_fill.visible = false
		_cooldown_label.visible = false
		return
	if not _caster.is_hero_alive(_hero_index):
		_button.text = "쓰러짐"
		_button.disabled = true
		_button.modulate = Color.WHITE
		_portrait.modulate = Color(0.45, 0.45, 0.5)
		_cooldown_fill.visible = false
		_cooldown_label.visible = false
		_auto_toggle.disabled = true
		return
	var cooling: bool = slot.cooldown_left > 0.0
	if cooling:
		# 이름은 그대로 두고 (막에 덮여 흐려진다), 남은 초는 아이콘 위의 라벨로 밝게 보인다.
		_button.text = slot.skill.display_name
		_cooldown_label.text = "%d초" % ceili(slot.cooldown_left)
	elif slot.window_left > 0.0:
		# 연속 사용: 제한 시간 안에 한 번 더 쓸 수 있다.
		_button.text = "한번 더 %d" % ceili(slot.window_left)
	else:
		_button.text = slot.skill.display_name
	# 자동이 켜져 있을 때와 쿨타임 중에는 누를 수 없다.
	_button.disabled = slot.auto or cooling or not _caster.active
	_auto_toggle.set_pressed_no_signal(slot.auto)
	var selected: bool = _caster.is_aiming_slot(slot)
	_button.modulate = COLOR_AIMING if selected else Color.WHITE
	# 선택된(조준 중인) 영웅은 얼굴 자리도 밝게 표시한다.
	_portrait.modulate = COLOR_PORTRAIT_SELECTED if selected else Color.WHITE
	_cooldown_fill.visible = cooling
	_cooldown_label.visible = cooling
	if cooling:
		# 남은 쿨타임 비율만큼 오른쪽부터 덮는다. 다 차면 사라진다. 단추 테두리 안쪽만 덮고, 막 왼쪽 끝에 청동 줄.
		var ratio: float = clampf(slot.cooldown_left / slot.skill.cooldown, 0.0, 1.0)
		var inner: Vector2 = _button.size - Vector2.ONE * COOLDOWN_INSET * 2.0
		_cooldown_fill.size = Vector2(roundf(inner.x * ratio), inner.y)
		_cooldown_fill.position = Vector2(COOLDOWN_INSET + inner.x - _cooldown_fill.size.x, COOLDOWN_INSET)
		_cooldown_edge.size = Vector2(1.0, inner.y)


## 스킬 이름이 버튼 글자 자리에 들어가도록 글자 크기를 고른다 (8, 넘치면 7, 그래도 넘치면 말줄임).
func _set_skill_name(skill_name: String) -> void:
	var font: Font = _button.get_theme_font("font")
	var style: StyleBox = _button.get_theme_stylebox("normal")
	var room: float = _button.custom_minimum_size.x - style.get_content_margin(SIDE_LEFT) \
			- style.get_content_margin(SIDE_RIGHT) - 16.0 - _button.get_theme_constant("h_separation")
	var font_size: int = NAME_FONT_SIZE
	if font.get_string_size(skill_name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT_SIZE).x > room:
		font_size = NAME_FONT_SIZE_SMALL
	_button.add_theme_font_size_override("font_size", font_size)
	_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_button.clip_text = true


## 자동 토글: 둥근 모서리 작은 표. 꺼지면 어두운 홈에 흐린 글자, 켜지면 청동빛에 밝은 글자.
func _style_auto_toggle() -> void:
	var off: StyleBoxFlat = UiStyle.flat_box(AUTO_OFF_BG, UiStyle.BRONZE_0)
	var off_hover: StyleBoxFlat = UiStyle.flat_box(UiStyle.IRON_1, UiStyle.BRONZE_1)
	var on: StyleBoxFlat = UiStyle.flat_box(AUTO_ON_BG, UiStyle.BRONZE_3)
	var dead: StyleBoxFlat = UiStyle.flat_box(AUTO_OFF_BG, UiStyle.IRON_2)
	_auto_toggle.add_theme_stylebox_override("normal", off)
	_auto_toggle.add_theme_stylebox_override("hover", off_hover)
	_auto_toggle.add_theme_stylebox_override("pressed", on)
	_auto_toggle.add_theme_stylebox_override("hover_pressed", on)
	_auto_toggle.add_theme_stylebox_override("disabled", dead)
	_auto_toggle.add_theme_color_override("font_color", UiStyle.PARCHMENT_DIM)
	_auto_toggle.add_theme_color_override("font_hover_color", UiStyle.PARCHMENT)
	_auto_toggle.add_theme_color_override("font_pressed_color", UiStyle.PARCHMENT)
	_auto_toggle.add_theme_color_override("font_hover_pressed_color", UiStyle.PARCHMENT)


func _build_item_button(hero_index: int) -> void:
	_item_button = Button.new()
	# 높이 18: 16x16 아이콘이 줄지 않고 들어간다.
	_item_button.custom_minimum_size = Vector2(60, 18)
	_item_button.focus_mode = Control.FOCUS_NONE
	_item_button.add_theme_font_size_override("font_size", 7)
	_item_button.pressed.connect(func() -> void: _caster.request_aim(_hero_index, true))
	$Skill.add_child(_item_button)
	var slot: SkillCaster.Slot = _caster.get_item_slot(hero_index)
	_item_button.visible = slot != null
	if slot != null:
		_item_button.icon = slot.skill.icon
		_item_button.tooltip_text = "%s (장비 아이템 스킬)\n%s\n단축키: %d 누른 뒤 스페이스" % [slot.skill.display_name, slot.skill.description, hero_index + 1]


func _refresh_item_button() -> void:
	if _item_button == null:
		return
	var slot: SkillCaster.Slot = _caster.get_item_slot(_hero_index)
	if slot == null:
		_item_button.visible = false
		return
	_item_button.visible = true
	if not _caster.is_hero_alive(_hero_index):
		_item_button.text = "-"
		_item_button.disabled = true
		return
	var cooling: bool = slot.cooldown_left > 0.0
	_item_button.text = "%s %d초" % [slot.skill.display_name, ceili(slot.cooldown_left)] if cooling else slot.skill.display_name
	_item_button.disabled = slot.auto or cooling or not _caster.active
	_item_button.modulate = COLOR_AIMING if _caster.is_aiming_slot(slot) else Color.WHITE
