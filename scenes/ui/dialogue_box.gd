class_name DialogueBox
extends PanelContainer
## 화면 아래 대화창. 왼쪽에 말하는 영웅의 얼굴(아직 이름 글자), 오른쪽에 이름과 대사.
## 스페이스, 엔터, 왼쪽 클릭으로 다음 대사로 넘긴다. 마지막 대사 다음에 닫힌다.

## 대화가 끝나서 창이 닫혔다.
signal finished

## NPC처럼 영웅이 아닌 사람의 얼굴 테두리 색.
const COLOR_NPC_BORDER: Color = Color(0.6, 0.55, 0.45)

var _lines: Array[Dictionary] = []
var _index: int = 0

@onready var _portrait: Panel = $Rows/Portrait
@onready var _portrait_text: Label = $Rows/Portrait/Text
@onready var _name: Label = $Rows/Body/Name
@onready var _text: Label = $Rows/Body/Text


func _ready() -> void:
	hide()


func is_open() -> bool:
	return visible


## 대화 파일(`data/dialogue/*.json`)을 열어 첫 대사부터 보인다.
func open(path: String) -> void:
	_lines = Dialogue.load_lines(path)
	_index = 0
	if _lines.is_empty():
		finished.emit()
		return
	show()
	_show_line()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	var button: InputEventMouseButton = event as InputEventMouseButton
	var advance: bool = (key != null and key.pressed and not key.echo
			and key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]) \
			or (button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT)
	if not advance:
		# 대화창이 열려 있는 동안 다른 입력(이동 등)은 받지 않는다.
		if key != null or button != null:
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	advance()


## 다음 대사로 넘긴다. 마지막 대사 다음이면 창을 닫는다.
## (마우스 입력을 먼저 받는 화면(디펜스 등)에서는 그 화면이 클릭을 받아 이 함수를 부른다.)
func advance() -> void:
	if not visible:
		return
	_index += 1
	if _index >= _lines.size():
		hide()
		finished.emit()
	else:
		_show_line()


func _show_line() -> void:
	var line: Dictionary = _lines[_index]
	var hero: HeroData = line["hero"]
	_name.text = line["name"]
	_text.text = line["text"]
	var face: String = line["name"]
	var border: Color = COLOR_NPC_BORDER
	if hero != null:
		face = hero.short_name if hero.short_name != "" else hero.display_name
		border = HeroGrade.COLORS[hero.grade]
	_portrait_text.text = face
	HeroSprite.set_portrait(_portrait, _portrait_text, hero.portrait if hero != null else null)
	var style: StyleBoxFlat = (_portrait.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	style.set_border_width_all(2)
	style.border_color = border
	_portrait.add_theme_stylebox_override("panel", style)
