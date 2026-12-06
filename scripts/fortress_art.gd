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
const SHEET_TORCH: Array[Rect2i] = [Rect2i(76, 0, 6, 12), Rect2i(82, 0, 6, 12)]
const SHEET_BANNER: Rect2i = Rect2i(88, 0, 10, 22)
const SHEET_TOWER_FLAG: Array[Rect2i] = [Rect2i(138, 0, 12, 18), Rect2i(150, 0, 12, 18)]
const SHEET_CORNER_TOWER: Rect2i = Rect2i(0, 92, 48, 58)
const SHEET_WEST_WALL: Rect2i = Rect2i(48, 92, 32, 16)
const SHEET_EAST_WALL: Rect2i = Rect2i(80, 92, 32, 16)
const SHEET_SOUTH_WALL: Rect2i = Rect2i(112, 92, 16, 66)
const SHEET_GATE_TOWER: Rect2i = Rect2i(128, 92, 28, 40)
const SHEET_CASTLE: Rect2i = Rect2i(0, 160, 288, 184)
## 무너진 성: 튜토리얼 성채(잃어버린 수도)의 낡고 부서진 성 (사용자 요청) [임시].
const SHEET_CASTLE_RUINED: Rect2i = Rect2i(288, 160, 288, 184)
## 낡고 부서진 성벽 조각 (튜토리얼 성채, 사용자 요청) [임시]. 조각마다 2~3장이고, 칸마다 멀쩡한 조각과 섞어 고른다 (RUINED_RATE).
const SHEET_PARAPET_RUINED: Array[Rect2i] = [Rect2i(0, 344, 16, 12), Rect2i(16, 344, 16, 12), Rect2i(32, 344, 16, 12)]
const SHEET_WALKWAY_RUINED: Array[Rect2i] = [Rect2i(48, 344, 32, 34), Rect2i(80, 344, 32, 34)]
const SHEET_INNER_RUINED: Array[Rect2i] = [Rect2i(112, 344, 16, 10), Rect2i(128, 344, 16, 10)]
const SHEET_WEST_WALL_RUINED: Array[Rect2i] = [Rect2i(144, 344, 32, 16), Rect2i(176, 344, 32, 16)]
const SHEET_EAST_WALL_RUINED: Array[Rect2i] = [Rect2i(208, 344, 32, 16), Rect2i(240, 344, 32, 16)]
const SHEET_SOUTH_WALL_RUINED: Array[Rect2i] = [Rect2i(272, 344, 16, 66), Rect2i(288, 344, 16, 66)]
const SHEET_CORNER_TOWER_RUINED: Rect2i = Rect2i(304, 344, 48, 58)
const SHEET_GATE_TOWER_RUINED: Rect2i = Rect2i(352, 344, 28, 40)
const SHEET_BANNER_TORN: Rect2i = Rect2i(380, 344, 10, 22)
## [임시] 낡은 성채에서 낡은 조각을 쓰는 칸의 비율 (%).
const RUINED_RATE: int = 60
## 안뜰 물건 (사용자 요청: 성벽과 성 사이에 성 안의 여러 물건) [임시] 그림.
const SHEET_CART: Rect2i = Rect2i(0, 410, 28, 18)
const SHEET_WATER_BARREL: Rect2i = Rect2i(28, 410, 10, 13)
const SHEET_BARREL_LYING: Rect2i = Rect2i(38, 410, 14, 6)
const SHEET_TROUGH: Rect2i = Rect2i(52, 410, 24, 9)
const SHEET_WEAPON_RACK: Rect2i = Rect2i(76, 410, 24, 16)
const SHEET_CRATE: Rect2i = Rect2i(100, 410, 12, 12)
const SHEET_CRATE_BROKEN: Rect2i = Rect2i(112, 410, 12, 12)
const SHEET_SACKS: Rect2i = Rect2i(124, 410, 16, 10)
const SHEET_HAY: Rect2i = Rect2i(140, 410, 18, 11)
const SHEET_RUBBLE: Rect2i = Rect2i(158, 410, 22, 12)
const SHEET_RUBBLE_SMALL: Rect2i = Rect2i(180, 410, 12, 7)

## 성벽 세로 배치: 흉벽 12px, 통로 34px, 안쪽 벽 10px (WALL_TOP 248 ~ WALL_BOTTOM 304).
const PARAPET_HEIGHT: int = 12
const WALKWAY_HEIGHT: int = 34
## [임시] 횃불을 꽂는 흉벽 돌출부의 가로 위치 (영웅 자리 사이).
const TORCH_X: Array[int] = [162, 274, 354, 466]
## 사각형 성채 (디펜스 화면 좌표). 북쪽 성벽에서 남쪽 성벽 바깥까지 탐색 맵 8칸(사용자 지정) = 8 x 32 / place_scale(0.625) ≈ 410px.
const FORTRESS_BOTTOM: int = 656
## 서·동쪽 성벽 두께, 남쪽 성벽 위끝 (남쪽 성벽 56px + 바깥 벽돌 면 10px가 FORTRESS_BOTTOM 넘어 666까지).
const SIDE_WALL: int = 32
const SOUTH_WALL_TOP: int = 600
## 남쪽 성문 (트인 곳, 가운데). 후퇴 길이 이 문으로 나간다.
const GATE_LEFT: int = 288
const GATE_RIGHT: int = 352
## 네 귀퉁이 탑의 왼쪽 위 (48x48 꼭대기 + 남쪽 면). 사다리(52, 588)는 북쪽 두 탑 바로 안쪽에 걸친다.
const CORNER_TOWERS: Array[Vector2] = [Vector2(-8, 236), Vector2(600, 236), Vector2(-8, 592), Vector2(600, 592)]
## [임시] 안뜰 가운데의 성 (왼쪽 위). 후퇴 길(서쪽 성벽 안쪽 → 성 남쪽 → 성문)을 막지 않는다.
const CASTLE_X: int = 176
const CASTLE_Y: int = 336
## 탐색 맵에서 막는 곳 (사용자 요청: 성벽과 성 칸은 막고 성문으로만 드나든다). 칸 가운데가 이 안에 있으면 막힌다.
## 성벽: 북쪽 성벽과 북쪽 두 탑, 서·동쪽 성벽, 남쪽 성벽의 성문 왼쪽·오른쪽 (모서리 탑·성문 탑 포함).
## 사다리 칸(성벽 바로 앞 들판)과 안뜰로 내려간 칸, 성문(GATE_LEFT~GATE_RIGHT)은 트여 있다.
const BLOCK_WALLS: Array[Rect2] = [
	Rect2(-8, 248, 656, 56),
	Rect2(-8, 236, 48, 12),
	Rect2(600, 236, 48, 12),
	Rect2(-8, 304, 40, 296),
	Rect2(608, 304, 40, 296),
	Rect2(-8, 592, GATE_LEFT + 8, 74),
	Rect2(GATE_RIGHT, 592, 648 - GATE_RIGHT, 74),
]
const BLOCK_CASTLE: Rect2 = Rect2(CASTLE_X, CASTLE_Y, 288, 184)
## 그림 전체가 차지하는 곳 (흉벽 위 깃발·횃불부터 남쪽 성벽 바깥 면까지). 탐색 맵이 이 안의 맵 물체를 그리지 않는다.
const FOOTPRINT: Rect2 = Rect2(-8, 222, 656, 444)
## 사다리 꼭지 둘의 간격 (가운데에서 좌우로).
const LADDER_TIP_GAP: float = 4.0
const COLOR_LADDER_WOOD: Color = Color("8a5a2b")
const COLOR_LADDER_LIGHT: Color = Color("c98a4b")
const COLOR_LADDER_OUTLINE: Color = Color("293d47")
## [임시] 안뜰 다진 흙과 판석 길.
const COLOR_COURTYARD: Color = Color("cdb084")
const COLOR_COURTYARD_DARK: Color = Color("b39466")
const COLOR_PATH: Color = Color("b8ada3")
const COLOR_PATH_SEAM: Color = Color("7a7a66")
## [임시] 안쪽 벽에 거는 깃발의 가로 중심. 디펜스 화면에서는 스킬바에 가려지고 탐색 맵에서 보인다.
const BANNER_X: Array[int] = [168, 472]
## [임시] 안뜰 물건 자리 ([그림, 왼쪽 위], 디펜스 화면 좌표, 그리는 순서 = 위에서 아래). 두 성채 모두.
## 성(176~464, 336~520)과 후퇴 길(서쪽 성벽 안쪽 x 80까지, 성 남쪽 y 527~579의 x 330까지, 성문 길)을 비웠다.
## 물건은 지나가는 것을 막지 않는다 (탐색 맵 칸보다 작다).
const COURTYARD_PROPS: Array = [
	[SHEET_WATER_BARREL, Vector2(152, 312)], [SHEET_WATER_BARREL, Vector2(162, 317)],
	[SHEET_CART, Vector2(98, 316)], [SHEET_HAY, Vector2(130, 322)],
	[SHEET_WEAPON_RACK, Vector2(498, 316)], [SHEET_WEAPON_RACK, Vector2(526, 316)],
	[SHEET_CRATE, Vector2(572, 322)], [SHEET_CRATE, Vector2(566, 334)], [SHEET_CRATE, Vector2(579, 334)],
	[SHEET_WATER_BARREL, Vector2(124, 366)], [SHEET_TROUGH, Vector2(94, 372)],
	[SHEET_CART, Vector2(520, 398)],
	[SHEET_SACKS, Vector2(100, 420)], [SHEET_CRATE, Vector2(130, 428)], [SHEET_CRATE, Vector2(143, 434)],
	[SHEET_WATER_BARREL, Vector2(560, 438)], [SHEET_WATER_BARREL, Vector2(571, 443)], [SHEET_TROUGH, Vector2(480, 450)],
	[SHEET_WEAPON_RACK, Vector2(92, 470)], [SHEET_WEAPON_RACK, Vector2(120, 470)], [SHEET_HAY, Vector2(540, 480)],
	[SHEET_SACKS, Vector2(500, 518)],
	[SHEET_WATER_BARREL, Vector2(420, 558)], [SHEET_WATER_BARREL, Vector2(431, 563)], [SHEET_CRATE, Vector2(470, 566)],
	[SHEET_CRATE, Vector2(575, 560)],
]
## [임시] 낡은 성채에만 더 놓는 것: 무너진 돌 더미, 부서진 상자, 누운 통.
const RUINED_PROPS: Array = [
	[SHEET_RUBBLE, Vector2(238, 308)], [SHEET_RUBBLE_SMALL, Vector2(410, 312)], [SHEET_RUBBLE, Vector2(580, 404)],
	[SHEET_RUBBLE_SMALL, Vector2(150, 498)], [SHEET_BARREL_LYING, Vector2(538, 548)], [SHEET_CRATE_BROKEN, Vector2(492, 560)],
	[SHEET_RUBBLE_SMALL, Vector2(382, 582)], [SHEET_RUBBLE_SMALL, Vector2(590, 540)],
]

## 숲 줄: 나무 발 높이 간격과 가로 간격 (px).
const FOREST_ROW_STEP: int = 11
const FOREST_TREE_STEP: int = 15


static func _hash(x: int, y: int, salt: int = 0) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


## 숲 아래 가장자리 (사용자 요청: 일자로 끊기지 않게, 숲이 덜 보이게 위로): 나무 발이 이 높이까지 온다.
## 크기가 다른 물결 셋을 겹쳐 숲이 들판 쪽으로 불쑥 나오거나 들어간다. [임시] 높이 FIELD_TOP - 32, 물결 폭 ±약 9px.
static func forest_edge_y(x: float) -> float:
	return Battlefield.FIELD_TOP - 32.0 + 4.5 * sin(x * 0.019 + 1.3) + 3.0 * sin(x * 0.053 + 0.4) + 1.5 * sin(x * 0.131 + 2.2)


## 숲 속 길 (사용자 요청: 나무 사이사이 길처럼 벌어진 곳): 나무가 없는 좁은 틈이 숲 위에서 가장자리까지 비스듬히 내려오고,
## 들판 쪽으로 갈수록 넓어진다. [임시] 길마다 [가장자리에서의 가로 자리, 기울기(위로 1px 갈 때 옆으로 가는 px)].
const FOREST_PATHS: Array[Vector2] = [
	Vector2(58.0, 0.55), Vector2(150.0, -0.7), Vector2(246.0, 0.35),
	Vector2(338.0, -0.5), Vector2(430.0, 0.75), Vector2(520.0, -0.4), Vector2(600.0, 0.6),
]
## [임시] 길 반 폭: 숲 맨 위에서 FOREST_PATH_HALF_TOP, 아래로 1px마다 FOREST_PATH_WIDEN씩 넓어진다.
const FOREST_PATH_HALF_TOP: float = 2.0
const FOREST_PATH_WIDEN: float = 0.16


## 그 높이에서 길 가운데의 가로 자리 (조금씩 구불거린다).
static func forest_path_x(path: Vector2, y: float) -> float:
	var up: float = Battlefield.FIELD_TOP - 32.0 - y
	return path.x + path.y * up + 3.0 * sin(y * 0.11 + path.x * 0.013)


## 그 점이 가장 가까운 길 가장자리에서 얼마나 떨어졌는지 (음수면 길 안).
static func forest_path_gap(point: Vector2) -> float:
	var half: float = FOREST_PATH_HALF_TOP + maxf(point.y - Battlefield.FOREST_TOP, 0.0) * FOREST_PATH_WIDEN
	var best: float = INF
	for path: Vector2 in FOREST_PATHS:
		best = minf(best, absf(point.x - forest_path_x(path, point.y)) - half)
	return best


## 그 점(발 자리)이 나무에 가려지는 숲 속인지 (길 위는 숲이 아니다). 숲 속의 지상 몬스터는 보이지 않는다 (Monster).
static func is_in_forest(point: Vector2) -> bool:
	return point.y < forest_edge_y(point.x) and forest_path_gap(point) > 0.0


## 위쪽 숲 (몬스터가 나오는 곳): 숲 타일 그림의 나무를 빽빽하게, 위 줄부터 그려 아래 줄이 앞에 온다.
## 들판(draw_field)을 먼저 그린 뒤 그린다 (가장자리 나무가 들판 위로 나오므로).
## 줄마다 가로로 엇갈리고 나무마다 조금씩 비켜 서서 줄지어 심은 것처럼 보이지 않게 한다.
## 아래 가장자리(forest_edge_y)는 구불구불하고, 가장자리 가까이는 듬성듬성하며, 그 앞 들판에 나무가 드문드문 나와 선다.
## 길(FOREST_PATHS) 위에는 나무를 세우지 않는다 (나무 그림 폭의 30%만큼 더 비운다).
static func draw_forest(canvas: CanvasItem) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	canvas.draw_rect(Rect2(0, Battlefield.FOREST_TOP, width, Battlefield.FIELD_TOP - Battlefield.FOREST_TOP), ForestTiles.GRASS)
	var row: int = 0
	for feet_y: int in range(Battlefield.FOREST_TOP + 3, Battlefield.FIELD_TOP + 28, FOREST_ROW_STEP):
		var shift: int = _hash(row, 5, 3) % FOREST_TREE_STEP
		for x: int in range(-12 + shift, width + 12, FOREST_TREE_STEP):
			var h: int = _hash(x, feet_y)
			var foot: Vector2 = Vector2(x + (h >> 5) % 9 - 4, feet_y + (h >> 9) % 5 - 2)
			var edge: float = forest_edge_y(foot.x)
			var tree: Rect2i = ForestTiles.TREES[h % ForestTiles.TREES.size()]
			if forest_path_gap(foot) < tree.size.x * 0.3:
				continue
			if foot.y > edge + 2.0:
				# 숲 앞 들판: 가장자리에서 24px 안쪽에 가끔 작은 나무가 혼자 선다.
				if foot.y > edge + 24.0 or (h >> 13) % 100 >= 7:
					continue
				tree = ForestTiles.PINE_SMALL if (h >> 3) % 2 == 0 else ForestTiles.TREE_OAK
			elif foot.y > edge - 6.0 and (h >> 13) % 100 < 20:
				continue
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


## 성채 전체 (사용자 요청: 위에서 보면 사각형이고 안쪽은 성): 북쪽 성벽(디펜스에서 영웅이 서는 곳) + 서·동·남쪽 성벽,
## 네 귀퉁이 탑, 남쪽 성문과 성문 탑, 안뜰과 가운데의 성. 디펜스 화면에서는 북쪽 성벽 아래가 스킬바에 가려진다.
## ruined면 낡은 성채로 그린다 (튜토리얼 성채): 무너진 성, 낡고 부서진 성벽과 탑, 찢어진 깃발, 안뜰의 돌 더미.
static func draw_wall(canvas: CanvasItem, time: float, ruined: bool = false) -> void:
	_draw_courtyard(canvas)
	var castle: Rect2i = SHEET_CASTLE_RUINED if ruined else SHEET_CASTLE
	canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(CASTLE_X, CASTLE_Y), castle.size), castle)
	_draw_props(canvas, ruined)
	_draw_side_walls(canvas, ruined)
	_draw_south_wall(canvas, ruined)
	_draw_north_wall(canvas, time, ruined)
	var tower_rect: Rect2i = SHEET_CORNER_TOWER_RUINED if ruined else SHEET_CORNER_TOWER
	for i: int in CORNER_TOWERS.size():
		var tower: Vector2 = CORNER_TOWERS[i]
		canvas.draw_texture_rect_region(SHEET, Rect2(tower, tower_rect.size), tower_rect)
		# 탑 위 깃발 [임시]: 북쪽 흉벽 바로 안쪽에 깃대를 세운다.
		var flag: Rect2i = SHEET_TOWER_FLAG[int(time * 3.0 + i * 0.5) % 2]
		canvas.draw_texture_rect_region(SHEET, Rect2(tower + Vector2(10, -9), flag.size), flag)


## 낡은 성채면 칸마다 RUINED_RATE% 확률로 낡은 조각 중 하나를 고른다 (자리로 정해져 늘 같다).
static func _pick(intact: Rect2i, ruined_tiles: Array[Rect2i], ruined: bool, x: int, y: int, salt: int) -> Rect2i:
	if not ruined:
		return intact
	var h: int = _hash(x, y, salt)
	if h % 100 >= RUINED_RATE:
		return intact
	return ruined_tiles[(h >> 7) % ruined_tiles.size()]


## 안뜰 물건 (낡은 성채는 돌 더미 등이 더 있다).
static func _draw_props(canvas: CanvasItem, ruined: bool) -> void:
	var props: Array = COURTYARD_PROPS + RUINED_PROPS if ruined else COURTYARD_PROPS
	for prop: Array in props:
		var rect: Rect2i = prop[0]
		canvas.draw_texture_rect_region(SHEET, Rect2(prop[1], rect.size), rect)


## 북쪽 성벽: 흉벽(몬스터 쪽 가장자리) → 판석 통로 → 안쪽 벽돌 면. 흉벽 돌출부에 횃불, 안쪽 벽에 깃발.
static func _draw_north_wall(canvas: CanvasItem, time: float, ruined: bool) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	var top: int = Battlefield.WALL_TOP
	var walk_top: int = top + PARAPET_HEIGHT
	var inner_top: int = walk_top + WALKWAY_HEIGHT
	for x: int in range(0, width, SHEET_WALKWAY.size.x):
		var walkway: Rect2i = _pick(SHEET_WALKWAY, SHEET_WALKWAY_RUINED, ruined, x, walk_top, 41)
		canvas.draw_texture_rect_region(SHEET, Rect2(x, walk_top, walkway.size.x, WALKWAY_HEIGHT), walkway)
	for x: int in range(0, width, SHEET_PARAPET.size.x):
		var parapet: Rect2i = _pick(SHEET_PARAPET, SHEET_PARAPET_RUINED, ruined, x, top, 42)
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, top), parapet.size), parapet)
	for x: int in range(0, width, SHEET_INNER.size.x):
		var inner: Rect2i = _pick(SHEET_INNER, SHEET_INNER_RUINED, ruined, x, inner_top, 43)
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, inner_top), inner.size), inner)
	var banner: Rect2i = SHEET_BANNER_TORN if ruined else SHEET_BANNER
	for x: int in BANNER_X:
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x - banner.size.x * 0.5, inner_top + 1), banner.size), banner)
	for i: int in TORCH_X.size():
		# 불꽃 두 장을 번갈아 (횃불마다 조금씩 어긋나게)
		var frame: Rect2i = SHEET_TORCH[int(time * 5.0 + i * 0.7) % 2]
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(TORCH_X[i], top - 6), frame.size), frame)


## 서·동쪽 성벽: 북쪽 성벽 아래부터 남쪽 성벽까지 세로로.
static func _draw_side_walls(canvas: CanvasItem, ruined: bool) -> void:
	var x_east: int = Battlefield.SCREEN_WIDTH - SIDE_WALL
	var y: int = Battlefield.WALL_BOTTOM
	while y < SOUTH_WALL_TOP:
		var h: int = mini(SHEET_WEST_WALL.size.y, SOUTH_WALL_TOP - y)
		var west: Rect2i = _pick(SHEET_WEST_WALL, SHEET_WEST_WALL_RUINED, ruined, 0, y, 44)
		var east: Rect2i = _pick(SHEET_EAST_WALL, SHEET_EAST_WALL_RUINED, ruined, x_east, y, 45)
		canvas.draw_texture_rect_region(SHEET, Rect2(0, y, SIDE_WALL, h), Rect2(west.position, Vector2(SIDE_WALL, h)))
		canvas.draw_texture_rect_region(SHEET, Rect2(x_east, y, SIDE_WALL, h), Rect2(east.position, Vector2(SIDE_WALL, h)))
		y += SHEET_WEST_WALL.size.y


## 남쪽 성벽: 가운데에 성문(트인 곳)과 양옆 성문 탑.
static func _draw_south_wall(canvas: CanvasItem, ruined: bool) -> void:
	for x: int in range(0, Battlefield.SCREEN_WIDTH, SHEET_SOUTH_WALL.size.x):
		if x + SHEET_SOUTH_WALL.size.x > GATE_LEFT and x < GATE_RIGHT:
			continue
		var wall: Rect2i = _pick(SHEET_SOUTH_WALL, SHEET_SOUTH_WALL_RUINED, ruined, x, SOUTH_WALL_TOP, 46)
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, SOUTH_WALL_TOP), wall.size), wall)
	var gate_tower: Rect2i = SHEET_GATE_TOWER_RUINED if ruined else SHEET_GATE_TOWER
	for x: int in [GATE_LEFT - SHEET_GATE_TOWER.size.x + 4, GATE_RIGHT - 4]:
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, SOUTH_WALL_TOP - 8), gate_tower.size), gate_tower)


## 안뜰: 다진 흙바닥, 성문에서 성 문까지 판석 길.
static func _draw_courtyard(canvas: CanvasItem) -> void:
	var top: int = Battlefield.WALL_BOTTOM
	var bottom: int = FORTRESS_BOTTOM
	canvas.draw_rect(Rect2(SIDE_WALL, top, Battlefield.SCREEN_WIDTH - SIDE_WALL * 2, bottom - top), COLOR_COURTYARD)
	for y: int in range(top, bottom, 16):
		for x: int in range(SIDE_WALL, Battlefield.SCREEN_WIDTH - SIDE_WALL, 16):
			var h: int = _hash(x, y, 23)
			if h % 3 == 0:
				canvas.draw_rect(Rect2(x + h % 11 + 2, y + (h >> 4) % 11 + 2, 3, 1), COLOR_COURTYARD_DARK)
	# 판석 길 (성 문 아래 → 성문 밖까지)
	var path_left: int = int(Battlefield.SCREEN_WIDTH * 0.5) - 16
	var path_top: int = CASTLE_Y + SHEET_CASTLE.size.y - 2
	for y: int in range(path_top, bottom, 8):
		var shift: int = 8 if ((y - path_top) >> 3) % 2 == 1 else 0
		for x: int in range(path_left - shift, path_left + 32, 16):
			var stone: Rect2 = Rect2(x, y, 16, 8).intersection(Rect2(path_left, path_top, 32, bottom - path_top))
			if stone.size.x <= 0.0:
				continue
			canvas.draw_rect(stone, COLOR_PATH)
			canvas.draw_rect(Rect2(stone.position + Vector2(0, stone.size.y - 1), Vector2(stone.size.x, 1)), COLOR_PATH_SEAM)
			canvas.draw_rect(Rect2(stone.position + Vector2(stone.size.x - 1, 0), Vector2(1, stone.size.y)), COLOR_PATH_SEAM)


## 사다리: 위에서 보면 성벽 위로 나온 꼭지 둘만 둥글게 보인다 (사용자 요청). (x, y)는 두 꼭지의 가운데.
## highlight(0~1)만큼 꼭지 둘레가 밝게 깜빡인다 (누를 곳 알림).
static func draw_ladder_tips(canvas: CanvasItem, x: float, y: float, highlight: float = 0.0, highlight_color: Color = Color.WHITE) -> void:
	for dx: float in [-LADDER_TIP_GAP, LADDER_TIP_GAP]:
		var tip: Vector2 = Vector2(x + dx, y)
		if highlight > 0.0:
			canvas.draw_circle(tip, 4.5, Color(highlight_color, 0.7 * highlight))
		canvas.draw_circle(tip, 2.5, COLOR_LADDER_OUTLINE)
		canvas.draw_circle(tip, 1.5, COLOR_LADDER_WOOD)
		canvas.draw_rect(Rect2(tip + Vector2(-1, -1), Vector2(1, 1)), COLOR_LADDER_LIGHT)
