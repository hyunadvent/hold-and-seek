class_name RoulettePanel
extends Control
## 디펜스 룰렛 표시: 화면 위쪽 가운데에 슬롯머신이 나타난다. 창 안에서 결과 이름들이 위에서 아래로 굴러가고,
## 플레이어가 스페이스를 누르면 오른쪽 손잡이가 당겨지며 릴이 느려지다 결과 칸에 딱 멈춘다.
## 멈춘 순간 결과의 효과가 들어가고(landed), 결과를 잠시 보여 준 뒤 사라진다. 도는 동안에도 게임은 멈추지 않는다.
## 돌아가는 중에 또 돌릴 일이 생기면 차례를 기다렸다가 이어서 돌린다.
## 그림은 모두 코드로 그린다 (UiStyle 색). 크기는 640x360 기준 px. [임시]

## 멈춘 결과를 알린다 (이때 효과가 들어간다). result: RouletteData.pick()의 값 (스크롤 번호, 꽝은 RouletteData.NOTHING).
signal landed(result: int)

## 릴이 한 칸 넘어가는 시간(초), 스페이스 뒤 멈출 때까지 걸리는 시간, 결과를 보여 주는 시간.
const TICK_TIME: float = 0.07
const STOP_TIME: float = 0.55
const SHOW_TIME: float = 1.8
## 멈출 때 적어도 이만큼(칸) 더 굴러간 뒤 멈춘다 (느려지는 게 보이게).
const STOP_MIN_ITEMS: float = 3.0
const COLOR_RESULT: Color = Color(1.0, 0.88, 0.45)
const COLOR_NOTHING: Color = Color(0.7, 0.7, 0.75)
const COLOR_KNOB: Color = Color("b8312a")
const COLOR_KNOB_LIGHT: Color = Color("f08a6a")

## 틀 크기: 몸통 + 오른쪽 손잡이 자리.
const BODY_SIZE: Vector2 = Vector2(262, 50)
const LEVER_WIDTH: float = 18.0
const TOP: float = 30.0
## 릴 창 (몸통 안), 한 칸 높이, 아래 안내 줄.
const WINDOW_RECT: Rect2 = Rect2(10, 5, 242, 26)
const ITEM_HEIGHT: float = 14.0
const REEL_FONT_SIZE: int = 10
const STRIP_Y: float = 35.0
const STRIP_FONT_SIZE: int = 8
## 손잡이: 당겼다가 돌아오는 시간.
const LEVER_PULL_TIME: float = 0.08
const LEVER_RETURN_TIME: float = 0.35
## 멈춘 뒤 창 테두리가 빛나는 시간.
const FLASH_TIME: float = 0.6

## 차례를 기다리는 결과들 (미리 뽑아 둔다).
var _queue: Array[int] = []
## 도는 중인지 (스페이스를 누를 때까지 돈다). 멈추는 중(_stopping)에도 true.
var _spinning: bool = false
var _stopping: bool = false
var _show_left: float = 0.0
var _current: int = RouletteData.NOTHING
## 릴 위치(칸 단위, 계속 커진다). 창 가운데 칸 = roundi(_reel).
var _reel: float = 0.0
var _stop_from: float = 0.0
var _stop_to: float = 0.0
var _stop_t: float = 0.0
## 손잡이 당김 정도 0(올림)~1(내림)과 그 진행 시간.
var _lever: float = 0.0
var _lever_time: float = -1.0
var _flash_left: float = 0.0
var _strip_text: String = ""
var _strip_color: Color = UiStyle.PARCHMENT_DIM
var _result_color: Color = COLOR_RESULT
var _window: Control
## 릴 칸 이름들 (RouletteData.get_reel_names: 스크롤들 다음에 꽝).
var _names: Array[String] = [RouletteData.NOTHING_NAME]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(BODY_SIZE.x + LEVER_WIDTH, BODY_SIZE.y)
	custom_minimum_size = size
	position = Vector2(roundf((640.0 - BODY_SIZE.x) * 0.5), TOP)
	# 릴 창: 넘치는 이름은 창 밖으로 그려지지 않게 자른다.
	_window = Control.new()
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.clip_contents = true
	_window.position = WINDOW_RECT.position + Vector2.ONE
	_window.size = WINDOW_RECT.size - Vector2.ONE * 2.0
	_window.draw.connect(_draw_reel)
	add_child(_window)
	hide()


## 릴 칸 이름들을 정한다 (RouletteData.get_reel_names). 스크롤 번호 i는 i번째 칸, 꽝은 마지막 칸.
func set_names(names: Array[String]) -> void:
	if not names.is_empty():
		_names = names


## pick() 결과가 놓인 릴 칸 번호.
func _reel_index(result: int) -> int:
	return _names.size() - 1 if result < 0 else mini(result, _names.size() - 1)


## 결과 하나를 돌린다 (결과는 RouletteData.pick()으로 미리 정해서 넘긴다).
func spin(result: int) -> void:
	_queue.append(result)
	if not _spinning and _show_left <= 0.0:
		_start_next()


## 결과를 보여 줄 글 (스크롤이면 얻은 스크롤 이름을 붙인다). 아래 안내 줄에 나온다.
func set_result_text(text: String) -> void:
	_strip_text = text
	queue_redraw()


func is_busy() -> bool:
	return visible


func is_spinning() -> bool:
	return _spinning


## 도는 룰렛을 멈춘다 (디펜스에서 스페이스). 손잡이가 당겨지고 릴이 느려지다 결과 칸에 멈추면 효과가 들어간다.
func stop() -> void:
	if not _spinning or _stopping:
		return
	_stopping = true
	_stop_t = 0.0
	_stop_from = _reel
	# 결과 칸이 창 가운데에 오는, STOP_MIN_ITEMS칸 이상 앞의 위치.
	var n: int = _names.size()
	var target_index: int = _reel_index(_current)
	var to: int = ceili(_reel + STOP_MIN_ITEMS)
	while posmod(to, n) != target_index:
		to += 1
	_stop_to = float(to)
	_lever_time = 0.0
	_strip_text = ""


## 웨이브가 끝나면 돌던 룰렛과 기다리던 차례를 모두 치운다 (효과는 들어가지 않는다).
func cancel() -> void:
	_queue.clear()
	_spinning = false
	_stopping = false
	_show_left = 0.0
	hide()


func _start_next() -> void:
	if _queue.is_empty():
		hide()
		return
	_current = _queue.pop_front()
	_spinning = true
	_stopping = false
	_flash_left = 0.0
	_strip_text = "스페이스: 멈추기"
	_strip_color = UiStyle.PARCHMENT_DIM
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_update_lever(delta)
	if _flash_left > 0.0:
		_flash_left -= delta
	if _spinning:
		if _stopping:
			_stop_t = minf(_stop_t + delta / STOP_TIME, 1.0)
			# 끝으로 갈수록 느려진다.
			_reel = lerpf(_stop_from, _stop_to, 1.0 - pow(1.0 - _stop_t, 3.0))
			if _stop_t >= 1.0:
				_land()
		else:
			_reel += delta / TICK_TIME
	elif _show_left > 0.0:
		_show_left -= delta
		if _show_left <= 0.0:
			_start_next()
	queue_redraw()
	_window.queue_redraw()


func _land() -> void:
	_spinning = false
	_stopping = false
	_reel = _stop_to
	_show_left = SHOW_TIME
	_flash_left = FLASH_TIME
	var nothing: bool = _current == RouletteData.NOTHING
	_result_color = COLOR_NOTHING if nothing else COLOR_RESULT
	_strip_color = _result_color
	_strip_text = _names[_reel_index(_current)]
	# 효과를 넣는 쪽이 set_result_text로 안내 줄을 더 자세히 바꿀 수 있다 (스크롤 이름 등).
	landed.emit(_current)


func _update_lever(delta: float) -> void:
	if _lever_time < 0.0:
		_lever = 0.0
		return
	_lever_time += delta
	if _lever_time < LEVER_PULL_TIME:
		_lever = _lever_time / LEVER_PULL_TIME
	elif _lever_time < LEVER_PULL_TIME + LEVER_RETURN_TIME:
		_lever = 1.0 - (_lever_time - LEVER_PULL_TIME) / LEVER_RETURN_TIME
	else:
		_lever = 0.0
		_lever_time = -1.0


func _draw() -> void:
	var body: Rect2 = Rect2(Vector2.ZERO, BODY_SIZE)
	_draw_lever()
	# 몸통: 어두운 청동 바깥 줄, 청동 틀, 쇠판.
	UiStyle.draw_card(self, body)
	UiStyle.draw_edges(self, body.grow(-1.0), UiStyle.BRONZE_2, UiStyle.BRONZE_1)
	UiStyle.draw_edges(self, body.grow(-2.0), UiStyle.BRONZE_1, UiStyle.BRONZE_0)
	draw_rect(body.grow(-3.0), UiStyle.IRON_1)
	draw_rect(Rect2(body.position + Vector2(3, 3), Vector2(body.size.x - 6, 1)), UiStyle.IRON_2)
	# 몸통 양옆 리벳.
	for x: float in [5.0, body.size.x - 7.0]:
		for y: float in [6.0, body.size.y - 8.0]:
			draw_rect(Rect2(x, y, 2, 2), UiStyle.BRONZE_1)
			draw_rect(Rect2(x, y, 1, 1), UiStyle.BRONZE_3)
	# 릴 창: 파인 홈 + 멈춘 직후에는 금빛 테두리.
	UiStyle.draw_groove(self, WINDOW_RECT)
	if _flash_left > 0.0 and int(_flash_left * 10.0) % 2 == 0:
		UiStyle.draw_edges(self, WINDOW_RECT.grow(1.0), UiStyle.BRONZE_3, UiStyle.BRONZE_3)
	# 가운데 칸 표시: 창 양옆 청동 세모.
	var mid: float = WINDOW_RECT.get_center().y
	var left_x: float = WINDOW_RECT.position.x - 1.0
	var right_x: float = WINDOW_RECT.end.x + 1.0
	draw_colored_polygon(PackedVector2Array([Vector2(left_x - 4, mid - 3), Vector2(left_x, mid), Vector2(left_x - 4, mid + 3)]), UiStyle.BRONZE_3)
	draw_colored_polygon(PackedVector2Array([Vector2(right_x + 4, mid - 3), Vector2(right_x, mid), Vector2(right_x + 4, mid + 3)]), UiStyle.BRONZE_3)
	# 아래 안내 줄: "스페이스: 멈추기" / 결과.
	if _strip_text != "":
		var font: Font = get_theme_default_font()
		var baseline: float = STRIP_Y + font.get_ascent(STRIP_FONT_SIZE) - 1.0
		draw_string_outline(font, Vector2(4, baseline), _strip_text, HORIZONTAL_ALIGNMENT_CENTER,
				BODY_SIZE.x - 8.0, STRIP_FONT_SIZE, 2, UiStyle.IRON_DEEP)
		draw_string(font, Vector2(4, baseline), _strip_text, HORIZONTAL_ALIGNMENT_CENTER,
				BODY_SIZE.x - 8.0, STRIP_FONT_SIZE, _strip_color)


## 릴: 창 가운데를 중심으로 이름들이 위에서 아래로 굴러간다. 위·아래 끝은 어둡게 가린다.
func _draw_reel() -> void:
	var font: Font = get_theme_default_font()
	var w: float = _window.size.x
	var center_y: float = _window.size.y * 0.5
	var n: int = _names.size()
	var base: int = floori(_reel)
	for k: int in range(base - 2, base + 3):
		# 릴 위치가 커질수록 칸이 아래로 내려간다.
		var y: float = roundf(center_y + (_reel - float(k)) * ITEM_HEIGHT)
		var text: String = _names[posmod(k, n)]
		var landed_here: bool = not _spinning and _show_left > 0.0 and k == roundi(_reel)
		var color: Color = _result_color if landed_here else UiStyle.PARCHMENT
		var baseline: float = roundf(y + (font.get_ascent(REEL_FONT_SIZE) - font.get_descent(REEL_FONT_SIZE)) * 0.5)
		_window.draw_string_outline(font, Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, w,
				REEL_FONT_SIZE, 2, UiStyle.IRON_DEEP)
		_window.draw_string(font, Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_CENTER, w,
				REEL_FONT_SIZE, color)
		# 칸 사이 가는 줄.
		var line_y: float = roundf(y + ITEM_HEIGHT * 0.5)
		_window.draw_rect(Rect2(0, line_y, w, 1), Color(UiStyle.IRON_2, 0.6))
	# 위·아래 그늘 (릴이 둥글게 말려 들어가 보이게).
	for i: int in 5:
		var a: float = 0.85 * (1.0 - float(i) / 5.0)
		_window.draw_rect(Rect2(0, i, w, 1), Color(UiStyle.IRON_DEEP, a))
		_window.draw_rect(Rect2(0, _window.size.y - 1.0 - i, w, 1), Color(UiStyle.IRON_DEEP, a))


## 손잡이: 몸통 오른쪽 받침에서 위로 선 막대와 빨간 손잡이 공. 당기면 아래로 내려간다.
func _draw_lever() -> void:
	var pivot: Vector2 = Vector2(BODY_SIZE.x + 6.0, 26.0)
	# 받침 (몸통에 붙은 청동 상자).
	draw_rect(Rect2(BODY_SIZE.x - 1.0, 19.0, 6.0, 14.0), UiStyle.BRONZE_0)
	draw_rect(Rect2(BODY_SIZE.x - 1.0, 20.0, 5.0, 12.0), UiStyle.BRONZE_1)
	draw_rect(Rect2(BODY_SIZE.x - 1.0, 20.0, 5.0, 1.0), UiStyle.BRONZE_2)
	# 막대 끝: 올림이면 위(-20), 당기면 아래(+18). 위에서 아래로 앞쪽을 지나가는 것처럼 짧아졌다 길어진다.
	var tip_y: float = lerpf(-20.0, 18.0, _lever)
	var tip: Vector2 = (pivot + Vector2(2.0, tip_y)).round()
	draw_line(pivot, tip, UiStyle.IRON_DEEP, 3.0)
	draw_line(pivot, tip, UiStyle.BRONZE_2, 1.0)
	draw_rect(Rect2(pivot - Vector2(2, 2), Vector2(4, 4)), UiStyle.BRONZE_2)
	draw_circle(tip, 4.0, UiStyle.IRON_DEEP)
	draw_circle(tip, 3.0, COLOR_KNOB)
	draw_rect(Rect2(tip + Vector2(-2, -2), Vector2(1, 1)), COLOR_KNOB_LIGHT)
