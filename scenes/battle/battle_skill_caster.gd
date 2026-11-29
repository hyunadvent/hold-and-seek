class_name BattleSkillCaster
extends SkillCaster
## 탐색 전투(횡스크롤)의 액티브 스킬. 디펜스의 스킬 사용·조준·쿨타임·연출을 그대로 쓰고,
## 횡스크롤에 맞지 않는 두 곳만 바꾼다.
##  - 자동 사용의 대상: 성벽에 가장 가까운 몬스터 → 영웅 쪽(왼쪽)에 가장 가까운 몬스터
##  - 위치 지정 스킬의 사거리 표시: 위쪽 반원 → 원 전체


func _closest_to_wall(origin: Vector2, reach: float) -> Monster:
	var best: Monster = null
	for monster: Monster in _monsters:
		if reach > 0.0 and origin.distance_to(monster.get_center()) > reach:
			continue
		if best == null or monster.position.x < best.position.x:
			best = monster
	return best


func _draw_aim(slot: Slot) -> void:
	if slot.skill.targeting != SkillData.Targeting.POINT:
		super._draw_aim(slot)
		return
	_draw_selected_hero(slot.hero_index)
	var origin: Vector2 = _squad.get_front_point(slot.hero_index)
	var reach: float = slot.skill.get_cast_range_px()
	if reach > 0.0:
		draw_arc(origin, reach, 0.0, TAU, 64, RANGE_COLOR, 1.0)
	var point: Vector2 = _clamp_to_range(slot, _aim_point.round()).round()
	var radius: float = slot.skill.get_aim_radius_px()
	draw_dashed_line(origin, point, Color(SELECT_COLOR, 0.6), 1.0, 3.0)
	draw_circle(point, radius, AIM_FILL)
	draw_arc(point, radius, 0.0, TAU, 32, AIM_COLOR, 1.0)
