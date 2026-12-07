class_name MapEditorCheck
extends RefCounted
## 맵 에디터가 저장한 뒤 하는 검사: 정해진 연출의 길이 막히지 않았는지, 맵 물건에 걸어서 닿는지.
## 걷기 판정은 탐색과 같다 (ExploreMapData.is_blocked, 영웅·NPC·근원지·팻말 칸은 들어가지 못한다. 합류하는 영웅 칸은 지나간다).


static func run(map: ExploreMapData) -> Array[String]:
	var lines: Array[String] = []
	var problems: int = 0
	var entity_cells: Dictionary = {}
	# 대화 뒤 일행에 합류해 사라지는 영웅(멀린)은 막지 않는 것으로 본다.
	for entity: ExploreEntity in map.entities:
		if not entity.joins_party:
			entity_cells[entity.cell] = true
	var walkable: Callable = func(cell: Vector2i) -> bool:
		return map.has_cell(cell) and not map.is_blocked(cell) and not entity_cells.has(cell)
	# 1. 후퇴 길 (저절로 걷는 길: 점과 점 사이를 가로 → 세로로)
	var path: Array[Vector2i] = map.get_retreat_path()
	var blocked: Array[Vector2i] = []
	for cell: Vector2i in path:
		if not walkable.call(cell):
			blocked.append(cell)
	if blocked.is_empty():
		lines.append("통과  후퇴 길 %d칸에 막힌 칸이 없습니다" % path.size())
	else:
		problems += 1
		lines.append("문제  후퇴 길에 막힌 칸 %d개: %s" % [blocked.size(), _cells_text(blocked)])
	if not map.retreat_waypoints.is_empty():
		if map.retreat_waypoints[0] != map.first_wall_back:
			problems += 1
			lines.append("문제  후퇴 길 첫 점이 첫 성채 뒤쪽 사다리 아래 칸 %s가 아닙니다" % _cell_text(map.first_wall_back))
		if map.retreat_waypoints[-1] != map.last_wall:
			problems += 1
			lines.append("문제  후퇴 길 끝 점이 최후의 성채 사다리 칸 %s가 아닙니다" % _cell_text(map.last_wall))
	var on_path: Dictionary = {}
	for cell: Vector2i in path:
		on_path[cell] = true
	for i: int in map.retreat_dropoffs.size():
		if not on_path.has(map.retreat_dropoffs[i]):
			problems += 1
			lines.append("문제  후퇴 중 영웅이 사라지는 칸 %d %s가 후퇴 길 위에 없습니다" % [i + 1, _cell_text(map.retreat_dropoffs[i])])
	if not on_path.has(map.retreat_stop):
		problems += 1
		lines.append("문제  후퇴 길에 멈추는 칸 %s가 후퇴 길 위에 없습니다" % _cell_text(map.retreat_stop))
	# 2. 걸어서 닿는 곳: 튜토리얼 시작 칸과 최후의 성채에서 퍼져 나간다.
	var reach_tutorial: Dictionary = _reach(map.tutorial_start, walkable)
	var reach_last: Dictionary = _reach(map.last_wall, walkable)
	if reach_tutorial.has(map.first_wall):
		lines.append("통과  튜토리얼 시작 칸에서 첫 성채까지 걸어갈 수 있습니다")
	else:
		problems += 1
		lines.append("문제  튜토리얼 시작 칸 %s에서 첫 성채 %s까지 걸어갈 수 없습니다" % [_cell_text(map.tutorial_start), _cell_text(map.first_wall)])
	if map.travel_stop.x >= 0 and not reach_tutorial.has(map.travel_stop):
		problems += 1
		lines.append("문제  성벽으로 가는 길에 멈추는 칸 %s에 걸어서 닿지 않습니다" % _cell_text(map.travel_stop))
	if reach_tutorial.has(map.first_wall_back):
		lines.append("통과  첫 성채 밖에서 성문으로 안뜰에 들어갈 수 있습니다")
	else:
		problems += 1
		lines.append("문제  첫 성채 안뜰 %s에 걸어서 들어갈 수 없습니다 (성문이 막혔는지 확인)" % _cell_text(map.first_wall_back))
	var reach_any: Callable = func(cell: Vector2i) -> bool: return reach_tutorial.has(cell) or reach_last.has(cell)
	# 3. 맵 물건: 영웅·근원지·팻말은 옆 칸에, 놓인 아이템과 숨은 무리는 그 칸에 닿아야 한다.
	for entity: ExploreEntity in map.entities:
		var ok: bool = false
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if reach_any.call(entity.cell + direction):
				ok = true
		if not ok:
			problems += 1
			lines.append("문제  %s %s 옆 칸에 걸어서 닿지 않습니다" % [_entity_name(entity), _cell_text(entity.cell)])
		# 2차: 놓거나 속성을 바꾼 물건에 빠진 것
		if entity.kind == ExploreEntity.Kind.HERO and entity.hero == null:
			problems += 1
			lines.append("문제  영웅 칸 %s에 영웅이 정해지지 않았습니다" % _cell_text(entity.cell))
		if entity.dialogue != "" and not FileAccess.file_exists(entity.dialogue):
			problems += 1
			lines.append("문제  %s %s의 대화 파일이 없습니다: %s" % [_entity_name(entity), _cell_text(entity.cell), entity.dialogue])
		elif entity.dialogue == "" and entity.kind != ExploreEntity.Kind.SOURCE:
			lines.append("참고  %s %s에 대화 파일이 없습니다 (다가가도 아무 말이 없습니다)" % [_entity_name(entity), _cell_text(entity.cell)])
		if entity.kind == ExploreEntity.Kind.SOURCE and entity.dialogue == "" and entity.guard_battle == null:
			lines.append("참고  %s %s는 대화도 지키는 전투도 없어 이름만 알립니다" % [_entity_name(entity), _cell_text(entity.cell)])
	for i: int in map.placed_item_cells.size():
		if not reach_any.call(map.placed_item_cells[i]):
			problems += 1
			lines.append("문제  놓인 아이템 칸 %s에 걸어서 닿지 않습니다" % _cell_text(map.placed_item_cells[i]))
	for i: int in map.placed_item_cells.size():
		if i >= map.placed_items.size() or map.placed_items[i] == null:
			problems += 1
			lines.append("문제  놓인 아이템 칸 %s에 아이템이 정해지지 않았습니다" % _cell_text(map.placed_item_cells[i]))
	for encounter: ExploreEncounter in map.encounters:
		var area: Rect2i = encounter.area
		if encounter.battle == null:
			problems += 1
			lines.append("문제  숨은 무리 %s에 전투가 정해지지 않았습니다" % _cell_text(area.position))
		var blocked_count: int = 0
		var reached: bool = false
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if not walkable.call(cell):
					blocked_count += 1
				elif reach_any.call(cell):
					reached = true
		if not reached:
			problems += 1
			lines.append("문제  숨은 무리 %s에 걸어서 닿지 않습니다" % _cell_text(area.position))
		elif blocked_count > 0:
			lines.append("참고  숨은 무리 %s 범위에 막힌 칸이 %d개 있습니다" % [_cell_text(area.position), blocked_count])
	lines.append("영웅·근원지·팻말 %d, 놓인 아이템 %d, 숨은 무리 %d곳을 검사했습니다" % [map.entities.size(), map.placed_item_cells.size(), map.encounters.size()])
	lines.insert(0, "검사: 문제 없음" if problems == 0 else "검사: 문제 %d개" % problems)
	return lines


## start에서 걸어서 닿는 칸 (상하좌우).
static func _reach(start: Vector2i, walkable: Callable) -> Dictionary:
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if seen.has(next) or not walkable.call(next):
				continue
			seen[next] = true
			queue.append(next)
	return seen


static func _entity_name(entity: ExploreEntity) -> String:
	match entity.kind:
		ExploreEntity.Kind.HERO:
			return "영웅 " + (entity.hero.display_name if entity.hero != null else "?")
		ExploreEntity.Kind.SOURCE:
			return entity.npc_name
		ExploreEntity.Kind.SIGN:
			return "팻말"
	return entity.npc_name


static func _cell_text(cell: Vector2i) -> String:
	return "(%d, %d)" % [cell.x, cell.y]


static func _cells_text(cells: Array[Vector2i]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in mini(cells.size(), 6):
		parts.append(_cell_text(cells[i]))
	return ", ".join(parts) + (" …" if cells.size() > 6 else "")
