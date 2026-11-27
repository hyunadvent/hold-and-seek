class_name SkillEffect
extends Resource
## 스킬 효과 부품의 바탕. 스킬 하나는 이 부품 여러 개와 그 수치로 정의한다.
## 새 효과 종류(단일 피해, 감속, 치유 등)는 이 클래스를 이어받아 만든다.


## 효과를 적용한다. point는 스킬을 쓴 위치(640x360 좌표), monsters는 살아 있는 몬스터들이다.
func apply(_point: Vector2, _monsters: Array[Monster]) -> void:
	pass


## 이 효과가 미치는 범위의 반지름(px). 범위가 없는 효과는 0이다. 조준 원 크기에 쓴다.
func get_radius() -> float:
	return 0.0
