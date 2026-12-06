class_name FortressArt
## 성채(디펜스 장소) 그림. 디펜스 전장(Battlefield)과 탐색 맵(ExploreMap, place_scale배로 줄여서)이 같은 그림을 쓴다.
## 좌표는 디펜스 화면 640x360 기준 (Battlefield의 FOREST_TOP, FIELD_TOP, WALL_TOP, WALL_BOTTOM).
## 성벽 타일은 assets/tiles/fortress/sheet.png (tools/fortress_tiles/build.js가 만든다),
## 숲과 들판은 메르카나의 숲 타일 그림(ForestTiles)의 나무와 풀 색을 쓴다.

const SHEET: Texture2D = preload("res://assets/tiles/fortress/sheet.png")
## 타일 자리 (tools/fortress_tiles/build.js와 같아야 한다).
const SHEET_PARAPET: Rect2i = Rect2i(0, 0, 16, 12)
const SHEET_WALKWAY: Rect2i = Rect2i(16, 0, 32, 34)
const SHEET_INNER: Rect2i = Rect2i(48, 0, 16, 10)
const SHEET_LADDER: Rect2i = Rect2i(64, 0, 12, 5)
const SHEET_TORCH: Array[Rect2i] = [Rect2i(76, 0, 6, 12), Rect2i(82, 0, 6, 12)]
const SHEET_BANNER: Rect2i = Rect2i(88, 0, 10, 22)
const SHEET_TOWER: Rect2i = Rect2i(98, 0, 40, 92)
const SHEET_TOWER_FLAG: Array[Rect2i] = [Rect2i(138, 0, 12, 18), Rect2i(150, 0, 12, 18)]

## 성벽 세로 배치: 흉벽 12px, 통로 34px, 안쪽 벽 10px (WALL_TOP 248 ~ WALL_BOTTOM 304).
const PARAPET_HEIGHT: int = 12
const WALKWAY_HEIGHT: int = 34
## [임시] 횃불을 꽂는 흉벽 돌출부의 가로 위치 (영웅 자리 사이).
const TORCH_X: Array[int] = [162, 274, 354, 466]
## 성벽 양 끝의 탑 (사용자 요청): 왼쪽 끝 x. 사다리(14, 626)의 안쪽, 첫·끝 영웅 자리(112, 528)의 바깥이다.
## 탑은 성벽보다 TOWER_RISE px 앞(몬스터 쪽)으로 나와 있고, 통로 높이는 옆이 트여 영웅이 그대로 지나간다.
const TOWER_X: Array[int] = [24, 576]
const TOWER_RISE: int = 30
## [임시] 안쪽 벽에 거는 깃발의 가로 중심. 디펜스 화면에서는 스킬바에 가려지고 탐색 맵에서 보인다.
const BANNER_X: Array[int] = [168, 472]

## 숲 줄: 나무 발 높이 간격과 가로 간격 (px).
const FOREST_ROW_STEP: int = 13
const FOREST_TREE_STEP: int = 19


static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


## 위쪽 숲 (몬스터가 나오는 곳): 풀밭 위에 숲 타일 그림의 나무를 빽빽하게, 위 줄부터 그려 아래 줄이 앞에 온다.
static func draw_forest(canvas: CanvasItem) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	canvas.draw_rect(Rect2(0, Battlefield.FOREST_TOP, width, Battlefield.FIELD_TOP - Battlefield.FOREST_TOP), ForestTiles.GRASS)
	var row: int = 0
	for feet_y: int in range(Battlefield.FOREST_TOP + 12, Battlefield.FIELD_TOP + 4, FOREST_ROW_STEP):
		var shift: int = (row % 2) * 6
		for x: int in range(-8 + shift, width + 8, FOREST_TREE_STEP):
			var h: int = _hash(x, feet_y)
			var tree: Rect2i = ForestTiles.TREES[h % ForestTiles.TREES.size()]
			var foot: Vector2 = Vector2(x + (h >> 5) % 5 - 2, feet_y + (h >> 9) % 3)
			canvas.draw_texture_rect_region(ForestTiles.SHEET,
					Rect2(foot - Vector2(tree.size.x * 0.5, tree.size.y).round(), tree.size), tree)
		row += 1


## 들판: 숲 타일 그림의 풀밭 (풀 포기와 작은 꽃).
static func draw_field(canvas: CanvasItem) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	var top: int = Battlefield.FIELD_TOP
	var tile: int = Battlefield.TILE
	canvas.draw_rect(Rect2(0, top, width, Battlefield.WALL_TOP - top), ForestTiles.GRASS)
	for y: int in range(top, Battlefield.WALL_TOP, tile):
		for x: int in range(0, width, tile):
			var h: int = _hash(x, y, 7)
			for i: int in 1 + h % 2:
				var dot: int = _hash(x, y, 11 + i)
				var tuft: Vector2 = Vector2(x + dot % 12 + 1, y + (dot >> 5) % 10 + 3)
				var color: Color = ForestTiles.GRASS_DARK if i == 0 else ForestTiles.GRASS_LIGHT
				canvas.draw_rect(Rect2(tuft, Vector2(1, 2)), color)
				canvas.draw_rect(Rect2(tuft + Vector2(2, -1), Vector2(1, 3)), color)
			if h % 23 == 0:
				var spot: Vector2 = Vector2(x + (h >> 3) % 10 + 2, y + (h >> 6) % 10 + 3)
				canvas.draw_rect(Rect2(spot, Vector2(2, 2)), ForestTiles.FLOWERS[(h >> 2) % ForestTiles.FLOWERS.size()])


## 성벽: 흉벽(위쪽 가장자리) → 판석 통로 → 안쪽 벽돌 면. 양 끝에 탑, 흉벽 돌출부에 횃불, 안쪽 벽에 깃발.
static func draw_wall(canvas: CanvasItem, time: float) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	var top: int = Battlefield.WALL_TOP
	var walk_top: int = top + PARAPET_HEIGHT
	var inner_top: int = walk_top + WALKWAY_HEIGHT
	for x: int in range(0, width, SHEET_WALKWAY.size.x):
		canvas.draw_texture_rect_region(SHEET, Rect2(x, walk_top, SHEET_WALKWAY.size.x, WALKWAY_HEIGHT), SHEET_WALKWAY)
	for x: int in range(0, width, SHEET_PARAPET.size.x):
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, top), SHEET_PARAPET.size), SHEET_PARAPET)
	for x: int in range(0, width, SHEET_INNER.size.x):
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, inner_top), SHEET_INNER.size), SHEET_INNER)
	for x: int in BANNER_X:
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x - SHEET_BANNER.size.x * 0.5, inner_top + 1), SHEET_BANNER.size), SHEET_BANNER)
	for i: int in TOWER_X.size():
		var tower: Vector2 = Vector2(TOWER_X[i], top - TOWER_RISE)
		canvas.draw_texture_rect_region(SHEET, Rect2(tower, SHEET_TOWER.size), SHEET_TOWER)
		# 탑 위 깃발 [임시]: 북쪽 흉벽 바로 안쪽에 깃대를 세운다.
		var flag: Rect2i = SHEET_TOWER_FLAG[int(time * 3.0 + i * 0.5) % 2]
		canvas.draw_texture_rect_region(SHEET, Rect2(tower + Vector2(9, -5), flag.size), flag)
	for i: int in TORCH_X.size():
		# 불꽃 두 장을 번갈아 (횃불마다 조금씩 어긋나게)
		var frame: Rect2i = SHEET_TORCH[int(time * 5.0 + i * 0.7) % 2]
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(TORCH_X[i], top - 6), frame.size), frame)


## 사다리: x를 가운데로 top부터 bottom까지 사다리 타일을 이어 붙인다. highlight(0~1)만큼 밝게 깜빡인다 (누를 곳 알림).
static func draw_ladder(canvas: CanvasItem, x: float, top: float, bottom: float, highlight: float = 0.0, highlight_color: Color = Color.WHITE) -> void:
	var w: float = SHEET_LADDER.size.x
	var y: float = top
	while y < bottom:
		var h: float = minf(SHEET_LADDER.size.y, bottom - y)
		canvas.draw_texture_rect_region(SHEET, Rect2(x - w * 0.5, y, w, h),
				Rect2(SHEET_LADDER.position, Vector2(w, h)))
		y += SHEET_LADDER.size.y
	if highlight > 0.0:
		canvas.draw_rect(Rect2(x - w * 0.5, top, w, bottom - top), Color(highlight_color, 0.55 * highlight))
