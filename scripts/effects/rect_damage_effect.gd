class_name RectDamageEffect
extends SkillEffect
## 사각 범위 피해: 조준한 곳을 가운데로 한 사각형 안의 몬스터 모두에게 피해를 준다.
## 너비(width)는 몬스터가 다가오는 길을 가로지르는 쪽, 길이(length)는 다가오는 쪽이다.
## 디펜스(몬스터가 위에서 내려옴)에서는 가로로 긴 띠, 탐색 전투(몬스터가 오른쪽에서 옴)에서는 세로로 긴 띠가 된다.

## 너비와 길이(단위).
@export var width: float = 0.0
@export var length: float = 0.0
@export var damage: float = 0.0
@export var element: Element.Type = Element.Type.NONE


func apply(context: SkillContext) -> void:
	var along: Vector2 = context.monster_direction.normalized()
	var across: Vector2 = along.orthogonal()
	var half_width: float = Units.to_px(width) * 0.5
	var half_length: float = Units.to_px(length) * 0.5
	for monster: Monster in context.monsters.duplicate():
		var offset: Vector2 = monster.get_center() - context.point
		var r: float = monster.get_radius()
		if absf(offset.dot(across)) <= half_width + r and absf(offset.dot(along)) <= half_length + r:
			var top: Vector2 = monster.get_center() - Vector2(0.0, r)
			context.fx.add_damage_number(top, monster.take_damage((damage + context.damage_bonus) * context.damage_multiplier, element, false))
	context.fx.add_rect_flash(context.point, get_aim_rect_px(context.monster_direction), Element.COLORS[element])


## 조준 사각형의 크기(px): 화면 기준 (가로, 세로).
func get_aim_rect_px(monster_direction: Vector2) -> Vector2:
	var w: float = Units.to_px(width)
	var l: float = Units.to_px(length)
	# 몬스터가 세로로 오면 너비가 가로, 가로로 오면 너비가 세로.
	return Vector2(w, l) if absf(monster_direction.y) >= absf(monster_direction.x) else Vector2(l, w)
