class_name BasicAttackData
extends Resource
## 영웅의 기본 공격. 전투 중 쿨타임마다 알아서 쓴다. 거리는 화면 높이 100 기준 단위다.

enum Kind { RANGED, MELEE }

@export var display_name: String = ""
@export var kind: Kind = Kind.RANGED
@export var damage: float = 0.0
## 사거리. 원거리는 이 거리 안의 몬스터를 노린다. 근접은 사거리를 쓰지 않고 아래 "범위"로 친다.
## 근접은 성벽에 붙은 몬스터에게 걸어가서, 영웅 앞쪽 반원(지름 = 범위) 안의 몬스터를 모두 친다.
@export var attack_range: float = 0.0
## 범위(지름). 원거리 광역이면 맞은 곳 둘레가 이 크기만큼 함께 맞는다. 0이면 한 마리만.
## 근접은 앞쪽 반원의 크기(지름)다.
@export var area: float = 0.0
@export var element: Element.Type = Element.Type.NONE
@export var cooldown: float = 0.0
## 원거리 투사체 속도(단위/초). 설계에 없어 임시로 정한 값이다.
@export var projectile_speed: float = 0.0
