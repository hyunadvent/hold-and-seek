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


## 땅에 박힌 화살 색 (나무 경사, 깃은 바랜 흰색).
const ARROW_SHAFT: Color = Color("7a5c3b")
const ARROW_FLETCH: Color = Color("c8bca4")

## 핏자국 (문서 3장의 피 경사). 씨앗값으로 고정한 작은 그림 몇 가지를 처음에 한 번 만든다.
const BLOOD: Array[Color] = [Color("3a0d10"), Color("5c1517"), Color("80221f")]
const BLOOD_VARIANTS: int = 6
static var _blood: Array[ImageTexture] = []


static func blood_texture(index: int) -> ImageTexture:
	if _blood.is_empty():
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 4021
		for v: int in BLOOD_VARIANTS:
			_blood.append(ImageTexture.create_from_image(_make_blood(rng)))
	return _blood[posmod(index, _blood.size())]


## 납작한 얼룩 하나와 둘레 튄 방울 몇 개. 가운데가 어둡고 가장자리 쪽에 밝은 피가 섞인다.
static func _make_blood(rng: RandomNumberGenerator) -> Image:
	var w: int = 16
	var h: int = 9
	var image: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(w * 0.5, h * 0.5)
	var rx: float = rng.randf_range(3.5, 5.5)
	var ry: float = rx * rng.randf_range(0.42, 0.6)
	var wobble: float = rng.randf_range(0.0, TAU)
	for y: int in h:
		for x: int in w:
			var d: Vector2 = (Vector2(x + 0.5, y + 0.5) - center) / Vector2(rx, ry)
			var r: float = d.length() + 0.18 * sin(atan2(d.y, d.x) * 3.0 + wobble)
			if r > 1.0:
				continue
			var color: Color = BLOOD[0] if r < 0.45 else (BLOOD[1] if r < 0.85 or rng.randf() < 0.5 else BLOOD[2])
			image.set_pixel(x, y, Color(color, 0.85))
	for i: int in rng.randi_range(2, 4):
		var p: Vector2i = Vector2i(int(center.x + rng.randf_range(-7.0, 7.0)), int(center.y + rng.randf_range(-4.0, 4.0)))
		if p.x >= 0 and p.x < w and p.y >= 0 and p.y < h:
			image.set_pixelv(p, Color(BLOOD[rng.randi_range(1, 2)], 0.8))
	return image


## 이 노드가 들어 있는 디펜스 전장 (없으면 null).
static func find_battlefield(node: Node) -> Battlefield:
	var n: Node = node
	while n != null:
		if n is Battlefield:
			return n
		n = n.get_parent()
	return null


static func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in _unit_ellipse:
		points.append(center + Vector2(p.x * rx, p.y * ry))
	return points
