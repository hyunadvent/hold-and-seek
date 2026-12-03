class_name SkillData
extends Resource
## 스킬 하나 = 효과 부품들 + 수치. 거리는 화면 높이 100 기준 단위다.
## 수치만 다른 스킬은 코드 수정 없이 데이터만 바꾸면 된다.

## 스킬을 쓰는 방식.
## - POINT: 버튼(숫자키)을 누르면 영웅이 선택되고, 전장을 눌러 위치를 정한다.
## - INSTANT: 누르는 즉시 쓴다 (선택·조준 없음).
## - HERO: 버튼을 누른 뒤 성벽 위 영웅을 눌러 대상을 고른다.
## - DIRECTION: 버튼을 누른 뒤 전장을 눌러 영웅 자리에서 쏠 방향을 정한다.
enum Targeting { POINT, INSTANT, HERO, DIRECTION }

@export var display_name: String = ""
## 스킬 버튼에 보일 16x16 아이콘. 없으면 글자만 보인다.
@export var icon: Texture2D
## 스킬바 설명에 보일 짧은 설명.
@export_multiline var description: String = ""
@export var targeting: Targeting = Targeting.POINT
## 다시 쓸 수 있을 때까지 걸리는 시간(초).
@export var cooldown: float = 0.0
## POINT 스킬의 사거리(단위): 영웅에서 이 거리 안에만 조준할 수 있다. 0이면 제한 없음.
@export var cast_range: float = 0.0
## 연속 사용 횟수. 2면 두 번 써야 쿨타임이 돈다.
@export var charges: int = 1
## 연속 사용: 앞 사용 뒤 이 시간(초) 안에 다음을 써야 한다. 지나면 쿨타임이 돈다.
@export var charge_window: float = 0.0
## 스킬을 쓰면 차례대로 적용되는 효과 부품들.
@export var effects: Array[SkillEffect] = []


func cast(context: SkillContext) -> void:
	for effect: SkillEffect in effects:
		effect.apply(context)


func get_aim_radius_px() -> float:
	var radius: float = 0.0
	for effect: SkillEffect in effects:
		radius = maxf(radius, effect.get_aim_radius_px())
	return radius


func get_line_width_px() -> float:
	var width: float = 0.0
	for effect: SkillEffect in effects:
		width = maxf(width, effect.get_line_width_px())
	return width


func get_cast_range_px() -> float:
	return Units.to_px(cast_range)


## 사각 범위 스킬의 조준 사각형 크기(px). 사각 범위가 없으면 0.
func get_aim_rect_px(monster_direction: Vector2) -> Vector2:
	var size: Vector2 = Vector2.ZERO
	for effect: SkillEffect in effects:
		size = size.max(effect.get_aim_rect_px(monster_direction))
	return size
