class_name UiStyle
extends RefCounted
## 디펜스 UI 틀의 색과 막대 그리기 (docs/art/defense_battlefield.md 3절의 UI 경사). [임시]
## 9분할 그림(쇠판, 단추, 홈, 빛나는 칸)은 tools/ui_frame/build.gd가 그리고 theme.tres가 쓴다.
## 여기는 코드로 그리는 막대(체력, 성벽 내구도)와 테두리만 둔다. 좌표는 640x360 기준 px.

const IRON_DEEP: Color = Color("0c0a10")
const IRON_0: Color = Color("121016")
const IRON_1: Color = Color("1e1b22")
const IRON_2: Color = Color("2e2a33")
const BRONZE_0: Color = Color("4a3620")
const BRONZE_1: Color = Color("7a5a32")
const BRONZE_2: Color = Color("b08a52")
const BRONZE_3: Color = Color("d8b878")
const PARCHMENT: Color = Color("e6d6b0")
const PARCHMENT_DIM: Color = Color("a89a7c")

## 막대 색 경사: [가장 어두움(아래 끝), 중간, 밝음, 맨 위 빛줄]. [임시]
## 영웅 체력: 채도 낮춘 숲빛 초록 (단색 밝은 초록은 쓰지 않는다).
const RAMP_HP: Array[Color] = [Color("1f3318"), Color("3a5e26"), Color("5a8436"), Color("8fb55a")]
## 체력이 30%보다 적을 때: 피 경사.
const RAMP_HP_LOW: Array[Color] = [Color("3a0d10"), Color("5c1517"), Color("80221f"), Color("b8503a")]
## 보호막: 차가운 쇠빛.
const RAMP_SHIELD: Array[Color] = [Color("5e6e7a"), Color("9aaab4"), Color("c8d4da"), Color("eef4f6")]
## 성벽 내구도: 청동 경사. 30%보다 적으면 불빛 경사.
const RAMP_WALL: Array[Color] = [BRONZE_0, BRONZE_1, BRONZE_2, BRONZE_3]
const RAMP_WALL_LOW: Array[Color] = [Color("5c1a0c"), Color("a8381a"), Color("e2672a"), Color("f5a547")]
## 이보다 적으면 _LOW 경사를 쓴다.
const LOW_RATIO: float = 0.3


## 안으로 파인 어두운 홈: 위·왼쪽이 그늘, 아래·오른쪽 가장자리에 옅은 빛. 안쪽 칸(막대가 들어갈 곳)을 돌려준다.
static func draw_groove(ci: CanvasItem, rect: Rect2) -> Rect2:
	ci.draw_rect(rect, IRON_0)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 1.0)), IRON_DEEP)
	ci.draw_rect(Rect2(rect.position, Vector2(1.0, rect.size.y)), IRON_DEEP)
	ci.draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - 1.0), Vector2(rect.size.x, 1.0)), IRON_2)
	ci.draw_rect(Rect2(rect.position + Vector2(rect.size.x - 1.0, 0.0), Vector2(1.0, rect.size.y)), IRON_2)
	return rect.grow(-1.0)


## 색 경사 막대: 위 1px 빛줄, 위 절반 밝음, 아래 절반 중간, 아래 1px 그늘, 오른쪽 끝 1px 그늘.
## from부터 비율만큼 채운다 (from, ratio는 0~1, 칸 너비에 대한 비율).
static func draw_ramp_bar(ci: CanvasItem, inner: Rect2, from: float, ratio: float, ramp: Array[Color]) -> void:
	var x0: float = roundf(inner.position.x + inner.size.x * clampf(from, 0.0, 1.0))
	var x1: float = roundf(inner.position.x + inner.size.x * clampf(from + ratio, 0.0, 1.0))
	var w: float = x1 - x0
	if w <= 0.0:
		return
	var y: float = inner.position.y
	var h: float = inner.size.y
	var upper: float = maxf(floorf((h - 2.0) * 0.5), 0.0)
	ci.draw_rect(Rect2(x0, y, w, h), ramp[1])
	ci.draw_rect(Rect2(x0, y, w, 1.0), ramp[3])
	ci.draw_rect(Rect2(x0, y + 1.0, w, upper), ramp[2])
	ci.draw_rect(Rect2(x0, y + h - 1.0, w, 1.0), ramp[0])
	if w >= 3.0:
		ci.draw_rect(Rect2(x1 - 1.0, y, 1.0, h), ramp[0])


## 청동 틀 (바깥 1px 어두운 청동, 그 안 1px 밝은 청동, 아래·오른쪽은 중간 청동). rect 바깥으로 2px 그린다.
static func draw_bronze_frame(ci: CanvasItem, rect: Rect2) -> void:
	draw_edges(ci, rect.grow(2.0), BRONZE_0, BRONZE_0)
	draw_edges(ci, rect.grow(1.0), BRONZE_2, BRONZE_1)


## 영웅 한 명 묶음의 바탕 카드: 모서리를 1px 깎은 둥근 판, 청동 어둠 테두리 + 위쪽 옅은 빛줄. [임시]
const CARD_FILL: Color = Color("252129")
const CARD_TOP: Color = Color("332e38")


static func draw_card(ci: CanvasItem, r: Rect2) -> void:
	_draw_cut_rect(ci, r, BRONZE_0)
	var inner: Rect2 = r.grow(-1.0)
	_draw_cut_rect(ci, inner, CARD_FILL)
	ci.draw_rect(Rect2(inner.position + Vector2(1.0, 0.0), Vector2(inner.size.x - 2.0, 1.0)), CARD_TOP)


## 네 모서리 1px을 깎은 사각형 (픽셀 둥근 모서리).
static func _draw_cut_rect(ci: CanvasItem, r: Rect2, color: Color) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(1.0, 0.0), Vector2(r.size.x - 2.0, r.size.y)), color)
	ci.draw_rect(Rect2(r.position + Vector2(0.0, 1.0), Vector2(r.size.x, r.size.y - 2.0)), color)


## 둥근 모서리 작은 표(자동 토글 등)에 쓰는 납작한 상자. 픽셀이 번지지 않게 anti_aliasing은 끈다.
static func flat_box(bg: Color, border: Color, radius: int = 2) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = false
	box.content_margin_left = 2.0
	box.content_margin_right = 2.0
	return box


## 1px 테두리: 위·왼쪽은 light, 아래·오른쪽은 dark (픽셀 칸에 맞게 채운 사각형으로 그린다).
static func draw_edges(ci: CanvasItem, r: Rect2, light: Color, dark: Color) -> void:
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1.0)), light)
	ci.draw_rect(Rect2(r.position, Vector2(1.0, r.size.y)), light)
	ci.draw_rect(Rect2(r.position + Vector2(0.0, r.size.y - 1.0), Vector2(r.size.x, 1.0)), dark)
	ci.draw_rect(Rect2(r.position + Vector2(r.size.x - 1.0, 0.0), Vector2(1.0, r.size.y)), dark)
