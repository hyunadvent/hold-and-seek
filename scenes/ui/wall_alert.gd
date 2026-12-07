class_name WallAlert
extends Control
## 성벽 위기 알림 (사용자 요청: 성벽이 50%, 10% 남았을 때 위기감). 화면 전체를 덮는 겹이며 클릭은 막지 않는다. [임시]
## - 50% 아래로 처음 내려가면: 가운데 위쪽에 주황 띠 "성벽 내구도 50%"가 잠깐 나오고, 화면 가장자리가 주황빛으로 느리게 숨쉰다.
## - 10% 아래로 내려가면: 붉은 띠 "성벽 붕괴 직전!"이 떨리며 나오고, 가장자리가 붉게 심장 뛰듯 두 번씩 고동친다.
## - 수리로 다시 올라가면 단계가 내려가고, 다시 떨어지면 띠가 또 나온다. 그림은 모두 코드로 그린다 (UiStyle 색).

enum Level { SAFE, WARNING, CRITICAL }

const WARNING_RATIO: float = 0.5
const CRITICAL_RATIO: float = 0.1
const COLOR_WARNING: Color = Color("e2672a")
const COLOR_WARNING_LIGHT: Color = Color("f5a547")
const COLOR_CRITICAL: Color = Color("c8241c")
const COLOR_CRITICAL_LIGHT: Color = Color("ff6a4a")
## 가장자리 빛: 두께(px)와 가장 진한 알파. 주황은 1.8초에 한 번 숨쉬고, 붉은빛은 1.1초에 두 번 뛴다.
const VIGNETTE_WIDTH: int = 28
const VIGNETTE_ALPHA_WARNING: float = 0.42
const VIGNETTE_ALPHA_CRITICAL: float = 0.7
## 위험 단계: 고동칠 때 전장 전체가 아주 옅게 붉어진다.
const CRITICAL_TINT_ALPHA: float = 0.08
const BREATH_PERIOD: float = 1.8
const BEAT_PERIOD: float = 1.1
## 띠: 나타남 0.15초, 머묾, 사라짐 0.4초. 화면 위쪽 (룰렛 슬롯머신 아래).
const BANNER_TIME_WARNING: float = 2.2
const BANNER_TIME_CRITICAL: float = 2.8
const BANNER_IN: float = 0.15
const BANNER_OUT: float = 0.4
const BANNER_Y: float = 96.0
const BANNER_HEIGHT: float = 38.0
const TITLE_FONT_SIZE: int = 16
const SUB_FONT_SIZE: int = 8
## 게임 화면 안쪽 (위 HUD 24px, 아래 영웅 판 56px를 뺀 전장 자리)에만 가장자리 빛을 그린다.
const FIELD_TOP: float = 24.0
const FIELD_BOTTOM: float = 304.0

var level: Level = Level.SAFE
var _time: float = 0.0
var _banner_left: float = 0.0
var _banner_total: float = 0.0
var _banner_level: Level = Level.SAFE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_level = true
	position = Vector2.ZERO
	size = Vector2(640, 360)


## 성벽 내구도 비율(0~1)을 넣는다. 단계가 올라가면(더 위험해지면) 띠를 띄운다.
func set_ratio(ratio: float) -> void:
	var next: Level = Level.SAFE
	if ratio <= CRITICAL_RATIO:
		next = Level.CRITICAL
	elif ratio <= WARNING_RATIO:
		next = Level.WARNING
	if next > level:
		_banner_level = next
		_banner_total = BANNER_TIME_CRITICAL if next == Level.CRITICAL else BANNER_TIME_WARNING
		_banner_left = _banner_total
	level = next


## 지금 단계의 글자색 (HUD 성벽 글자가 깜빡일 때 쓴다). 안전하면 null 대신 투명.
func get_blink_color() -> Color:
	match level:
		Level.WARNING:
			return COLOR_WARNING_LIGHT.lerp(UiStyle.PARCHMENT, 0.5 + 0.5 * cos(_time * TAU / BREATH_PERIOD))
		Level.CRITICAL:
			return COLOR_CRITICAL_LIGHT if fmod(_time, 0.5) < 0.3 else UiStyle.PARCHMENT
	return Color(0, 0, 0, 0)


func _process(delta: float) -> void:
	_time += delta
	_banner_left = maxf(_banner_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	_draw_vignette()
	if _banner_left > 0.0:
		_draw_banner()


## 가장자리 빛: 1px 띠를 안쪽으로 갈수록 옅게 겹친다 (픽셀이 번지지 않게 채운 사각형으로).
func _draw_vignette() -> void:
	if level == Level.SAFE:
		return
	var strength: float
	var color: Color
	if level == Level.WARNING:
		strength = VIGNETTE_ALPHA_WARNING * (0.55 + 0.45 * sin(_time * TAU / BREATH_PERIOD))
		color = COLOR_WARNING
	else:
		# 심장 고동: 한 주기에 두 번 (쿵-쿵, 쉼).
		var t: float = fmod(_time, BEAT_PERIOD) / BEAT_PERIOD
		var beat: float = maxf(_pulse(t, 0.0, 0.16), _pulse(t, 0.22, 0.16) * 0.75)
		strength = VIGNETTE_ALPHA_CRITICAL * (0.35 + 0.65 * beat)
		draw_rect(Rect2(0.0, FIELD_TOP, size.x, FIELD_BOTTOM - FIELD_TOP), Color(COLOR_CRITICAL, CRITICAL_TINT_ALPHA * beat))
		color = COLOR_CRITICAL
	var top: float = FIELD_TOP
	var h: float = FIELD_BOTTOM - FIELD_TOP
	var w: float = size.x
	for i: int in VIGNETTE_WIDTH:
		var k: float = 1.0 - float(i) / float(VIGNETTE_WIDTH)
		var c: Color = Color(color, strength * k * k)
		var f: float = float(i)
		draw_rect(Rect2(f, top + f, w - f * 2.0, 1.0), c)
		draw_rect(Rect2(f, top + h - 1.0 - f, w - f * 2.0, 1.0), c)
		draw_rect(Rect2(f, top + f + 1.0, 1.0, h - f * 2.0 - 2.0), c)
		draw_rect(Rect2(w - 1.0 - f, top + f + 1.0, 1.0, h - f * 2.0 - 2.0), c)


## 0~1 주기 안의 한 번 고동: start에서 솟아 length 동안 줄어든다.
func _pulse(t: float, start: float, length: float) -> float:
	var x: float = (t - start) / length
	if x < 0.0 or x > 1.0:
		return 0.0
	return 1.0 - x


## 가운데 위쪽 띠: 어두운 판에 단계 색 테두리, 큰 글자 + 작은 설명. 위험 단계는 글자가 떨린다.
func _draw_banner() -> void:
	var elapsed: float = _banner_total - _banner_left
	var alpha: float = minf(elapsed / BANNER_IN, 1.0) * minf(_banner_left / BANNER_OUT, 1.0)
	var critical: bool = _banner_level == Level.CRITICAL
	var color: Color = COLOR_CRITICAL if critical else COLOR_WARNING
	var light: Color = COLOR_CRITICAL_LIGHT if critical else COLOR_WARNING_LIGHT
	var title: String = "성벽 붕괴 직전!" if critical else "성벽 내구도 50%"
	var sub: String = "내구도 10% — 성벽을 지켜라" if critical else "성벽이 버티지 못하고 있다"
	# 나타날 때 가로로 펼쳐진다.
	var width: float = roundf(lerpf(120.0, 220.0, minf(elapsed / BANNER_IN, 1.0)))
	var rect: Rect2 = Rect2(roundf((size.x - width) * 0.5), BANNER_Y, width, BANNER_HEIGHT)
	draw_rect(rect.grow(1.0), Color(UiStyle.IRON_DEEP, 0.85 * alpha))
	draw_rect(rect, Color(UiStyle.IRON_0, 0.92 * alpha))
	# 위·아래 굵은 줄 (경고 띠).
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), Color(color, alpha))
	draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - 2.0), Vector2(rect.size.x, 2.0)), Color(color, alpha))
	# 양 끝 빗금 (위험 표지).
	for side: int in 2:
		var x0: float = rect.position.x + 4.0 if side == 0 else rect.end.x - 16.0
		for s: int in 3:
			var x: float = x0 + float(s) * 4.0
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, rect.end.y - 4.0), Vector2(x + 2.0, rect.end.y - 4.0),
				Vector2(x + 6.0, rect.position.y + 4.0), Vector2(x + 4.0, rect.position.y + 4.0)]), Color(color, 0.6 * alpha))
	var font: Font = get_theme_default_font()
	var shake: Vector2 = Vector2.ZERO
	if critical:
		shake = Vector2(randi_range(-1, 1), randi_range(-1, 0))
	var flash: bool = critical and fmod(_time, 0.5) < 0.25
	var title_color: Color = Color(light if flash or not critical else color.lightened(0.2), alpha)
	var base: Vector2 = Vector2(rect.position.x, rect.position.y + 4.0 + font.get_ascent(TITLE_FONT_SIZE)) + shake
	draw_string_outline(font, base, title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, TITLE_FONT_SIZE, 3,
			Color(UiStyle.IRON_DEEP, alpha))
	draw_string(font, base, title, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, TITLE_FONT_SIZE, title_color)
	var sub_base: Vector2 = Vector2(rect.position.x, rect.end.y - 6.0)
	draw_string_outline(font, sub_base, sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, SUB_FONT_SIZE, 2,
			Color(UiStyle.IRON_DEEP, alpha))
	draw_string(font, sub_base, sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, SUB_FONT_SIZE,
			Color(UiStyle.PARCHMENT, alpha))
