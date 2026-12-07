class_name BattleFx
## 디펜스 "실제 전장" 연출에서 함께 쓰는 작은 그리기 (docs/art/defense_battlefield.md 4-2). 값은 모두 [임시].

## 바닥에 지는 그림자 색 (문서 3장: #0c0a14, 알파 0.40~0.50). 방책 그림자 등에도 쓴다.
const SHADOW_COLOR: Color = Color(0.047, 0.039, 0.078, 0.44)
## 그림이 없는 몬스터의 그림자 가로 반지름 = 몸 크기 x 이 비율.
const SHADOW_WIDTH_RATE: float = 0.55
## 발밑 그림자 그림 (도트 작업 세션, assets/tiles/battlefield/shadows.png): 작음·보통·큼, 기준점은 칸 가운데 = 발 자리.
const SHADOWS: Texture2D = preload("res://assets/tiles/battlefield/shadows.png")
const SHADOW_RECTS: Array[Rect2] = [Rect2(0, 0, 14, 5), Rect2(14, 0, 24, 8), Rect2(38, 0, 44, 13)]
## 쓰러진 자리에 남기는 핏자국 가짓수 (Battlefield가 피 장식 셋과 좌우 뒤집기로 고른다).
const BLOOD_VARIANTS: int = 6


## feet(발밑)를 가운데로 한 그림자. 가로 반지름에 가장 가까운 그림을 고른다. 큼보다 크면(보스) 그만큼 늘려 그린다.
static func draw_shadow(canvas: CanvasItem, feet: Vector2, half_width: float, alpha_rate: float = 1.0) -> void:
	var index: int = 0 if half_width <= 9.5 else (1 if half_width <= 16.0 else 2)
	var src: Rect2 = SHADOW_RECTS[index]
	var size: Vector2 = src.size
	if index == 2 and half_width > src.size.x * 0.5 + 2.0:
		size *= half_width / (src.size.x * 0.5)
	size = size.round()
	canvas.draw_texture_rect_region(SHADOWS, Rect2((feet - size * 0.5).round(), size), src, Color(1, 1, 1, alpha_rate))


## 이 노드가 들어 있는 디펜스 전장 (없으면 null).
static func find_battlefield(node: Node) -> Battlefield:
	var n: Node = node
	while n != null:
		if n is Battlefield:
			return n
		n = n.get_parent()
	return null
