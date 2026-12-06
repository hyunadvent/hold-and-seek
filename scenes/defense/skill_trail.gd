class_name SkillTrail
extends Node2D
## 직선 스킬이 지나간 자리에 남는 띠 (찰스 피의 길, 사용자 요청: 화살이 지나간 자리에 피해 범위 너비만큼 핏빛 길이 남는다).
## 앞끝이 speed로 나아가며 길이 생기고, 지나간 곳부터 차례로 엷어지다 점점이 흩어져 사라진다.
## 도트로 직접 그린다. [임시] 색 단계, 남는 시간, 방울 수는 내가 정했다.

## 지나간 뒤 남아 있는 시간(초).
const LINGER: float = 0.8
## 가장 가는 띠 너비(px). 피해 범위가 이보다 좁아도 이만큼은 보인다.
const MIN_WIDTH: float = 6.0
## 길을 그리는 마디(px).
const STEP: float = 2.0

var _from: Vector2
var _angle: float
var _length: float
var _half: float
var _speed: float
var _color: Color
var _time: float = 0.0


## from에서 direction 쪽으로 length(px)까지, 너비 width(px)의 길. speed(px/초)로 앞끝이 나아간다.
func setup(from: Vector2, direction: Vector2, length: float, width: float, speed: float, color: Color) -> void:
	_from = from
	_angle = direction.angle()
	_length = length
	_half = maxf(width, MIN_WIDTH) * 0.5
	_speed = maxf(speed, 1.0)
	_color = color


func _process(delta: float) -> void:
	_time += delta
	if _time > _length / _speed + LINGER:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var head: float = minf(_time * _speed, _length)
	var dark: Color = _color.darkened(0.55)
	var bright: Color = _color.lightened(0.35)
	var frame: int = int(_time * 30.0)
	draw_set_transform(_from, _angle, Vector2.ONE)
	var x: float = 0.0
	while x < head:
		var age: float = _time - x / _speed
		var fade: float = 1.0 - age / LINGER
		var step: int = int(x / STEP)
		# 엷어질 때는 마디를 엇갈려 빼서 점점이 흩어진다.
		if fade > 0.0 and not (fade < 0.45 and (step + frame) % 2 == 0):
			var half: float = _half * (0.75 + 0.25 * fade)
			draw_rect(Rect2(x, -half, STEP, half * 2.0), Color(dark, 0.8 * fade))
			draw_rect(Rect2(x, -half * 0.6, STEP, half * 1.2), Color(_color, fade))
			draw_rect(Rect2(x, -half * 0.2, STEP, maxf(half * 0.4, 1.0)), Color(bright, 0.7 * fade))
			# 앞끝 가까이는 밝은 속줄기.
			if head - x < 60.0:
				draw_rect(Rect2(x, -0.5, STEP, 1.0), Color(Color.WHITE, fade * (1.0 - (head - x) / 60.0)))
			# 가장자리로 튄 방울 (자리마다 정해져 있다).
			var h: int = hash(step * 7919) % 23
			if h < 3:
				var side: float = -1.0 if h == 0 else 1.0
				draw_rect(Rect2(x, side * (half + 1.0 + float(h)), 1.0, 1.0), Color(_color, fade))
		x += STEP
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
