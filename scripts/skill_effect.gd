class_name SkillEffect
extends Resource
## 스킬 효과 부품의 바탕. 스킬 하나는 이 부품 여러 개와 그 수치로 정의한다.
## 새 효과 종류는 이 클래스를 이어받아 `scripts/effects/`에 만든다.

## 이펙트 그림 (`data/vfx/`). 없으면 도형 반짝임으로 보인다. 어디에 어떤 크기로 놓는지는 부품마다 다르다.
@export var vfx: SkillVfx


## 효과를 적용한다.
func apply(_context: SkillContext) -> void:
	pass


## 조준 원의 반지름(px). 위치를 정하는 범위가 없으면 0.
func get_aim_radius_px() -> float:
	return 0.0


## 방향 스킬의 너비(px). 방향 스킬이 아니면 0.
func get_line_width_px() -> float:
	return 0.0


## 사각 범위 스킬의 조준 사각형 크기(px, 화면 기준 가로·세로). 사각 범위가 아니면 0.
func get_aim_rect_px(_monster_direction: Vector2) -> Vector2:
	return Vector2.ZERO
