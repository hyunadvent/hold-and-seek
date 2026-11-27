class_name MonsterSpeedTable
extends Resource
## 몬스터 이동 속도 4단계의 실제 속도(px/초). `data/monsters/speed_table.tres`에서 고친다.

enum Tier { SLOW, NORMAL, FAST, VERY_FAST }

@export var slow: float = 5.0
@export var normal: float = 10.0
@export var fast: float = 15.0
@export var very_fast: float = 20.0


func get_speed(tier: Tier) -> float:
	match tier:
		Tier.SLOW:
			return slow
		Tier.FAST:
			return fast
		Tier.VERY_FAST:
			return very_fast
		_:
			return normal
