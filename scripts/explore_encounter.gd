class_name ExploreEncounter
extends Resource
## 탐색 맵에 숨어 있는 몬스터 무리. 맵에는 아무것도 보이지 않고(다른 칸과 구별이 안 된다),
## 일행이 이 범위의 칸에 발을 들이면 갑자기 탐색 전투가 시작된다.
## 이기면 사라진다. [임시] 지면 들어오기 직전 칸으로 돌아가고 몬스터는 그대로 남는다.

## 이 무리가 숨어 있는 칸들 (이 안의 어느 칸에 들어서도 만난다).
@export var area: Rect2i = Rect2i()
## 만나면 하는 전투. 영웅(heroes)이 비어 있으면 지금 일행이 싸운다.
@export var battle: BattleData
