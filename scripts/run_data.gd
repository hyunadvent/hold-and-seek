class_name RunData
extends Resource
## 회차마다 초기화되는 데이터. 새 회차를 시작하면 새로 만든다.
## (나중에 들어갈 것: 보유 영웅, 아이템과 장비, 남은 근원, 맵 위치)

## 지금 몇 번째 판인지. 한 판 = 디펜스 1회 + 탐색 1회. 디펜스를 시작할 때 1 오른다.
## 0이면 첫 디펜스 전(튜토리얼 탐색)이다.
@export var round: int = 0
## 이번 탐색에서 남은 안개 걷기 횟수 (직전 디펜스 점수로 정해진다).
## 새 칸이 밝혀지는 이동 한 번에 1회 쓴다. 이미 밝혀진 곳 안에서는 횟수를 쓰지 않고 계속 돌아다닌다.
@export var fog_clears: int = 0
## 탐색 맵에서 주인공 일행이 있는 칸.
@export var explore_cell: Vector2i = Vector2i.ZERO
