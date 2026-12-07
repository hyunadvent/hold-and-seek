class_name MapEditorDialogue
extends PanelContainer
## 맵 에디터 대화 편집 창 (3차): data/dialogue/*.json 대사 목록을 줄마다 고친다 (말하는 이, 대사).
## 말하는 이가 영웅 파일 이름(chris, merlin …)이면 게임에서 그 영웅 이름과 얼굴이 나온다 (Dialogue.load_lines).
## 저장은 원래 파일과 같은 모양 (한 줄에 대사 하나, 탭 들여쓰기)으로 쓴다. 대사 내용은 사용자가 쓴다.

const SIZE: Vector2 = Vector2(470, 300)
const DIALOGUE_DIR: String = "res://data/dialogue"

var editor: MapEditor
var _path: String = ""
var _title: Label
var _rows: VBoxContainer
var _message: Label
## 대사 줄: [{"speaker": LineEdit, "text": LineEdit}]
var _lines: Array[Dictionary] = []


func _ready() -> void:
	position = (Vector2(640, 346) - SIZE) / 2.0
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
	_title = editor.make_label("")
	box.add_child(_title)
	box.add_child(editor.make_label("말하는 이: 영웅 파일 이름(chris, merlin, louis, claire, charles)이면 그 영웅, 아니면 적은 글자가 이름"))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 1)
	scroll.add_child(_rows)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 2)
	box.add_child(buttons)
	var add: Button = editor.make_button("줄 더하기")
	add.pressed.connect(func() -> void: _add_row("", ""))
	buttons.add_child(add)
	var save: Button = editor.make_button("저장")
	save.pressed.connect(_save)
	buttons.add_child(save)
	var close: Button = editor.make_button("닫기")
	close.pressed.connect(func() -> void: visible = false)
	buttons.add_child(close)
	_message = editor.make_label("")
	box.add_child(_message)
	visible = false


## path의 대화를 연다 (없는 파일이면 빈 대화로 시작해 저장할 때 만든다).
func open(path: String) -> void:
	_path = path
	_title.text = "대화 편집: " + path.trim_prefix("res://")
	_message.text = ""
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_lines.clear()
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Array:
			for entry: Variant in parsed:
				if entry is Dictionary:
					_add_row(str((entry as Dictionary).get("speaker", "")), str((entry as Dictionary).get("text", "")))
		else:
			_message.text = "파일 형식이 잘못되어 빈 대화로 열었습니다 (저장하면 덮어씁니다)"
	if _lines.is_empty():
		_add_row("", "")
	visible = true


## 새 대화 파일 이름 (data/dialogue/<이름>.json. 겹치면 뒤에 번호를 붙인다).
static func new_path(base: String) -> String:
	var name: String = base.strip_edges().replace(" ", "_")
	if name == "":
		name = "new_dialogue"
	var path: String = DIALOGUE_DIR.path_join(name + ".json")
	var n: int = 2
	while FileAccess.file_exists(path):
		path = DIALOGUE_DIR.path_join("%s_%d.json" % [name, n])
		n += 1
	return path


func _add_row(speaker: String, text: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_rows.add_child(row)
	var who: LineEdit = LineEdit.new()
	who.text = speaker
	who.placeholder_text = "말하는 이"
	who.custom_minimum_size = Vector2(70, 0)
	who.add_theme_font_size_override("font_size", 9)
	row.add_child(who)
	var what: LineEdit = LineEdit.new()
	what.text = text
	what.placeholder_text = "대사"
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.add_theme_font_size_override("font_size", 9)
	row.add_child(what)
	var line: Dictionary = {"speaker": who, "text": what, "row": row}
	_lines.append(line)
	for entry: Array in [["↑", -1], ["↓", 1]]:
		var move: Button = editor.make_button(String(entry[0]))
		move.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var step: int = entry[1]
		move.pressed.connect(func() -> void: _move_row(line, step))
		row.add_child(move)
	var remove: Button = editor.make_button("✕")
	remove.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	remove.pressed.connect(func() -> void:
		_lines.erase(line)
		row.queue_free())
	row.add_child(remove)


func _move_row(line: Dictionary, step: int) -> void:
	var index: int = _lines.find(line)
	var to: int = clampi(index + step, 0, _lines.size() - 1)
	if index < 0 or to == index:
		return
	_lines.remove_at(index)
	_lines.insert(to, line)
	_rows.move_child(line["row"], to)


func _save() -> void:
	var parts: PackedStringArray = PackedStringArray()
	for line: Dictionary in _lines:
		var speaker: String = (line["speaker"] as LineEdit).text.strip_edges()
		var text: String = (line["text"] as LineEdit).text
		if speaker == "" and text.strip_edges() == "":
			continue
		parts.append('\t{"speaker": %s, "text": %s}' % [JSON.stringify(speaker), JSON.stringify(text)])
	var body: String = "[\n" + ",\n".join(parts) + "\n]\n"
	# 원래 파일의 줄 끝 문자를 지킨다.
	if FileAccess.file_exists(_path) and FileAccess.get_file_as_string(_path).contains("\r\n"):
		body = body.replace("\n", "\r\n")
	var file: FileAccess = FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		_message.text = "저장하지 못했습니다: " + _path
		return
	file.store_string(body)
	file.close()
	_message.text = "저장했습니다 (대사 %d줄): %s" % [parts.size(), _path.get_file()]
	editor.dialogue_saved(_path)
