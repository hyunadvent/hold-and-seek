class_name PersistentData
extends Resource
## 회차를 넘어 유지되는 데이터. 새 회차를 시작해도 초기화하지 않는다.
## (나중에 들어갈 것: 주인공 레벨과 스킬, 밝혀 둔 맵 칸, 다회차 기록)

## 지금 몇 회차인지 (1부터).
@export var cycle: int = 1
## 탐색 맵에서 밝혀진 칸 (칸마다 1 = 밝혀짐). 다음 회차에 일부만 다시 가려진다.
@export var revealed: PackedByteArray = PackedByteArray()
## 처음 아이템을 얻었을 때 장비 화면 여는 법(I 키) 안내를 봤는지 (프롤로그 장착 안내, 한 번만).
@export var saw_equip_tip: bool = false
