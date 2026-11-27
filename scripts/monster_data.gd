class_name MonsterData
extends Resource
## 몬스터 한 종류의 수치. `data/monsters/` 아래 .tres 파일로 만든다.

@export var display_name: String = ""
## 한 변의 크기(px, 640x360 기준). 몬스터 종류마다 다르다.
@export var size: int = 16
## 내려오는 속도 단계. 단계별 실제 속도는 `data/monsters/speed_table.tres`에 있다.
@export var speed_tier: MonsterSpeedTable.Tier = MonsterSpeedTable.Tier.NORMAL
## 최대 체력.
@export var max_hp: int = 10
## 성벽을 한 번 때릴 때 깎는 내구도.
@export var attack_damage: int = 1
## 공격 간격(초).
@export var attack_interval: float = 1.0
## 임시 그림 색.
@export var color: Color = Color.WHITE
