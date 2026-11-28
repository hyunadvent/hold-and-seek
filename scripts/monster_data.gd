class_name MonsterData
extends Resource
## 몬스터 한 종류의 수치. `data/monsters/` 아래 .tres 파일로 만든다.

## 공격 방식.
enum AttackKind { MELEE, RANGED }
## 이동 방식.
enum Movement { GROUND, FLYING }

@export var display_name: String = ""
## 근접 / 원거리. (원거리 공격 동작은 9번에서 만든다. 지금은 근접과 똑같이 움직인다.)
@export var attack_kind: AttackKind = AttackKind.MELEE
## 지상 / 비행. 비행 몬스터는 장애물(판)을 넘어 날아간다.
@export var movement: Movement = Movement.GROUND
## 등급. 등급이 높을수록 체력이 많다 (노멀 1등급 = 체력 50).
@export var grade: int = 1
@export var element: Element.Type = Element.Type.NONE
## 한 변의 크기(px, 640x360 기준). 몬스터 종류마다 다르다.
@export var size: int = 16
## 내려오는 속도 단계. 단계별 실제 속도는 `data/monsters/speed_table.tres`에 있다.
@export var speed_tier: MonsterSpeedTable.Tier = MonsterSpeedTable.Tier.NORMAL
## 최대 체력.
@export var max_hp: float = 50.0
## 시야(단위). 성벽 앞에 내려간 영웅이 이 거리 안에 들어오면 그 영웅을 먼저 공격한다.
@export var sight: float = 20.0
## 성벽을 한 번 때릴 때 깎는 내구도.
@export var attack_damage: int = 1
## 공격 간격(초).
@export var attack_interval: float = 1.0
## 임시 그림 색.
@export var color: Color = Color.WHITE


## 성벽 위에 있는 영웅을 공격할 수 있는지. 근접-지상 몬스터는 성벽 위 영웅에게 닿지 않는다.
func can_attack_hero_on_wall() -> bool:
	return not (attack_kind == AttackKind.MELEE and movement == Movement.GROUND)
