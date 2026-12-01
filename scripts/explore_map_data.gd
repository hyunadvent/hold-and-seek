class_name ExploreMapData
extends Resource
## 탐색 맵 하나의 수치. `data/explore/` 아래 .tres 파일로 만든다.
## 맵은 하나의 큰 맵이며 판이 지나도 유지된다. 칸 좌표는 (가로, 세로), 왼쪽 위가 (0, 0)이다.

## 맵 크기(칸).
@export var width: int = 0
@export var height: int = 0
## 탐색 화면에서 한 칸의 크기(px, 640x360 기준).
@export var cell_size: int = 0
## 맵 위에 그리는 디펜스 장소(성채)의 배율. 2면 디펜스 화면보다 가로세로 2배 크게 그린다.
## 성벽에 올라 디펜스로 넘어갈 때 화면이 1/배율로 줄어들어 디펜스 화면과 같은 크기가 된다.
@export var place_scale: float = 1.0
## 강(지나갈 수 없는 칸). 칸 범위(Rect2i) 목록.
@export var water: Array[Rect2i] = []
## 한 칸 움직일 때 안개가 걷히는 범위: 선 칸에서 이만큼 떨어진 칸까지 (1이면 3x3).
@export var reveal_radius: int = 0
## 튜토리얼 탐색을 시작하는 칸.
@export var tutorial_start: Vector2i = Vector2i.ZERO
## 튜토리얼 탐색의 안개 걷기 횟수.
@export var tutorial_fog_clears: int = 0
## 첫 디펜스를 하는 성채: 왼쪽 사다리 아래(성벽 앞 들판) 칸. 맵 위쪽, 멀린 칸에서 왼쪽 10칸·아래 20칸.
## 이 칸을 기준으로 디펜스 화면이 place_scale배로 맵 위에 그려진다. 디펜스가 끝난 뒤 탐색은 여기서 시작한다.
@export var first_wall: Vector2i = Vector2i.ZERO
## 최후의 성채: 첫 성채처럼 왼쪽 사다리 아래(성벽 앞 들판) 칸. 디펜스 장소가 맵 가장 아래 가운데에 오도록 놓는다
## (첫 성채에서 오른쪽 35칸이 되도록 첫 성채 쪽을 맞춘다).
@export var last_wall: Vector2i = Vector2i.ZERO
## 첫 성채 뒤쪽(성 안쪽) 사다리를 내려온 칸. 후퇴는 여기서 걷기 시작한다.
@export var first_wall_back: Vector2i = Vector2i.ZERO
## 후퇴 길: 첫 성채 뒤쪽 사다리 아래에서 최후의 성채까지 지그재그로 꺾이는 점들 (점 사이는 곧게 걷는다).
@export var retreat_waypoints: Array[Vector2i] = []
## 후퇴 중 잠깐 멈추는 칸 (첫 웨이브 몬스터의 근원지 옆). 여기서 대화가 나온다.
@export var retreat_stop: Vector2i = Vector2i.ZERO
## 튜토리얼 "성벽으로 가"로 걸어가는 길에 멈추는 칸 (처음 근원지를 발견하는 곳).
@export var travel_stop: Vector2i = Vector2i(-1, -1)
## 후퇴 중 함께 가던 영웅(첫 성채를 지키던 영웅)이 한 명씩 사라지는 칸들. 순서대로 한 명씩.
@export var retreat_dropoffs: Array[Vector2i] = []
## 칸에 있는 영웅과 NPC. 그 칸으로 들어가려고 하면 대화가 나온다. 지금 남아 있는지는 GameState.entity_at으로 본다.
@export var entities: Array[ExploreEntity] = []
## 숨어 있는 몬스터 무리 (맵에 보이지 않는다). 그 범위에 들어서면 탐색 전투가 시작된다.
@export var encounters: Array[ExploreEncounter] = []
## 맵에 놓인 아이템과 그 칸 (같은 번호끼리 짝). 새 회차를 시작하면 이 자리에 놓이고, 그 칸으로 가면 줍는다.
@export var placed_items: Array[ItemData] = []
@export var placed_item_cells: Array[Vector2i] = []


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


## 칸 가운데의 맵 좌표.
func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


## 성채(디펜스 장소)의 디펜스 화면(640x360 x place_scale)이 맵 위에서 놓이는 왼쪽 위 좌표.
## 왼쪽 사다리 아래가 wall 칸(first_wall, last_wall) 가운데에 오도록 놓는다.
func get_wall_origin(wall: Vector2i) -> Vector2:
	return cell_center(wall) - Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y) * place_scale


func get_first_wall_origin() -> Vector2:
	return get_wall_origin(first_wall)


func get_first_wall_cells() -> Rect2i:
	return get_wall_cells(first_wall)


## 성채의 디펜스 장소(숲 위끝부터 성벽 아래끝까지)가 걸친 칸들의 범위.
func get_wall_cells(wall: Vector2i) -> Rect2i:
	var origin: Vector2 = get_wall_origin(wall)
	var s: float = place_scale
	var top_left: Vector2i = Vector2i(floori(origin.x / cell_size), floori((origin.y + Battlefield.FOREST_TOP * s) / cell_size))
	var bottom_right: Vector2i = Vector2i(floori((origin.x + Battlefield.SCREEN_WIDTH * s - 1) / cell_size),
			floori((origin.y + Battlefield.WALL_BOTTOM * s - 1) / cell_size))
	return Rect2i(top_left, bottom_right - top_left + Vector2i.ONE)


func is_water(cell: Vector2i) -> bool:
	for rect: Rect2i in water:
		if rect.has_point(cell):
			return true
	return false


## 후퇴 길의 칸들 (첫 점 다음 칸부터 마지막 점까지 한 칸씩).
func get_retreat_path() -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if retreat_waypoints.is_empty():
		return path
	var cell: Vector2i = retreat_waypoints[0]
	for i: int in range(1, retreat_waypoints.size()):
		var goal: Vector2i = retreat_waypoints[i]
		while cell != goal:
			if cell.x != goal.x:
				cell.x += signi(goal.x - cell.x)
			else:
				cell.y += signi(goal.y - cell.y)
			path.append(cell)
	return path
