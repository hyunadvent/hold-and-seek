class_name TauntMark
extends RefCounted
## 도발에 걸린 몬스터 머리 위의 붉은 분노 표식 (사용자 요청). 디펜스와 탐색 전투 몬스터가 함께 쓴다.
## 걸리는 순간 크게 톡 튀어나왔다가(흰빛) 작아지고, 도발이 이어지는 동안 머리 위에서 까딱이며 깜빡인다.
## 도트로 직접 그린다 (몬스터가 많아도 가볍다). [임시] 모양, 색, 시간은 내가 정했다.

## 9x9 도트: 가운데를 향해 굽은 네 조각 (만화의 분노 표시). 1 = 붉은 몸, 2 = 밝은 끝.
const SHAPE: Array[String] = [
	"..2...2..",
	".21...12.",
	"21.....12",
	".........",
	".........",
	".........",
	"21.....12",
	".21...12.",
	"..2...2..",
]
const COLOR_BODY: Color = Color("ff3a2a")
const COLOR_TIP: Color = Color("ffb090")
const COLOR_EDGE: Color = Color("3a0606")
## 튀어나오는 시간(초)과 그때 가장 커지는 배율.
const POP_TIME: float = 0.3
const POP_SCALE: float = 2.0
## 흰빛으로 번쩍이는 시간(초).
const FLASH_TIME: float = 0.08


## canvas의 bottom(표식 아래 가운데)에 그린다. age: 도발에 걸린 뒤 흐른 시간(초).
static func draw(canvas: CanvasItem, bottom: Vector2, age: float) -> void:
	var scale: int = 1
	var alpha: float = 1.0
	if age < POP_TIME:
		# 빠르게 커졌다가 1배로 돌아온다.
		var u: float = age / POP_TIME
		scale = 1 + int(roundf((POP_SCALE - 1.0) * sin(u * PI)))
	else:
		# 까딱이며 은은하게 깜빡인다.
		bottom.y -= 1.0 if fmod(age, 0.8) < 0.4 else 0.0
		alpha = 0.7 + 0.3 * absf(sin(age * 3.0))
	var flash: bool = age < FLASH_TIME
	var n: int = SHAPE.size()
	var origin: Vector2 = (bottom - Vector2(n * scale * 0.5, n * scale)).round()
	# 어두운 테두리를 먼저 깔고 그 위에 몸을 그린다 (밝은 배경에서도 보이게).
	for pass_index: int in 2:
		for y: int in n:
			var row: String = SHAPE[y]
			for x: int in row.length():
				var cell: String = row[x]
				if cell == ".":
					continue
				var at: Vector2 = origin + Vector2(x * scale, y * scale)
				if pass_index == 0:
					canvas.draw_rect(Rect2(at - Vector2.ONE, Vector2(scale + 2, scale + 2)), Color(COLOR_EDGE, alpha * 0.6))
				else:
					var color: Color = Color.WHITE if flash else (COLOR_TIP if cell == "2" else COLOR_BODY)
					canvas.draw_rect(Rect2(at, Vector2(scale, scale)), Color(color, alpha))
