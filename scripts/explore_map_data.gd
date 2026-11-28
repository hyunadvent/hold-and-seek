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
## 최후의 성채. 맵 가장 아래 가운데.
@export var last_wall: Vector2i = Vector2i.ZERO
## 칸에 있는 영웅과 NPC. 그 칸으로 들어가려고 하면 대화가 나온다. 지금 남아 있는지는 GameState.entity_at으로 본다.
@export var entities: Array[ExploreEntity] = []


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


## 칸 가운데의 맵 좌표.
func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size


## 첫 성채의 디펜스 화면(640x360 x place_scale)이 맵 위에서 놓이는 왼쪽 위 좌표.
## 왼쪽 사다리 아래가 first_wall 칸 가운데에 오도록 놓는다.
func get_first_wall_origin() -> Vector2:
	return cell_center(first_wall) - Vector2(Battlefield.LADDER_X[0], Battlefield.FIELD_FEET_Y) * place_scale


## 첫 성채의 디펜스 장소(숲 위끝부터 성벽 아래끝까지)가 걸친 칸들의 범위.
func get_first_wall_cells() -> Rect2i:
	var origin: Vector2 = get_first_wall_origin()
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
