class_name ItemDropLayer
extends Node2D
## 디펜스 전장에 떨어진 아이템 표시. 몬스터가 죽은 자리에 작은 주머니가 반짝이며 남는다.
## 디펜스 중에는 줍지 않는다: 끝난 뒤 탐색에서 그 자리(칸)로 가면 줍는다.

const COLOR_BAG: Color = Color(0.62, 0.42, 0.22)
const COLOR_TIE: Color = Color(0.92, 0.78, 0.35)
const COLOR_GLOW: Color = Color(1.0, 0.92, 0.45)

var _points: Array[Vector2] = []
var _time: float = 0.0


func add_drop(point: Vector2) -> void:
	_points.append(point.round())
	queue_redraw()


func _process(delta: float) -> void:
	if _points.is_empty():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	for point: Vector2 in _points:
		draw_item_bag(self, point, _time)


## 아이템 주머니 그림 (탐색 맵에서도 같은 그림을 쓴다). point는 주머니 바닥 가운데.
static func draw_item_bag(canvas: CanvasItem, point: Vector2, time: float, scale: float = 1.0) -> void:
	var pulse: float = 0.5 + 0.5 * sin(time * TAU * 1.2)
	canvas.draw_circle(point + Vector2(0, -3) * scale, (5.0 + pulse) * scale, Color(COLOR_GLOW, 0.25 + 0.2 * pulse))
	canvas.draw_rect(Rect2(point + Vector2(-3, -5) * scale, Vector2(6, 5) * scale), COLOR_BAG)
	canvas.draw_rect(Rect2(point + Vector2(-2, -7) * scale, Vector2(4, 2) * scale), COLOR_BAG)
	canvas.draw_rect(Rect2(point + Vector2(-2, -5) * scale, Vector2(4, 1) * scale), COLOR_TIE)
