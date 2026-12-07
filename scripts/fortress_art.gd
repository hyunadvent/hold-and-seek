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
const SHEET_CASTLE: Rect2i = Rect2i(0, 160, 288, 184)
## 무너진 성: 튜토리얼 성채(잃어버린 수도)의 낡고 부서진 성 (사용자 요청) [임시].
const SHEET_CASTLE_RUINED: Rect2i = Rect2i(288, 160, 288, 184)
## 낡고 부서진 성벽 조각 (튜토리얼 성채, 사용자 요청) [임시]. 조각마다 2~3장이고, 칸마다 멀쩡한 조각과 섞어 고른다 (RUINED_RATE).
const SHEET_PARAPET_RUINED: Array[Rect2i] = [Rect2i(0, 344, 16, 12), Rect2i(16, 344, 16, 12), Rect2i(32, 344, 16, 12), Rect2i(400, 344, 16, 12), Rect2i(416, 344, 16, 12)]
const SHEET_WALKWAY_RUINED: Array[Rect2i] = [Rect2i(48, 344, 32, 34), Rect2i(80, 344, 32, 34), Rect2i(432, 344, 32, 34)]
const SHEET_INNER_RUINED: Array[Rect2i] = [Rect2i(112, 344, 16, 10), Rect2i(128, 344, 16, 10), Rect2i(464, 344, 16, 10), Rect2i(480, 344, 16, 10)]
const SHEET_CORNER_TOWER_RUINED: Rect2i = Rect2i(304, 344, 48, 58)
const SHEET_BANNER_TORN: Rect2i = Rect2i(380, 344, 10, 22)
## 긴 육각형 성채의 북쪽 성벽을 뺀 성벽·탑·안뜰 (사용자 요청: 직사각형이 어색하다) 한 장 그림. 왼쪽 위가 OUTLINE_ORIGIN.
## tools/fortress_tiles/build.js가 WALL_SEGMENTS, WALL_HALF, WALL_FACE, OUTLINE_TOWERS와 같은 수치로 그린다.
const OUTLINE: Texture2D = preload("res://assets/tiles/fortress/outline.png")
const OUTLINE_RUINED: Texture2D = preload("res://assets/tiles/fortress/outline_ruined.png")
const OUTLINE_ORIGIN: Vector2 = Vector2(-104, 236)
## [임시] 낡은 성채에서 낡은 조각을 쓰는 칸의 비율 (%). 60 → 80 → 100 (사용자 요청: 튜토리얼 성채를 더 낡게. 멀쩡한 칸은 정비된 돌로 다시 그려져 섞이면 튀어 보인다).
const RUINED_RATE: int = 100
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

## 성벽 세로 배치: 흉벽 12px, 통로 34px, 안쪽 벽 10px (WALL_TOP 248 ~ WALL_BOTTOM 304). 안쪽 벽 그림은 INNER_EXTRA만큼 더 내려 그린다.
const PARAPET_HEIGHT: int = 12
const WALKWAY_HEIGHT: int = 34
## 안쪽 벽을 WALL_BOTTOM 아래로 더 그리는 높이 (그림만. 판정은 WALL_BOTTOM 그대로). [임시] 22px (사용자 요청: 벽을 더 높게). 그 밑 그림자까지 y 328.
const INNER_EXTRA: int = 22
const COLOR_INNER_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.22)
## [임시] 횃불을 꽂는 흉벽 돌출부의 가로 위치 (영웅 자리 사이).
const TORCH_X: Array[int] = [162, 274, 354, 466]
## 북쪽 성벽에서 들판 쪽으로 튀어나온 보루 (사용자 요청: 몬스터 판정도 보루 모양을 따라간다). [임시] 크기와 자리.
## 가운데 x는 횃불 돌출부 가운데(TORCH_X + 3, 횃불은 보루 앞 끝에 꽂는다). 사다리(52, 588)와 영웅 자리 칸(112~528, 104 간격)과는 겹치지 않는다.
const BASTION_X: Array[int] = [165, 277, 357, 469]
const BASTION_WIDTH: int = 40
const BASTION_DEPTH: int = 14


## x에서 성벽 앞면(들판 쪽 끝)의 y. 보루 앞이면 WALL_TOP - BASTION_DEPTH, 아니면 WALL_TOP.
static func wall_front_y(x: float) -> float:
	for cx: int in BASTION_X:
		if absf(x - cx) <= BASTION_WIDTH * 0.5:
			return Battlefield.WALL_TOP - BASTION_DEPTH
	return Battlefield.WALL_TOP


## x0~x1 너비의 몸이 닿는 성벽 앞면 중 가장 들판 쪽(가장 작은 y). 몸이 보루에 조금이라도 걸치면 보루 앞면이다.
static func wall_front_y_span(x0: float, x1: float) -> float:
	for cx: int in BASTION_X:
		if x1 >= cx - BASTION_WIDTH * 0.5 and x0 <= cx + BASTION_WIDTH * 0.5:
			return Battlefield.WALL_TOP - BASTION_DEPTH
	return Battlefield.WALL_TOP
## 긴 육각형 성채 (사용자 요청: 직사각형이 어색하다, 긴 육각형처럼 실제 같은 모양으로). 디펜스 화면 좌표.
## 북쪽 성벽(WALL_TOP 248 ~ WALL_BOTTOM 304, 영웅이 서는 곳)은 곧고, 나머지는 비스듬한 성벽 여섯 토막이 꼭짓점 탑을 잇는다:
## 서북 탑 → 서쪽 탑 → 서남 탑 → 남쪽 성벽(가운데 성문) → 동남 탑 → 동쪽 탑 → 동북 탑. 깊이는 북쪽 성벽 위끝부터 탐색 맵 8칸쯤(남쪽 성벽 바깥 면 656).
const FORTRESS_BOTTOM: int = 656
## 남쪽 성문 (트인 곳, 가운데). 후퇴 길이 이 문으로 나간다.
const GATE_LEFT: int = 288
const GATE_RIGHT: int = 352
## 성벽 중심선 토막 ([시작, 끝]). 성벽 두께는 중심선 양쪽 WALL_HALF씩, 윗면 아래로 WALL_FACE만큼 벽돌 면이 보인다.
const WALL_SEGMENTS: Array = [
	[Vector2(16, 270), Vector2(-76, 440)], [Vector2(-76, 440), Vector2(44, 630)],
	[Vector2(44, 630), Vector2(GATE_LEFT, 630)], [Vector2(GATE_RIGHT, 630), Vector2(596, 630)],
	[Vector2(596, 630), Vector2(716, 440)], [Vector2(716, 440), Vector2(624, 270)],
]
const WALL_HALF: float = 16.0
const WALL_FACE: float = 10.0
## 꼭짓점 탑 넷(서·동·서남·동남, 48x58)과 성문 탑 둘(28x40). 그림(OUTLINE)에 들어 있다.
const OUTLINE_TOWERS: Array[Rect2] = [Rect2(-100, 416, 48, 58), Rect2(692, 416, 48, 58), Rect2(20, 606, 48, 58), Rect2(572, 606, 48, 58),
		Rect2(264, 592, 28, 40), Rect2(348, 592, 28, 40)]
## 북쪽 두 탑의 왼쪽 위 (48x48 꼭대기 + 남쪽 면). 타일로 그린다. 사다리(52, 588)는 두 탑 바로 안쪽에 걸친다.
const NORTH_TOWERS: Array[Vector2] = [Vector2(-8, 236), Vector2(600, 236)]
## [임시] 안뜰 가운데의 성 (왼쪽 위). 후퇴 길(서쪽 성벽 안쪽 → 성 남쪽 → 성문)을 막지 않는다.
const CASTLE_X: int = 176
const CASTLE_Y: int = 336
## 탐색 맵에서 막는 곳 (사용자 요청: 성벽과 성 칸은 막고 성문으로만 드나든다). 칸 가운데가 성벽(is_wall_point) 또는 성 안이면 막힌다.
## 북쪽 성벽과 북쪽 두 탑 꼭대기는 사각형, 나머지 성벽은 WALL_SEGMENTS, 탑은 OUTLINE_TOWERS.
const BLOCK_NORTH: Array[Rect2] = [Rect2(-8, 248, 656, 56), Rect2(-8, 236, 48, 12), Rect2(600, 236, 48, 12)]
const BLOCK_CASTLE: Rect2 = Rect2(CASTLE_X, CASTLE_Y, 288, 184)
## 그림 전체가 차지하는 곳 (흉벽 위 깃발·횃불부터 남쪽 성벽 바깥 면까지). 탐색 맵이 이 안의 맵 물체를 그리지 않는다.
const FOOTPRINT: Rect2 = Rect2(-104, 222, 848, 450)
## 사다리 꼭지 둘의 간격 (가운데에서 좌우로).
const LADDER_TIP_GAP: float = 4.0
const COLOR_LADDER_WOOD: Color = Color("5e452c")
const COLOR_LADDER_LIGHT: Color = Color("7a5c3b")
const COLOR_LADDER_OUTLINE: Color = Color("1f1e22")
## [임시] 안쪽 벽에 거는 깃발의 가로 중심. 디펜스 화면에서는 스킬바에 가려지고 탐색 맵에서 보인다.
const BANNER_X: Array[int] = [168, 472]
## [임시] 최후의 성채(정비가 잘된 성채)의 안쪽 벽 깃발: 더 많이 건다 (사다리 52, 588은 비운다).
const BANNER_X_LAST: Array[int] = [104, 168, 232, 408, 472, 536]
## 안뜰 물건 크기 (사용자 요청: 너무 작다): 1 / place_scale배로 그려 탐색 맵에서 그림 1점 = 화면 1점 (영웅과 같은 도트 크기).
const PROP_SCALE: float = 1.6
## [임시] 안뜰 물건 자리 ([그림, 왼쪽 위], 디펜스 화면 좌표. 크기는 그림 x PROP_SCALE). 두 성채 모두. 아래쪽 것부터 앞에 그린다.
## 성(176~464, 336~520)과 후퇴 길(서쪽 성벽 안쪽 x 26~78, 성 남쪽 y 527~579의 x 330까지, 성문 길)을 비웠다.
## 물건은 지나가는 것을 막지 않는다. 북쪽 성벽 바로 밑 물건은 높아진 안쪽 벽(INNER_EXTRA)에 가리지 않게 20px 내렸다.
const COURTYARD_PROPS: Array = [
	[SHEET_CART, Vector2(88, 332)], [SHEET_HAY, Vector2(138, 338)],
	[SHEET_WEAPON_RACK, Vector2(476, 334)], [SHEET_WEAPON_RACK, Vector2(518, 334)],
	[SHEET_CRATE, Vector2(566, 338)], [SHEET_CRATE, Vector2(560, 356)], [SHEET_CRATE, Vector2(580, 356)],
	[SHEET_WATER_BARREL, Vector2(132, 364)], [SHEET_WATER_BARREL, Vector2(150, 370)], [SHEET_TROUGH, Vector2(86, 372)],
	[SHEET_CART, Vector2(610, 410)],
	[SHEET_SACKS, Vector2(88, 420)], [SHEET_CRATE, Vector2(122, 424)], [SHEET_CRATE, Vector2(144, 430)],
	[SHEET_WATER_BARREL, Vector2(-30, 424)], [SHEET_WATER_BARREL, Vector2(-12, 430)], [SHEET_CRATE, Vector2(-24, 448)],
	[SHEET_WATER_BARREL, Vector2(556, 436)], [SHEET_WATER_BARREL, Vector2(574, 442)], [SHEET_TROUGH, Vector2(480, 450)],
	[SHEET_WEAPON_RACK, Vector2(86, 470)], [SHEET_WEAPON_RACK, Vector2(128, 470)], [SHEET_HAY, Vector2(612, 470)],
	[SHEET_SACKS, Vector2(500, 520)],
	[SHEET_WATER_BARREL, Vector2(404, 556)], [SHEET_WATER_BARREL, Vector2(422, 562)], [SHEET_CRATE, Vector2(470, 566)],
	[SHEET_CRATE, Vector2(560, 560)],
]
## [임시] 낡은 성채에만 더 놓는 것: 무너진 돌 더미, 부서진 상자, 누운 통.
const RUINED_PROPS: Array = [
	[SHEET_RUBBLE, Vector2(226, 326)], [SHEET_RUBBLE_SMALL, Vector2(410, 332)], [SHEET_RUBBLE, Vector2(626, 386)],
	[SHEET_RUBBLE_SMALL, Vector2(150, 500)], [SHEET_RUBBLE_SMALL, Vector2(-22, 472)], [SHEET_BARREL_LYING, Vector2(536, 548)],
	[SHEET_CRATE_BROKEN, Vector2(492, 560)], [SHEET_RUBBLE_SMALL, Vector2(382, 582)],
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
## 깊이 (사용자 요청 "실제 전장", docs/art/defense_battlefield.md 4-2의 2번, 값은 [임시]):
##  - 숲 바닥은 어둡게 덮고, 가장자리 아래 들판에 그늘 띠를 둔다 (나무보다 먼저).
##  - 나무는 가장자리에서 안쪽으로 들어갈수록 어둡고 푸르스름하게 그린다 (공기 원근).
##  - 맨 위에 옅은 안개를 덮는다 (나무 다음).
const FOREST_DEPTH_RANGE: float = 40.0
## 가장 앞(가장자리) 나무도 조금 낮춘다.
const FOREST_NEAR_TINT: Color = Color(0.84, 0.86, 0.84)
const FOREST_FAR_TINT: Color = Color(0.42, 0.48, 0.62)
const FOREST_FLOOR: Color = Color(0.047, 0.039, 0.078, 0.5)
const FOREST_EDGE_SHADE: Color = Color(0.047, 0.039, 0.078, 0.38)
const FOREST_EDGE_SHADE_HEIGHT: float = 14.0
const FOREST_FOG: Color = Color(0.62, 0.66, 0.74, 0.34)
const FOREST_FOG_HEIGHT: float = 36.0
static var _forest_floor: PackedVector2Array = PackedVector2Array()
static var _forest_band: PackedVector2Array = PackedVector2Array()
static var _forest_band_colors: PackedColorArray = PackedColorArray()


static func _build_forest_shapes() -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	var edge: PackedVector2Array = PackedVector2Array()
	for x: int in range(0, width + 1, 4):
		edge.append(Vector2(x, forest_edge_y(x)))
	_forest_floor = PackedVector2Array([Vector2(width, 0), Vector2(0, 0)])
	_forest_floor.append_array(edge)
	_forest_band.clear()
	_forest_band_colors.clear()
	# 가장자리 선(진하게)과 그 아래 선(투명)을 잇는 띠.
	for p: Vector2 in edge:
		_forest_band.append(p + Vector2(0, -2))
		_forest_band_colors.append(FOREST_EDGE_SHADE)
	for i: int in range(edge.size() - 1, -1, -1):
		_forest_band.append(edge[i] + Vector2(0, FOREST_EDGE_SHADE_HEIGHT))
		_forest_band_colors.append(Color(FOREST_EDGE_SHADE, 0.0))


static func draw_forest(canvas: CanvasItem) -> void:
	var width: int = Battlefield.SCREEN_WIDTH
	if _forest_floor.is_empty():
		_build_forest_shapes()
	canvas.draw_colored_polygon(_forest_floor, FOREST_FLOOR)
	canvas.draw_polygon(_forest_band, _forest_band_colors)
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
			var depth: float = clampf((edge - foot.y) / FOREST_DEPTH_RANGE, 0.0, 1.0)
			canvas.draw_texture_rect_region(ForestTiles.SHEET,
					Rect2(foot - Vector2(tree.size.x * 0.5, tree.size.y).round(), tree.size), tree,
					FOREST_NEAR_TINT.lerp(FOREST_FAR_TINT, depth))
		row += 1
	# 맨 위 옅은 안개 (위로 갈수록 짙다).
	var fog_top: Color = FOREST_FOG
	var fog_bottom: Color = Color(FOREST_FOG, 0.0)
	var fog_y: float = Battlefield.FOREST_TOP
	canvas.draw_rect(Rect2(0, 0, width, fog_y), fog_top)
	canvas.draw_polygon(PackedVector2Array([Vector2(0, fog_y), Vector2(width, fog_y), Vector2(width, fog_y + FOREST_FOG_HEIGHT), Vector2(0, fog_y + FOREST_FOG_HEIGHT)]),
			PackedColorArray([fog_top, fog_top, fog_bottom, fog_bottom]))


## 들판 (디펜스만 쓴다): 짓밟힌 풀과 흙의 전장 바닥 (BattleGround가 구워 둔 그림). 화면 맨 위부터 성벽까지 깐다 (숲 바닥도 이것).
static func draw_field(canvas: CanvasItem) -> void:
	canvas.draw_texture(BattleGround.get_texture(), Vector2(0, BattleGround.TOP))


## 성채 전체: 긴 육각형 성벽·탑·안뜰 그림(OUTLINE) → 가운데의 성 → 안뜰 물건 → 북쪽 성벽(디펜스에서 영웅이 서는 곳)과 북쪽 두 탑.
## 디펜스 화면에서는 북쪽 성벽 아래가 스킬바에 가려진다.
## ruined면 낡은 성채로 그린다 (튜토리얼 성채): 무너진 성, 낡고 부서진 성벽과 탑, 찢어진 깃발, 안뜰의 돌 더미.
static func draw_wall(canvas: CanvasItem, time: float, ruined: bool = false) -> void:
	canvas.draw_texture(OUTLINE_RUINED if ruined else OUTLINE, OUTLINE_ORIGIN)
	var castle: Rect2i = SHEET_CASTLE_RUINED if ruined else SHEET_CASTLE
	canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(CASTLE_X, CASTLE_Y), castle.size), castle)
	_draw_props(canvas, ruined)
	_draw_north_wall(canvas, time, ruined)
	var tower_rect: Rect2i = SHEET_CORNER_TOWER_RUINED if ruined else SHEET_CORNER_TOWER
	for i: int in NORTH_TOWERS.size():
		var tower: Vector2 = NORTH_TOWERS[i]
		canvas.draw_texture_rect_region(SHEET, Rect2(tower, tower_rect.size), tower_rect)
		# 탑 위 깃발 [임시]: 북쪽 흉벽 바로 안쪽에 깃대를 세운다.
		var flag: Rect2i = SHEET_TOWER_FLAG[int(time * 3.0 + i * 0.5) % 2]
		canvas.draw_texture_rect_region(SHEET, Rect2(tower + Vector2(10, -9), flag.size), flag)


## 성벽(북쪽 성벽, 비스듬한 성벽과 그 벽돌 면, 탑) 위의 점인지 (디펜스 화면 좌표). 탐색 맵의 막는 칸을 정한다.
static func is_wall_point(p: Vector2) -> bool:
	for rect: Rect2 in BLOCK_NORTH:
		if rect.has_point(p):
			return true
	for rect: Rect2 in OUTLINE_TOWERS:
		if rect.has_point(p):
			return true
	for seg: Array in WALL_SEGMENTS:
		for k: float in [0.0, WALL_FACE * 0.5, WALL_FACE]:
			var q: Vector2 = p - Vector2(0, k)
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, seg[0], seg[1])) <= WALL_HALF:
				return true
	return false


## 비스듬한 성벽 토막의 중심선이 rect(디펜스 화면 좌표)를 지나는지. 탐색 맵 칸(32px)이 성벽(약 20px)보다 넓어
## 칸 가운데만 보면 비스듬한 성벽 사이로 빠져나가는 틈이 생기므로, 중심선이 지나는 칸을 모두 막는다 (가로로 곧은 남쪽 성벽은 빼서 성문 칸이 트인다).
static func wall_crosses_rect(rect: Rect2) -> bool:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for seg: Array in WALL_SEGMENTS:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		if is_equal_approx(a.y, b.y):
			continue
		if rect.has_point(a) or rect.has_point(b):
			return true
		for i: int in 4:
			if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
				return true
	return false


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
	var props: Array = COURTYARD_PROPS + RUINED_PROPS if ruined else COURTYARD_PROPS.duplicate()
	props.sort_custom(func(a: Array, b: Array) -> bool: return a[1].y + a[0].size.y < b[1].y + b[0].size.y)
	for prop: Array in props:
		var rect: Rect2i = prop[0]
		canvas.draw_texture_rect_region(SHEET, Rect2(prop[1], Vector2(rect.size) * PROP_SCALE), rect)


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
	_draw_bastions(canvas, ruined, top, walk_top)
	# 안쪽 벽 아래 (사용자 요청: 통로 바로 밑에 안뜰이 보여 벽이 얇아 보였다): 벽돌 면을 INNER_EXTRA px 더 내려
	# 벽 높이가 보이게 한다. 벽돌이 엇갈리게 반 장 비켜 놓고, 아래에 안뜰로 지는 그림자를 둔다.
	var extra_top: int = inner_top + SHEET_INNER.size.y
	var row: int = 0
	for y: int in range(extra_top, extra_top + INNER_EXTRA, SHEET_INNER.size.y):
		var rows: int = mini(SHEET_INNER.size.y, extra_top + INNER_EXTRA - y)
		var shift: int = -(SHEET_INNER.size.x >> 1) if row % 2 == 0 else 0
		for x: int in range(shift, width, SHEET_INNER.size.x):
			var inner: Rect2i = _pick(SHEET_INNER, SHEET_INNER_RUINED, ruined, x, y, 44)
			var part: Rect2i = Rect2i(inner.position, Vector2i(inner.size.x, rows))
			canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x, y), part.size), part)
		row += 1
	canvas.draw_rect(Rect2(0, extra_top + INNER_EXTRA, width, 2), COLOR_INNER_SHADOW)
	var banner: Rect2i = SHEET_BANNER
	for x: int in (BANNER_X if ruined else BANNER_X_LAST):
		if ruined:
			# 낡은 성채: 찢어진 깃발과 바랜 깃발을 섞는다.
			banner = SHEET_BANNER_TORN if x < Battlefield.HERO_CENTER_X else SHEET_BANNER_FADED
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x - banner.size.x * 0.5, inner_top + 1), banner.size), banner)
	if ruined:
		_draw_ruined_dressing(canvas)
	else:
		_draw_kept_dressing(canvas, time)
	for i: int in TORCH_X.size():
		# 불꽃 두 장을 번갈아 (횃불마다 조금씩 어긋나게)
		var frame: Rect2i = SHEET_TORCH[int(time * 5.0 + i * 0.7) % 2]
		# 횃불은 보루 앞 끝 흉벽에 꽂는다. 낡은 성채의 꺼진 횃불은 검게 탄 막대만 남는다.
		var lit: bool = is_torch_lit(i, ruined)
		if not lit:
			frame = SHEET_TORCH_OUT
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(TORCH_X[i], torch_top_y(i)), frame.size), frame)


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


## 횃불 그림의 위끝 y (보루 앞 끝 흉벽에 꽂는다). BattleAtmosphere의 빛 번짐·불씨도 이 높이를 따른다.
static func torch_top_y(i: int) -> float:
	return wall_front_y(TORCH_X[i] + 3) - 6


## 보루 그림 (도트 작업 세션, 성채 sheet): 칸 왼쪽 위를 (보루 왼쪽 x, WALL_TOP - BASTION_DEPTH)에 둔다.
## 0~11줄은 앞 끝 흉벽, 12~25줄은 바닥(원래 흉벽 자리를 덮고 맨 아래 줄이 통로와 이어진다). 땅 그림자는 같은 기준점에 먼저 (오른쪽 옆 3px).
## 낡은 성채는 낡은 보루 2장을 멀쩡한 것과 섞는다 (_pick, RUINED_RATE). 바깥 모양이 같아 판정은 그대로다.
const SHEET_BASTION: Rect2i = Rect2i(176, 40, 40, 26)
const SHEET_BASTION_RUINED: Array[Rect2i] = [Rect2i(216, 40, 40, 26), Rect2i(256, 40, 40, 26)]
const SHEET_BASTION_SHADOW: Rect2i = Rect2i(296, 40, 44, 16)


## 보루: 그림자 → 보루 (횃불은 그 뒤 _draw_north_wall이 그린다).
static func _draw_bastions(canvas: CanvasItem, ruined: bool, top: int, _walk_top: int) -> void:
	@warning_ignore("integer_division")
	var half: int = BASTION_WIDTH / 2
	var front: int = top - BASTION_DEPTH
	for cx: int in BASTION_X:
		var origin: Vector2 = Vector2(cx - half, front)
		canvas.draw_texture_rect_region(SHEET, Rect2(origin, SHEET_BASTION_SHADOW.size), SHEET_BASTION_SHADOW)
		var bastion: Rect2i = _pick(SHEET_BASTION, SHEET_BASTION_RUINED, ruined, cx, front, 45)
		canvas.draw_texture_rect_region(SHEET, Rect2(origin, bastion.size), bastion)


## 판정, 사다리, 영웅 자리, 보루 자리는 그대로다. 그림은 모두 도트 작업 세션의 것이다.
## 판정, 사다리, 영웅 자리, 보루 자리는 그대로다. 그림이 없는 것(버팀목, 화로)은 도형으로 그리고, 도트 그림이 오면 바꾼다.
## 낡은 성채에서 꺼진 횃불 번호 (SHEET_TORCH_OUT으로 그리고 불빛·불씨를 뺀다).
## 꺼진 횃불 색 (검게 탄 막대만 남는다) 과 낡은 성채에서 꺼진 횃불 번호.
const RUINED_UNLIT_TORCHES: Array[int] = [0, 2]
const COLOR_MOSS: Color = Color(0.25, 0.36, 0.2, 0.85)
## 도트 작업 세션의 낡은 성채 소품 [임시]: 나무 버팀목(아래 끝이 땅), 판자 더미, 비계, 바랜 깃발.
const SHEET_BRACE: Rect2i = Rect2i(496, 344, 12, 22)
const SHEET_PLANKS: Rect2i = Rect2i(508, 344, 16, 9)
const SHEET_SCAFFOLD: Rect2i = Rect2i(524, 344, 24, 28)
const SHEET_BANNER_FADED: Rect2i = Rect2i(552, 344, 10, 22)
## 도트 작업 세션의 최후의 성채 소품 [임시]: 화살 묶음, 쌓은 상자, 늘어선 통, 쇠 보강판.
const SHEET_ARROW_BUNDLE: Rect2i = Rect2i(192, 410, 10, 14)
const SHEET_CRATE_STACK: Rect2i = Rect2i(204, 410, 24, 20)
const SHEET_BARREL_ROW: Rect2i = Rect2i(228, 410, 30, 14)
const SHEET_IRON_PLATE: Rect2i = Rect2i(270, 410, 10, 10)
## 도트 작업 세션 [임시]: 통로 버팀목(아래 끝 = 통로 바닥 y 292, 위 널 = 흉벽 y 258. 왼쪽 위 = (가운데 x - 8, 257)),
## 꺼진 횃불(SHEET_TORCH와 같은 자리), 화로 3장(다리 아래 가운데 = 칸의 (5, 14)), 창걸이, 방패 줄, 보루 깃발(깃대 아래 끝 = 칸의 (1, 21)).
const SHEET_WALKWAY_BRACE: Rect2i = Rect2i(344, 0, 16, 36)
const SHEET_TORCH_OUT: Rect2i = Rect2i(362, 0, 6, 12)
const SHEET_BRAZIER_FRAMES: Array[Rect2i] = [Rect2i(370, 0, 12, 16), Rect2i(382, 0, 12, 16), Rect2i(394, 0, 12, 16)]
const BRAZIER_ANCHOR: Vector2 = Vector2(5, 14)
const SHEET_SPEAR_RACK: Rect2i = Rect2i(406, 0, 16, 22)
const SHEET_SHIELD_ROW: Rect2i = Rect2i(422, 0, 26, 14)
const SHEET_BASTION_FLAG: Rect2i = Rect2i(450, 0, 12, 22)
const BASTION_FLAG_FOOT: Vector2 = Vector2(1, 21)
## 낡은 성채: 성벽 앞 들판의 무너진 돌 더미 ([그림, 왼쪽 위]. 사다리 앞과 보루 앞은 비운다).
const RUINED_FIELD_RUBBLE: Array = [
	[SHEET_RUBBLE, Vector2(88, 236)], [SHEET_RUBBLE_SMALL, Vector2(200, 240)], [SHEET_RUBBLE, Vector2(306, 236)],
	[SHEET_RUBBLE_SMALL, Vector2(392, 240)], [SHEET_RUBBLE, Vector2(418, 236)], [SHEET_RUBBLE_SMALL, Vector2(540, 240)],
]
## 낡은 성채: 성벽 위 통로의 물건 (영웅 자리 사이). 버팀목은 흉벽(y 258)에 기대 통로에 세우고, 비계는 무너진 흉벽 앞에 둔다.
const RUINED_WALKWAY_PROPS: Array = [
	[SHEET_CRATE_BROKEN, Vector2(76, 278)], [SHEET_PLANKS, Vector2(146, 283)], [SHEET_WALKWAY_BRACE, Vector2(174, 257)],
	[SHEET_WALKWAY_BRACE, Vector2(236, 257)], [SHEET_RUBBLE_SMALL, Vector2(266, 284)],
	[SHEET_SCAFFOLD, Vector2(360, 260)], [SHEET_WALKWAY_BRACE, Vector2(492, 257)],
	[SHEET_RUBBLE, Vector2(452, 280)], [SHEET_BARREL_LYING, Vector2(552, 286)],
]
## 낡은 성채: 그을음 자국 (장식 scorch, 성벽 위 자리).
const RUINED_SOOT: Array[Vector2] = [Vector2(92, 258), Vector2(240, 254), Vector2(430, 266), Vector2(586, 252)]
## 최후의 성채: 통로의 정돈된 물건 (쌓은 상자, 무기걸이와 화살 묶음, 늘어선 통).
const KEPT_WALKWAY_PROPS: Array = [
	[SHEET_CRATE_STACK, Vector2(66, 270)],
	[SHEET_WEAPON_RACK, Vector2(146, 272)], [SHEET_ARROW_BUNDLE, Vector2(172, 276)], [SHEET_ARROW_BUNDLE, Vector2(183, 276)],
	[SHEET_CRATE_STACK, Vector2(256, 270)],
	[SHEET_BARREL_ROW, Vector2(342, 278)],
	[SHEET_SPEAR_RACK, Vector2(448, 268)], [SHEET_SHIELD_ROW, Vector2(466, 276)],
	[SHEET_BARREL_ROW, Vector2(546, 278)],
]
## 최후의 성채: 안쪽 벽에 띄엄띄엄 박은 쇠 보강판 (가로 자리. 깃발 사이). 디펜스에서는 스킬바에 가려지고 탐색 맵에서 보인다.
const KEPT_IRON_PLATE_X: Array[int] = [136, 200, 320, 440, 504]


static func is_torch_lit(i: int, ruined: bool) -> bool:
	return not (ruined and RUINED_UNLIT_TORCHES.has(i))


## 최후의 성채 보루 위 화로 자리 (화로 그림 아래 가운데 = 바닥). BattleAtmosphere가 불빛과 연기를 얹는다.
static func brazier_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for cx: int in BASTION_X:
		points.append(Vector2(cx + 13, Battlefield.WALL_TOP - BASTION_DEPTH + 22))
	return points


static func _draw_props_at(canvas: CanvasItem, props: Array) -> void:
	for prop: Array in props:
		var rect: Rect2i = prop[0]
		canvas.draw_texture_rect_region(SHEET, Rect2(prop[1], rect.size), rect)


static func _draw_ruined_dressing(canvas: CanvasItem) -> void:
	_draw_props_at(canvas, RUINED_FIELD_RUBBLE)
	# 그을음
	var scorch: Dictionary = BattleGround.get_decals().get("scorch", {})
	if not scorch.is_empty():
		var rect: Rect2i = scorch["rect"]
		for p: Vector2 in RUINED_SOOT:
			canvas.draw_texture_rect_region(BattleGround.DECALS, Rect2((p - scorch["origin"]).round(), rect.size), rect, Color(1, 1, 1, 0.55))
	# 이끼: 흉벽 아래끝 돌 틈에 점점이.
	for x: int in range(0, Battlefield.SCREEN_WIDTH, 3):
		var h: int = _hash(x, 7, 91)
		if h % 100 < 22:
			var y: int = Battlefield.WALL_TOP + 9 + (h >> 8) % 3
			canvas.draw_rect(Rect2(x + (h >> 4) % 2, y, 1 + (h >> 11) % 2, 1), COLOR_MOSS)
	_draw_props_at(canvas, RUINED_WALKWAY_PROPS)


static func _draw_kept_dressing(canvas: CanvasItem, time: float) -> void:
	_draw_props_at(canvas, KEPT_WALKWAY_PROPS)
	var plate_y: int = Battlefield.WALL_BOTTOM + 6
	for x: int in KEPT_IRON_PLATE_X:
		canvas.draw_texture_rect_region(SHEET, Rect2(Vector2(x - 5, plate_y), SHEET_IRON_PLATE.size), SHEET_IRON_PLATE)
	# 보루마다 왼쪽 뒤 깃발(깃대 아래 끝이 보루 바닥 y 250)과 오른쪽 뒤 화로.
	for k: int in BASTION_X.size():
		var cx: int = BASTION_X[k]
		var foot: Vector2 = Vector2(cx - 17, Battlefield.WALL_TOP - BASTION_DEPTH + 16)
		canvas.draw_texture_rect_region(SHEET, Rect2(foot - BASTION_FLAG_FOOT, SHEET_BASTION_FLAG.size), SHEET_BASTION_FLAG)
	for k: int in BASTION_X.size():
		_draw_brazier(canvas, brazier_points()[k], time + k * 0.37)


## 화로 (도트 작업 세션 그림 3장, 불꽃만 다르다): 다리 아래 가운데(BRAZIER_ANCHOR)가 base에 온다.
static func _draw_brazier(canvas: CanvasItem, base: Vector2, time: float) -> void:
	var frame: Rect2i = SHEET_BRAZIER_FRAMES[int(time * 8.0) % SHEET_BRAZIER_FRAMES.size()]
	canvas.draw_texture_rect_region(SHEET, Rect2(base.round() - BRAZIER_ANCHOR, frame.size), frame)
