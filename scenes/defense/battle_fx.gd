class_name BattleFx
## 디펜스 "실제 전장" 연출에서 함께 쓰는 작은 그리기 (docs/art/defense_battlefield.md 4-2). 값은 모두 [임시].

## 발밑 그림자 색 (문서 3장: 바닥에 지는 그림자 #0c0a14, 알파 0.40~0.50).
const SHADOW_COLOR: Color = Color(0.047, 0.039, 0.078, 0.44)
## 그림자 타원: 몸 크기에 대한 가로 반지름 비율, 세로는 가로의 비율.
const SHADOW_WIDTH_RATE: float = 0.55
const SHADOW_FLAT: float = 0.32

static var _unit_ellipse: PackedVector2Array = PackedVector2Array()


## feet(발밑)를 가운데로 한 타원 그림자. 가장자리 1px은 반만 진하게 해서 계단이 덜 보이게 한다.
static func draw_shadow(canvas: CanvasItem, feet: Vector2, half_width: float, alpha_rate: float = 1.0) -> void:
	if _unit_ellipse.is_empty():
		for i: int in 16:
			var a: float = TAU * i / 16.0
			_unit_ellipse.append(Vector2(cos(a), sin(a)))
	var half_height: float = maxf(half_width * SHADOW_FLAT, 1.5)
	var color: Color = Color(SHADOW_COLOR, SHADOW_COLOR.a * alpha_rate)
	canvas.draw_colored_polygon(_ellipse(feet, half_width, half_height), Color(color, color.a * 0.5))
	canvas.draw_colored_polygon(_ellipse(feet, half_width - 1.0, half_height - 0.7), color)


static func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in _unit_ellipse:
		points.append(center + Vector2(p.x * rx, p.y * ry))
	return points
