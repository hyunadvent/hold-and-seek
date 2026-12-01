class_name RoulettePanel
extends PanelContainer
## 디펜스 룰렛 표시: 화면 위쪽 가운데에 잠깐 나타나 결과 이름들이 빠르게 바뀌다가(돌아가는 중) 멈추고,
## 멈춘 결과를 잠시 보여 준 뒤 사라진다. 게임은 멈추지 않는다.
## 돌아가는 중에 또 돌릴 일이 생기면 차례를 기다렸다가 이어서 돌린다.

## 멈춘 결과를 알린다 (이때 효과가 들어간다).
signal landed(outcome: RouletteData.Outcome)

## 돌아가는 시간, 이름이 바뀌는 간격, 결과를 보여 주는 시간(초).
const SPIN_TIME: float = 1.2
const TICK_TIME: float = 0.07
const SHOW_TIME: float = 1.8
const COLOR_RESULT: Color = Color(1.0, 0.88, 0.45)
const COLOR_NOTHING: Color = Color(0.7, 0.7, 0.75)

var _label: Label
## 차례를 기다리는 결과들 (미리 뽑아 둔다).
var _queue: Array[RouletteData.Outcome] = []
var _spin_left: float = 0.0
var _tick_left: float = 0.0
var _show_left: float = 0.0
var _tick_index: int = 0
var _current: RouletteData.Outcome = RouletteData.Outcome.NOTHING


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(240, 30)
	position = Vector2(200, 34)
	size = Vector2(240, 30)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 11)
	add_child(_label)
	hide()


## 결과 하나를 돌린다 (결과는 미리 정해서 넘긴다).
func spin(outcome: RouletteData.Outcome) -> void:
	_queue.append(outcome)
	if _spin_left <= 0.0 and _show_left <= 0.0:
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
	_spin_left = SPIN_TIME
	_tick_left = 0.0
	_label.add_theme_color_override("font_color", Color.WHITE)
	show()


func _process(delta: float) -> void:
	if _spin_left > 0.0:
		_spin_left -= delta
		_tick_left -= delta
		if _tick_left <= 0.0:
			_tick_left = TICK_TIME
			_tick_index = (_tick_index + 1) % RouletteData.NAMES.size()
			_label.text = "룰렛… " + String(RouletteData.NAMES.values()[_tick_index])
		if _spin_left <= 0.0:
			_label.text = "룰렛: " + String(RouletteData.NAMES[_current])
			_label.add_theme_color_override("font_color",
					COLOR_NOTHING if _current == RouletteData.Outcome.NOTHING else COLOR_RESULT)
			_show_left = SHOW_TIME
			landed.emit(_current)
		return
	if _show_left > 0.0:
		_show_left -= delta
		if _show_left <= 0.0:
			_start_next()
