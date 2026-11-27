class_name DefenseConfig
extends Resource
## 디펜스 한 판의 수치. `data/defense/` 아래 .tres 파일로 만든다.

## 성벽 최대 내구도.
@export var wall_max_hp: int = 100
## 나오는 몬스터 (웨이브 구성이 정해지기 전까지 한 종류만).
@export var monster: MonsterData
## 병력 수. 화살 발사 속도가 여기에 비례한다.
@export var troop_count: int = 20
## 병력이 쏘는 화살의 수치.
@export var troops: TroopData
## 몬스터 속도 단계표.
@export var speed_table: MonsterSpeedTable
## 몬스터가 한 마리씩 나오는 간격(초).
@export var spawn_interval: float = 1.5
