class_name DefenseConfig
extends Resource
## 디펜스 한 판의 수치. `data/defense/` 아래 .tres 파일로 만든다.

## 스테이지 이름 (몬스터 정보 화면 제목에 보인다). 비어 있으면 보이지 않는다.
@export var stage_name: String = ""
## 이번 디펜스에 배치하는 영웅들 (1~5명). 성벽 가운데를 기준으로 좌우 대칭으로 선다.
@export var heroes: Array[HeroData] = []
## 모든 영웅에게 공통인 규칙 (스킬 해금 레벨 등).
@export var hero_rules: HeroRules
## 속성 몬스터가 자기와 같은 속성의 공격을 받을 때 받는 비율 (0.7 = 70%).
@export var same_element_damage_rate: float = 0.7
## 웨이브 형태: 모든 몬스터 없애기 / 타임어택(아직 만들지 않았다).
enum WaveType { KILL_ALL, TIME_ATTACK }
@export var wave_type: WaveType = WaveType.KILL_ALL
## 타임어택: 버텨야 하는 시간(초). (아직 쓰지 않는다)
@export var time_limit: float = 0.0
## 점수와 안개 걷기 횟수 계산.
@export var score_rules: ScoreRules
## 성벽 최대 내구도.
@export var wall_max_hp: int = 100
## 나오는 몬스터 종류와 종류별 수 (monsters[i]가 monster_counts[i]마리). 웨이브를 시작할 때 섞어서 차례로 내보낸다.
## (웨이브 구성은 아직 정하지 않았다. 시험용 구성이다.)
@export var monsters: Array[MonsterData] = []
@export var monster_counts: Array[int] = []
## 보스 (없으면 비워 둔다). 일반 몬스터가 boss_spawn_ratio만큼 나왔을 때 한 마리 나온다.
## 보스까지 처치해야 "모든 몬스터 없애기" 승리다.
@export var boss: BossData
@export var boss_spawn_ratio: float = 0.0


## 배치 단계에 놓을 수 있는 장애물(판) 개수.
@export var obstacle_count: int = 5
## 판 하나의 길이(px, 640x360 기준).
@export var obstacle_length: float = 48.0
## 판의 두께(px).
@export var obstacle_thickness: float = 6.0
## 판에 막혀 미끄러지는 동안의 이동 속도 배율. 0.7이면 30% 느려진다.
@export var obstacle_slow_multiplier: float = 0.7
## 판 하나의 내구도. 근접-지상 보스가 판을 때려서 0이 되면 판이 부서진다.
## 시험용 보스(1초마다 20)를 5~10초 막도록 임시로 정한 값이다.
@export var obstacle_max_hp: float = 0.0
## 병력 수. 화살 발사 속도가 여기에 비례한다.
@export var troop_count: int = 20
## 병력이 쏘는 화살의 수치.
@export var troops: TroopData
## 몬스터 속도 단계표.
@export var speed_table: MonsterSpeedTable
## 몬스터가 한 마리씩 나오는 간격(초).
@export var spawn_interval: float = 1.5



## 일반 몬스터 수 (보스 제외).
func get_normal_count() -> int:
	var total: int = 0
	for count: int in monster_counts:
		total += count
	return total


## 이 웨이브에서 처치해야 하는 전체 수 (보스 포함).
func get_total_count() -> int:
	return get_normal_count() + (1 if boss != null else 0)


## 종류별 수만큼 몬스터를 담아 섞은 나오는 순서.
func build_spawn_order() -> Array[MonsterData]:
	var order: Array[MonsterData] = []
	for i: int in mini(monsters.size(), monster_counts.size()):
		for n: int in monster_counts[i]:
			order.append(monsters[i])
	order.shuffle()
	return order
## 몬스터를 잡을 때 아이템이 떨어지는 확률 (0이면 떨어지지 않는다). 떨어진 아이템은 몬스터가 죽은 자리에 남고,
## 디펜스가 끝난 뒤 탐색에서 그 칸으로 가면 줍는다.
@export var item_drop_rate: float = 0.0
## 떨어지는 아이템 (이 중에서 하나를 고른다).
@export var item_drop_pool: Array[ItemData] = []
## 이 디펜스의 마지막 몬스터가 죽을 때 반드시 떨어지는 아이템 (없으면 null). 확률 드랍과 따로다.
@export var last_monster_drop: ItemData
## 처치 수에 따라 돌리는 아이템 룰렛 (없으면 돌리지 않는다).
@export var roulette: RouletteData
## 2D 조명의 어두운 정도 (BattleLighting, 전장 전체에 곱한다). 흰색이면 조명 전과 같은 밝기이고 불빛·스킬 빛만 더해진다.
## 스테이지마다 정한다 (사용자 결정). [임시] 지금은 모두 흰색. 시험용 해 질 녘은 `-- --ambient=dusk` (0.66, 0.64, 0.72).
@export var ambient: Color = Color.WHITE
