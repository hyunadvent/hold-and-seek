class_name ExploreMapData
extends Resource
## 탐색 맵 하나의 수치. `data/explore/` 아래 .tres 파일로 만든다.
## 맵은 하나의 큰 맵이며 판이 지나도 유지된다. 칸 좌표는 (가로, 세로), 왼쪽 위가 (0, 0)이다.

## 맵 크기(칸).
@export var width: int = 0
@export var height: int = 0
## 탐색 화면에서 한 칸의 크기(px, 640x360 기준).
@export var cell_size: int = 0
## 한 칸 움직일 때 안개가 걷히는 범위: 선 칸에서 이만큼 떨어진 칸까지 (1이면 3x3).
@export var reveal_radius: int = 0
## 튜토리얼 탐색을 시작하는 칸.
@export var tutorial_start: Vector2i = Vector2i.ZERO
## 튜토리얼 탐색의 안개 걷기 횟수.
@export var tutorial_fog_clears: int = 0
## 첫 디펜스를 하는 성채(성벽). 맵 최상단 근처. 디펜스가 끝난 뒤 탐색은 여기서 시작한다.
@export var first_wall: Vector2i = Vector2i.ZERO
## 최후의 성채. 맵 가장 아래 가운데.
@export var last_wall: Vector2i = Vector2i.ZERO
## 칸에 있는 영웅과 NPC. 그 칸으로 들어가려고 하면 대화가 나온다.
@export var entities: Array[ExploreEntity] = []


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func cell_index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


## 이 칸에 있는 것. 없으면 null.
func entity_at(cell: Vector2i) -> ExploreEntity:
	for entity: ExploreEntity in entities:
		if entity.cell == cell:
			return entity
	return null
