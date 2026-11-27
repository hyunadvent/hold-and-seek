class_name SkillData
extends Resource
## 스킬 하나 = 효과 부품들 + 수치. `data/skills/` 아래 .tres 파일로 만든다.
## 수치만 다른 스킬은 코드 수정 없이 .tres만 추가하면 된다.

@export var display_name: String = ""
## 다시 쓸 수 있을 때까지 걸리는 시간(초).
@export var cooldown: float = 5.0
## 스킬을 쓰면 차례대로 적용되는 효과 부품들.
@export var effects: Array[SkillEffect] = []


func cast(point: Vector2, monsters: Array[Monster]) -> void:
	for effect: SkillEffect in effects:
		effect.apply(point, monsters)


## 조준 원의 반지름: 효과 부품 중 가장 넓은 범위.
func get_aim_radius() -> float:
	var radius: float = 0.0
	for effect: SkillEffect in effects:
		radius = maxf(radius, effect.get_radius())
	return radius
