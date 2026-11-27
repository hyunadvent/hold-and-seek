class_name AreaDamageEffect
extends SkillEffect
## 범위 피해: 스킬을 쓴 위치를 중심으로 반지름 안의 몬스터 모두에게 피해를 준다.

## 범위 반지름(px, 640x360 기준).
@export var radius: float = 32.0
## 몬스터 한 마리에게 주는 피해.
@export var damage: float = 10.0


func apply(point: Vector2, monsters: Array[Monster]) -> void:
	# 죽은 몬스터가 목록에서 빠지므로 복사본을 돈다.
	for monster: Monster in monsters.duplicate():
		if point.distance_to(monster.get_center()) <= radius:
			monster.take_damage(damage, false)


func get_radius() -> float:
	return radius
