class_name DefenseConfig
extends Resource
## 디펜스 한 판의 수치. `data/defense/` 아래 .tres 파일로 만든다.

## 이번 디펜스에 배치하는 영웅들 (1~5명). 성벽 가운데를 기준으로 좌우 대칭으로 선다.
@export var heroes: Array[HeroData] = []
## 모든 영웅에게 공통인 규칙 (스킬 해금 레벨 등).
@export var hero_rules: HeroRules
## 속성 몬스터가 자기와 같은 속성의 공격을 받을 때 받는 비율 (0.7 = 70%).
@export var same_element_damage_rate: float = 0.7
## 웨이브 형태: 모든 몬스터 없애기 / 타임어택(아직 만들지 않았다).
enum WaveType { KILL_ALL, TIME_ATTACK }
@export var wave_type: WaveType = WaveType.KILL_ALL
## 모든 몬스터 없애기: 이 웨이브에 나오는 몬스터 수.
@export var monster_count: int = 0
## 타임어택: 버텨야 하는 시간(초). (아직 쓰지 않는다)
@export var time_limit: float = 0.0
## 점수와 이동 칸수 계산.
@export var score_rules: ScoreRules
## 성벽 최대 내구도.
@export var wall_max_hp: int = 100
## 나오는 몬스터 (웨이브 구성이 정해지기 전까지 한 종류만).
@export var monster: MonsterData
## 배치 단계에 놓을 수 있는 장애물(판) 개수.
@export var obstacle_count: int = 5
## 판 하나의 길이(px, 640x360 기준).
@export var obstacle_length: float = 48.0
## 판의 두께(px).
@export var obstacle_thickness: float = 6.0
## 판에 막혀 미끄러지는 동안의 이동 속도 배율. 0.7이면 30% 느려진다.
@export var obstacle_slow_multiplier: float = 0.7
## 병력 수. 화살 발사 속도가 여기에 비례한다.
@export var troop_count: int = 20
## 병력이 쏘는 화살의 수치.
@export var troops: TroopData
## 몬스터 속도 단계표.
@export var speed_table: MonsterSpeedTable
## 몬스터가 한 마리씩 나오는 간격(초).
@export var spawn_interval: float = 1.5
