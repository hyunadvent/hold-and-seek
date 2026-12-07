class_name MonsterData
extends Resource
## 몬스터 한 종류의 수치. `data/monsters/` 아래 .tres 파일로 만든다.

## 공격 방식.
enum AttackKind { MELEE, RANGED }
## 이동 방식.
enum Movement { GROUND, FLYING }

@export var display_name: String = ""
## 근접 / 원거리. 원거리는 사거리까지 와서 멈추고 쏜다.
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
## 탐색 전투의 이동 속도 배율. 기본 이동 속도(영웅과 같음)에 곱한다. 특수 몬스터만 1.5(+50%), 0.5(-50%)처럼 바꾼다.
@export var battle_speed_rate: float = 1.0
## 최대 체력.
@export var max_hp: float = 50.0
## 방어력: 받는 피해 한 번마다 이만큼 줄어든다 (공격 15, 방어력 2면 13).
@export var defense: float = 0.0
## 시야(단위). 성벽 앞에 내려간 영웅이 이 거리 안에 들어오면 그 영웅을 먼저 공격한다.
@export var sight: float = 20.0
## 원거리 몬스터: 사거리(단위)와 투사체 속도(단위/초).
@export var attack_range: float = 0.0
@export var projectile_speed: float = 0.0
## 한 번 공격할 때의 피해 (성벽 내구도, 또는 영웅 체력).
@export var attack_damage: int = 1
## 공격 간격(초).
@export var attack_interval: float = 1.0
## 임시 그림 색.
@export var color: Color = Color.WHITE
## 몬스터 그림 (탐색 전투). 애니메이션 idle, walk, attack, 오른쪽을 보는 옆모습. 없으면 색 네모로 그린다.
@export var sprite_frames: SpriteFrames
## 그림 한 칸 안의 발 위치(px)와 그림 1픽셀이 화면 몇 픽셀인지 (영웅 스프라이트와 같은 2배가 기본).
@export var sprite_origin: Vector2 = Vector2(50, 57)
@export var sprite_scale: float = 2.0
## 원거리 몬스터의 쏘기 그림에서 화살을 놓는 칸 (0부터). 0보다 크면 쏘는 순간이 이 칸에 오게 그림을 미리 시작한다 (쏘는 때는 그대로).
@export var shot_release_frame: int = 0


## 성벽 위에 있는 영웅을 공격할 수 있는지. 근접-지상 몬스터는 성벽 위 영웅에게 닿지 않는다.
func can_attack_hero_on_wall() -> bool:
	return not (attack_kind == AttackKind.MELEE and movement == Movement.GROUND)
