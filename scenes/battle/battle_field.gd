extends Node2D
## 탐색 전투의 배경 (임시 그림): 하늘과 풀밭. 스킬바(아래 56px) 위가 전장이다.

const SCREEN: Vector2 = Vector2(640, 304)
const HORIZON_Y: float = 96.0
const COLOR_SKY: Color = Color(0.42, 0.6, 0.78)
const COLOR_FAR: Color = Color(0.32, 0.46, 0.34)
const COLOR_GRASS: Color = Color(0.36, 0.55, 0.3)
const COLOR_GRASS_DARK: Color = Color(0.31, 0.49, 0.26)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(SCREEN.x, HORIZON_Y)), COLOR_SKY)
	draw_rect(Rect2(0, HORIZON_Y - 10.0, SCREEN.x, 10.0), COLOR_FAR)
	draw_rect(Rect2(0, HORIZON_Y, SCREEN.x, SCREEN.y - HORIZON_Y), COLOR_GRASS)
	# 풀밭 무늬 (항상 같은 자리).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in 90:
		var p: Vector2 = Vector2(rng.randf_range(0, SCREEN.x), rng.randf_range(HORIZON_Y + 4.0, SCREEN.y))
		draw_rect(Rect2(p.round(), Vector2(3, 1)), COLOR_GRASS_DARK)
