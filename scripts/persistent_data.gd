class_name PersistentData
extends Resource
## 회차를 넘어 유지되는 데이터. 새 회차를 시작해도 초기화하지 않는다.
## (나중에 들어갈 것: 주인공 레벨과 스킬, 밝혀 둔 맵 칸, 다회차 기록)

## 지금 몇 회차인지 (1부터).
@export var cycle: int = 1
