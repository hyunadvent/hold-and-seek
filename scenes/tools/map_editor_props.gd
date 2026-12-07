class_name MapEditorProps
extends PanelContainer
## 맵 에디터 오른쪽 판 (2차): 놓기 모드에서는 놓을 것을 고르고, 옮기기 모드에서는 고른 물건의 속성을 바꾸거나 지운다.
## 바꾼 값은 editor를 거쳐 되돌리기 목록에 들어간다.

const WIDTH: float = 156.0
const ENTITY_KINDS: Array = [["영웅", ExploreEntity.Kind.HERO], ["NPC", ExploreEntity.Kind.NPC], ["근원지", ExploreEntity.Kind.SOURCE], ["팻말", ExploreEntity.Kind.SIGN]]

var editor: MapEditor
var _box: VBoxContainer


func _ready() -> void:
	position = Vector2(640 - WIDTH, 0)
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 4)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 1)
	margin.add_child(_box)
	visible = false


## 지금 모드와 고른 물건에 맞게 판을 다시 만든다.
func refresh() -> void:
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	if editor.is_add_mode():
		_build_add_list()
	elif not editor.selected_handle().is_empty():
		_build_handle(editor.selected_handle())
	else:
		visible = false
		return
	visible = true
	size = Vector2(WIDTH, 0)
	reset_size()
	# 테마 여백 때문에 WIDTH보다 넓어질 수 있어 오른쪽 끝에 맞춰 놓는다.
	position = Vector2(640 - size.x, 0)


func _build_add_list() -> void:
	_box.add_child(_wrap_label("놓을 것 (맵을 누르면 그 칸에 놓고 고릅니다)"))
	var group: ButtonGroup = ButtonGroup.new()
	for entry: Array in MapEditor.ADD_KINDS:
		var button: Button = editor.make_button(String(entry[1]))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = editor.add_kind == String(entry[0])
		var kind: String = entry[0]
		button.pressed.connect(func() -> void: editor.add_kind = kind)
		_box.add_child(button)


func _build_handle(handle: Dictionary) -> void:
	_box.add_child(_wrap_label(String(handle["label"])))
	var rect: Rect2i = editor.handle_rect(handle)
	var at: Vector2i = editor.map.get(String(handle["prop"])) if handle["kind"] == "wall" else rect.position
	_box.add_child(editor.make_label("칸 (%d, %d)" % [at.x, at.y]))
	match String(handle["kind"]):
		"entity":
			_build_entity(handle["ref"])
		"encounter":
			_build_encounter(handle["ref"])
		"item":
			_build_item(int(handle["index"]))
		"waypoint":
			_box.add_child(_wrap_label("후퇴 길 점은 옮기거나 지웁니다 (첫 점과 끝 점은 성채 자리라 지우지 않습니다)."))
		"wall":
			_box.add_child(_wrap_label("성채 칸 아무 곳이나 잡아 끌어 옮깁니다. 칸 좌표는 왼쪽 사다리 아래 칸입니다. 안뜰 칸, 후퇴 길의 성채 쪽 점, 막힌 칸이 함께 바뀝니다. 둘레 나무는 칠하기로 비웁니다."))
		_:
			_box.add_child(_wrap_label("이 칸은 옮기기만 합니다."))
	if editor.can_delete(handle):
		var remove: Button = editor.make_button("지우기 (Del)")
		remove.pressed.connect(editor.delete_selected)
		_box.add_child(remove)


func _build_entity(entity: ExploreEntity) -> void:
	_option("종류", ENTITY_KINDS, entity.kind, func(value: Variant) -> void:
		editor.change_prop(entity, "kind", value)
		if entity.kind == ExploreEntity.Kind.HERO and entity.hero == null:
			var heroes: Array = editor.resource_list("hero")
			if not heroes.is_empty():
				editor.change_prop(entity, "hero", heroes[0])
		refresh.call_deferred())
	match entity.kind:
		ExploreEntity.Kind.HERO:
			_resource_option("영웅", "hero", entity, "hero", false)
			_check("대화 뒤 일행에 합류", entity, "joins_party")
			_dialogue_option(entity)
			_resource_option("요청 (퀘스트)", "quest", entity, "quest", true)
		ExploreEntity.Kind.NPC:
			_text("이름", entity, "npc_name")
			_dialogue_option(entity)
			_resource_option("요청 (퀘스트)", "quest", entity, "quest", true)
		ExploreEntity.Kind.SOURCE:
			_text("이름", entity, "npc_name")
			_dialogue_option(entity)
			_resource_option("지키는 전투 (이기면 사라짐)", "battle", entity, "guard_battle", true)
			_resource_option("동상 몬스터", "monster", entity, "statue_monster", true)
			_number("없애지 않으면 더해지는 수", entity, "reinforcement_count", 0, 999)
			_number("이 판이 지난 뒤부터", entity, "active_after_round", 0, 99)
			_check("최후의 성채에도 더해짐", entity, "reaches_last_wall")
		ExploreEntity.Kind.SIGN:
			_text("이름", entity, "npc_name")
			_dialogue_option(entity)


func _build_encounter(encounter: ExploreEncounter) -> void:
	_resource_option("전투", "battle", encounter, "battle", false)
	var area: Rect2i = encounter.area
	_spin("너비 (칸)", area.size.x, 1, 40, func(value: int) -> void:
		editor.change_prop(encounter, "area", Rect2i(encounter.area.position, Vector2i(value, encounter.area.size.y)), "area_w"))
	_spin("높이 (칸)", area.size.y, 1, 40, func(value: int) -> void:
		editor.change_prop(encounter, "area", Rect2i(encounter.area.position, Vector2i(encounter.area.size.x, value)), "area_h"))


func _build_item(index: int) -> void:
	var items: Array = editor.resource_list("item")
	var entries: Array = []
	for item: ItemData in items:
		entries.append([_resource_name(item), item])
	var current: Variant = editor.map.placed_items[index] if index < editor.map.placed_items.size() else null
	_option("아이템", entries, current, func(value: Variant) -> void:
		editor.change_item(index, value)
		refresh.call_deferred())


# ---------- 입력 칸 ----------

func _wrap_label(text: String) -> Label:
	var label: Label = editor.make_label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH - 16, 0)
	return label


func _field(title: String, control: Control) -> void:
	_box.add_child(editor.make_label(title))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_child(control)


## entries: [[보이는 글, 값], …]. 값이 current와 같은 줄을 고른 채로 보인다.
func _option(title: String, entries: Array, current: Variant, on_pick: Callable) -> void:
	var option: OptionButton = OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.clip_text = true
	option.fit_to_longest_item = false
	option.custom_minimum_size = Vector2(WIDTH - 16, 0)
	option.add_theme_font_size_override("font_size", 9)
	option.get_popup().add_theme_font_size_override("font_size", 9)
	var values: Array = []
	for entry: Array in entries:
		option.add_item(String(entry[0]))
		values.append(entry[1])
	option.selected = -1
	for i: int in values.size():
		if typeof(values[i]) == typeof(current) and values[i] == current:
			option.selected = i
	option.item_selected.connect(func(i: int) -> void: on_pick.call(values[i]))
	_field(title, option)


## data/ 아래 파일 하나를 고르는 칸 (allow_none이면 맨 위에 "없음").
func _resource_option(title: String, list: String, resource: Resource, prop: String, allow_none: bool) -> void:
	var entries: Array = []
	if allow_none:
		entries.append(["(없음)", null])
	for item: Resource in editor.resource_list(list):
		entries.append([_resource_name(item), item])
	_option(title, entries, resource.get(prop), func(value: Variant) -> void:
		editor.change_prop(resource, prop, value)
		refresh.call_deferred())


func _dialogue_option(entity: ExploreEntity) -> void:
	var entries: Array = [["(없음)", ""]]
	for path: String in editor.resource_list("dialogue"):
		entries.append([path.get_file().get_basename(), path])
	_option("대화 파일 (data/dialogue)", entries, entity.dialogue, func(value: Variant) -> void:
		editor.change_prop(entity, "dialogue", value)
		refresh.call_deferred())
	# 3차: 대화 고치기, 새 대화 파일
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_box.add_child(row)
	if entity.dialogue != "":
		var edit: Button = editor.make_button("대화 고치기")
		edit.pressed.connect(func() -> void: editor.open_dialogue(entity))
		row.add_child(edit)
	var fresh: Button = editor.make_button("새 대화")
	fresh.tooltip_text = "새 대화 파일을 만들어 이 물건에 붙인다"
	fresh.pressed.connect(func() -> void: editor.new_dialogue(entity))
	row.add_child(fresh)


func _text(title: String, resource: Resource, prop: String) -> void:
	var edit: LineEdit = LineEdit.new()
	edit.text = String(resource.get(prop))
	edit.add_theme_font_size_override("font_size", 9)
	edit.text_changed.connect(func(text: String) -> void: editor.change_prop(resource, prop, text, prop))
	edit.text_submitted.connect(func(_text: String) -> void: edit.release_focus())
	_field(title, edit)


func _check(title: String, resource: Resource, prop: String) -> void:
	var check: CheckBox = CheckBox.new()
	check.text = title
	check.focus_mode = Control.FOCUS_NONE
	check.add_theme_font_size_override("font_size", 9)
	check.button_pressed = bool(resource.get(prop))
	check.toggled.connect(func(on: bool) -> void: editor.change_prop(resource, prop, on))
	_box.add_child(check)


func _number(title: String, resource: Resource, prop: String, low: int, high: int) -> void:
	_spin(title, int(resource.get(prop)), low, high, func(value: int) -> void: editor.change_prop(resource, prop, value, prop))


func _spin(title: String, value: int, low: int, high: int, on_change: Callable) -> void:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = 1
	spin.value = value
	spin.add_theme_font_size_override("font_size", 9)
	spin.get_line_edit().add_theme_font_size_override("font_size", 9)
	spin.value_changed.connect(func(new_value: float) -> void: on_change.call(int(new_value)))
	_field(title, spin)


func _resource_name(resource: Resource) -> String:
	if resource is HeroData:
		return (resource as HeroData).display_name
	if resource is ItemData:
		return (resource as ItemData).display_name
	return resource.resource_path.get_file().get_basename()
