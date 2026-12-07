extends SceneTree
## 던전 검사: 원래 맵의 모든 동굴 입구 칸마다 던전을 만들어, 시작 칸에서 나가는 칸·보스 무리·다른 무리·상자에 걸어서 닿는지 본다.
## godot --headless --path . -s res://tools/explore_map/dungeon_check.gd


func _initialize() -> void:
	var world: ExploreMapData = load("res://data/explore/prologue_map.tres")
	var caves: Array[Vector2i] = []
	for y: int in world.height:
		for x: int in world.width:
			if world.terrain_at(Vector2i(x, y)) == ExploreMapData.Terrain.CAVE:
				caves.append(Vector2i(x, y))
	var problems: int = 0
	var tiers: Dictionary = {}
	var started: int = Time.get_ticks_msec()
	for cave: Vector2i in caves:
		var d: ExploreMapData = DungeonGen.build(world, cave)
		var key: String = "%dx%d" % [d.width, d.height]
		tiers[key] = int(tiers.get(key, 0)) + 1
		var seen: Dictionary = {d.tutorial_start: true}
		var queue: Array[Vector2i] = [d.tutorial_start]
		var exit_ok: bool = false
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var n: Vector2i = c + dir
				if not d.has_cell(n) or seen.has(n):
					continue
				if d.terrain_at(n) == ExploreMapData.Terrain.CAVE:
					exit_ok = true
					continue
				if d.is_blocked(n):
					continue
				seen[n] = true
				queue.append(n)
		var msg: Array[String] = []
		if d.is_blocked(d.tutorial_start):
			msg.append("시작 칸이 막힘")
		if not exit_ok:
			msg.append("나가는 칸에 못 닿음")
		var boss: int = int(d.get_meta("boss_encounter", -1))
		if boss < 0:
			msg.append("보스 없음")
		for i: int in d.encounters.size():
			var e: ExploreEncounter = d.encounters[i]
			var reach: bool = false
			for y: int in range(e.area.position.y, e.area.end.y):
				for x: int in range(e.area.position.x, e.area.end.x):
					if seen.has(Vector2i(x, y)):
						reach = true
			if not reach:
				msg.append("무리 %d에 못 닿음" % i)
			if e.battle == null:
				msg.append("무리 %d 전투 없음" % i)
		for i: int in d.placed_item_cells.size():
			if not seen.has(d.placed_item_cells[i]):
				msg.append("상자 %d에 못 닿음" % i)
		if not msg.is_empty():
			problems += 1
			print("%s: %s" % [cave, ", ".join(msg)])
	print("동굴 %d곳, 크기 %s, 문제 %d곳, %dms" % [caves.size(), tiers, problems, Time.get_ticks_msec() - started])
	quit()
