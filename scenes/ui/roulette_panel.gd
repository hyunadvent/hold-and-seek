class_name RoulettePanel
extends PanelContainer
## 디펜스 룰렛 표시: 화면 위쪽 가운데에 나타나 결과 이름들이 빠르게 바뀌며 돌다가, 플레이어가 스페이스를 누르면 멈춘다.
## 멈춘 결과를 잠시 보여 준 뒤 사라진다. 도는 동안에도 게임은 멈추지 않는다.
## 돌아가는 중에 또 돌릴 일이 생기면 차례를 기다렸다가 이어서 돌린다.

## 멈춘 결과를 알린다 (이때 효과가 들어간다).
signal landed(outcome: RouletteData.Outcome)

## 이름이 바뀌는 간격, 결과를 보여 주는 시간(초).
const TICK_TIME: float = 0.07
const SHOW_TIME: float = 1.8
const COLOR_RESULT: Color = Color(1.0, 0.88, 0.45)
const COLOR_NOTHING: Color = Color(0.7, 0.7, 0.75)

var _label: Label
## 차례를 기다리는 결과들 (미리 뽑아 둔다).
var _queue: Array[RouletteData.Outcome] = []
## 도는 중인지 (스페이스를 누를 때까지 돈다).
var _spinning: bool = false
var _tick_left: float = 0.0
var _show_left: float = 0.0
var _tick_index: int = 0
var _current: RouletteData.Outcome = RouletteData.Outcome.NOTHING


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(340, 30)
	position = Vector2(150, 34)
	size = Vector2(340, 30)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	add_child(_label)
	hide()


## 결과 하나를 돌린다 (결과는 미리 정해서 넘긴다).
func spin(outcome: RouletteData.Outcome) -> void:
	_queue.append(outcome)
	if not _spinning and _show_left <= 0.0:
		_start_next()


## 결과를 보여 줄 글 (스크롤이면 얻은 스크롤 이름을 붙인다).
func set_result_text(text: String) -> void:
	_label.text = "룰렛: " + text


func is_busy() -> bool:
	return visible


func _start_next() -> void:
	if _queue.is_empty():
		hide()
		return
	_current = _queue.pop_front()
	_spinning = true
	_tick_left = 0.0
	_label.add_theme_color_override("font_color", Color.WHITE)
	show()


func _process(delta: float) -> void:
	if _spinning:
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = TICK_TIME
			_tick_index = (_tick_index + 1) % RouletteData.NAMES.size()
			_label.text = "룰렛… %s   (스페이스로 멈추기)" % String(RouletteData.NAMES.values()[_tick_index])
		return
	if _show_left > 0.0:
		_show_left -= delta
		if _show_left <= 0.0:
			_start_next()


## 스페이스: 도는 룰렛을 멈춘다 (멈춘 순간 결과의 효과가 들어간다).
func stop() -> void:
	if not _spinning:
		return
	_spinning = false
	_label.text = "룰렛: " + String(RouletteData.NAMES[_current])
	_label.add_theme_color_override("font_color",
			COLOR_NOTHING if _current == RouletteData.Outcome.NOTHING else COLOR_RESULT)
	_show_left = SHOW_TIME
	landed.emit(_current)


func is_spinning() -> bool:
	return _spinning


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if _spinning and key != null and key.pressed and not key.echo and key.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		stop()


## 웨이브가 끝나면 돌던 룰렛과 기다리던 차례를 모두 치운다 (효과는 들어가지 않는다).
func cancel() -> void:
	_queue.clear()
	_spinning = false
	_show_left = 0.0
	hide()
