class_name MapEditorList
extends PanelContainer
## 맵 에디터 물건 목록 (3차, L): 맵 물건을 목록으로 보고 누르면 그 자리로 가서 고른다.
## 위 칸에 글자를 적으면 그 글자가 든 물건만 보이고, "x, y"를 적고 엔터를 누르면 그 칸으로 간다.

const SIZE: Vector2 = Vector2(300, 260)

var editor: MapEditor
var _filter: LineEdit
var _list: ItemList
var _handles: Array[Dictionary] = []


func _ready() -> void:
	position = Vector2((640 - SIZE.x) / 2.0, 30)
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	editor.make_opaque(self)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 4)
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)
	var top: HBoxContainer = HBoxContainer.new()
	box.add_child(top)
	top.add_child(editor.make_label("맵 물건 목록"))
	var close: Button = editor.make_button("닫기 (Esc)")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(func() -> void: visible = false)
	top.add_child(close)
	_filter = LineEdit.new()
	_filter.placeholder_text = "거르기 (이름) 또는 칸 좌표 \"x, y\" + 엔터"
	_filter.add_theme_font_size_override("font_size", 9)
	_filter.text_changed.connect(func(_text: String) -> void: _fill())
	_filter.text_submitted.connect(_submit)
	box.add_child(_filter)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 9)
	_list.item_activated.connect(_pick)
	_list.item_clicked.connect(func(index: int, _at: Vector2, _button: int) -> void: _pick(index))
	box.add_child(_list)
	visible = false


func open() -> void:
	visible = true
	_fill()
	_filter.grab_focus()
	_filter.select_all()


func _fill() -> void:
	_list.clear()
	_handles.clear()
	var word: String = _filter.text.strip_edges().to_lower()
	for handle: Dictionary in editor.handles():
		var rect: Rect2i = editor.handle_rect(handle)
		var text: String = "%s  (%d, %d)" % [String(handle["label"]), rect.position.x, rect.position.y]
		if word != "" and not text.to_lower().contains(word):
			continue
		_handles.append(handle)
		_list.add_item(text)


## 엔터: "x, y"면 그 칸으로, 아니면 목록 맨 위 물건으로 간다.
func _submit(text: String) -> void:
	var parts: PackedStringArray = text.replace(" ", "").split(",")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		editor.go_to_cell(Vector2i(int(parts[0]), int(parts[1])))
		visible = false
	elif not _handles.is_empty():
		_pick(0)


func _pick(index: int) -> void:
	if index < 0 or index >= _handles.size():
		return
	editor.go_to_handle(_handles[index])
	visible = false
