class_name DungeonGen
## 동굴 던전 만들기 (사용자 요청: 동굴 입구에 들어가면 던전. 동굴 속 작은 맵, 안에서는 안개 걷기 횟수를 쓰지 않는다,
## 회차마다 다시 채워진다, 동굴 입구마다 자동으로 만든다).
## 동굴 칸 좌표를 씨앗으로 늘 같은 던전이 나온다. 최후의 성채에서 멀수록 넓고 강하다 (단계 0~2). 모양과 수치는 모두 [임시].
## - 바닥은 돌길(PAVED), 벽은 바위(ROCK)다. 아래 가운데의 동굴 입구 칸(CAVE)이 나가는 곳이다 (그 칸으로 가면 원래 맵의 동굴 앞으로 나간다).
## - 방(울퉁불퉁한 덩이)들을 굴(한두 칸, 구불구불)로 잇는다 (가까운 것끼리 가지 치듯, 고리 하나).
## - 입구에서 가장 먼 방이 주인의 방: 그 방 가운데에 보스 무리(보상 아이템 둘). 다른 방은 숨은 무리, 상자(놓인 아이템), 빈 방.
## - 방에 물웅덩이(호수)와 뼈·부서진 무기(부서진 무기 칸)를 조금 둔다.

const T := ExploreMapData.Terrain
const HOME: Vector2i = Vector2i(104, 440)
## 단계마다 [가로, 세로, 방 수].
const SIZES: Array = [[30, 20, 4], [36, 24, 6], [42, 28, 8]]
## 단계마다 방에 숨은 무리 전투.
const BATTLES: Array = [
	["res://data/battle/explore_slime_pack.tres", "res://data/battle/explore_goblin_pack.tres"],
	["res://data/battle/explore_goblin_pack.tres", "res://data/battle/explore_goblin_archers.tres", "res://data/battle/explore_big_slime_pack.tres"],
	["res://data/battle/explore_goblin_archers.tres", "res://data/battle/explore_big_slime_pack.tres", "res://data/battle/explore_ogre_band.tres"],
]
## 단계마다 상자 아이템.
const ITEMS: Array = [
	["old_dagger", "wooden_shield", "leather_armor", "short_bow", "apprentice_staff", "apprentice_longsword", "leather_shield"],
	["leather_armor", "chain_armor", "mana_ring", "swift_ring", "short_bow", "apprentice_longsword"],
	["chain_armor", "mana_ring", "swift_ring", "focus_necklace", "guardian_necklace"],
]
## 단계마다 보스 무리 [몬스터 경로, 수]와 보상 아이템 둘을 고를 단계.
const BOSSES: Array = [
	[["res://data/monsters/battle_temp_ogre.tres", 1], ["res://data/monsters/battle_temp_goblin.tres", 4]],
	[["res://data/monsters/battle_temp_ogre.tres", 2], ["res://data/monsters/battle_temp_goblin.tres", 3], ["res://data/monsters/battle_temp_archer.tres", 3]],
	[["res://data/monsters/battle_temp_ogre.tres", 3], ["res://data/monsters/battle_temp_archer.tres", 5], ["res://data/monsters/battle_temp_goblin.tres", 4]],
]
const REWARD_TIER: Array[int] = [1, 2, 2]


## 원래 맵(world)의 동굴 칸 cave의 던전. 보스 무리 번호는 meta "boss_encounter".
static func build(world: ExploreMapData, cave: Vector2i) -> ExploreMapData:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(cave.x * 7919, cave.y * 104729))
	var d: float = Vector2(cave - HOME).length()
	var region: int = world.region_at(cave)
	var tier: int = 0 if d < 60.0 else (1 if d < 150.0 else 2)
	if region == 0:
		tier = 2
	var size: Array = SIZES[tier]
	var w: int = size[0]
	var h: int = size[1]
	var map: ExploreMapData = ExploreMapData.new()
	map.width = w
	map.height = h
	map.cell_size = world.cell_size
	map.place_scale = world.place_scale
	map.reveal_radius = world.reveal_radius
	map.region_names = [world.region_name_at(cave) + " 동굴"]
	map.region_height = h
	map.fixed_region = region
	# 성채는 없다 (맵 밖 멀리)
	map.first_wall = Vector2i(-10000, -10000)
	map.last_wall = Vector2i(-10000, -10000)
	map.first_wall_back = map.first_wall
	map.retreat_stop = Vector2i(-1, -1)
	var grid: PackedByteArray = PackedByteArray()
	grid.resize(w * h)
	grid.fill(T.ROCK)
	# --- 방 ---
	var entrance: Vector2i = Vector2i(w / 2, h - 2)
	var rooms: Array[Vector2i] = [Vector2i(w / 2, h - 6)]
	var tries: int = 0
	while rooms.size() < int(size[2]) and tries < 400:
		tries += 1
		var c: Vector2i = Vector2i(rng.randi_range(5, w - 6), rng.randi_range(4, h - 8))
		var ok: bool = true
		for other: Vector2i in rooms:
			if Vector2(c - other).length() < 8.0:
				ok = false
				break
		if ok:
			rooms.append(c)
	var radii: Array[Vector2] = []
	for i: int in rooms.size():
		var r: Vector2 = Vector2(rng.randf_range(2.6, 4.4), rng.randf_range(2.0, 3.2))
		if i == 0:
			r = Vector2(3.2, 2.4)
		radii.append(r)
		_blob(grid, w, h, rooms[i], r, rng)
	# 입구 굴: 나가는 칸 → 첫 방
	for y: int in range(rooms[0].y, entrance.y):
		_cell_set(grid, w, h, Vector2i(entrance.x, y), T.PAVED)
	_cell_set(grid, w, h, entrance, T.CAVE)
	# --- 굴: 가까운 것끼리 가지 치듯 (프림) + 고리 하나 ---
	var joined: Array[int] = [0]
	var links: Array = []
	while joined.size() < rooms.size():
		var best: Array = []
		var best_d: float = INF
		for i: int in rooms.size():
			if joined.has(i):
				continue
			for j: int in joined:
				var dd: float = Vector2(rooms[i] - rooms[j]).length()
				if dd < best_d:
					best_d = dd
					best = [j, i]
		joined.append(best[1])
		links.append(best)
	if rooms.size() > 3:
		links.append([rooms.size() - 1, rng.randi_range(1, rooms.size() - 2)])
	for link: Array in links:
		_tunnel(grid, w, h, rooms[link[0]], rooms[link[1]], rng)
	# --- 바깥 둘레는 늘 바위 ---
	for x: int in w:
		_cell_set(grid, w, h, Vector2i(x, 0), T.ROCK)
	for y: int in h:
		_cell_set(grid, w, h, Vector2i(0, y), T.ROCK)
		_cell_set(grid, w, h, Vector2i(w - 1, y), T.ROCK)
	for x: int in w:
		if x != entrance.x:
			_cell_set(grid, w, h, Vector2i(x, h - 1), T.ROCK)
	# --- 입구에서 가장 먼 방 = 주인의 방 ---
	var start: Vector2i = entrance + Vector2i.UP
	var dist: Dictionary = _distances(grid, w, h, start)
	var boss_room: int = 1
	for i: int in range(1, rooms.size()):
		if dist.get(rooms[i], -1) > dist.get(rooms[boss_room], -1):
			boss_room = i
	map.tutorial_start = start
	# --- 방 안에 둘 것 ---
	var encounters: Array[ExploreEncounter] = []
	var items: Array[ItemData] = []
	var item_cells: Array[Vector2i] = []
	for i: int in range(1, rooms.size()):
		var c: Vector2i = rooms[i]
		if not dist.has(c):
			continue
		if i == boss_room:
			var boss: ExploreEncounter = ExploreEncounter.new()
			boss.area = Rect2i(c - Vector2i(1, 1), Vector2i(3, 3))
			boss.battle = _boss_battle(tier, rng)
			map.set_meta("boss_encounter", encounters.size())
			encounters.append(boss)
			continue
		var roll: float = rng.randf()
		if roll < 0.5:
			var e: ExploreEncounter = ExploreEncounter.new()
			e.area = Rect2i(c - Vector2i(1, 0), Vector2i(3, 2))
			var list: Array = BATTLES[tier]
			e.battle = load(list[rng.randi() % list.size()])
			encounters.append(e)
		if roll >= 0.35:
			# 상자: 방 안 걸을 수 있는 칸 (가운데에서 조금 비켜)
			var spot: Vector2i = _open_near(grid, w, h, c + Vector2i(rng.randi_range(-2, 2), -1))
			var names: Array = ITEMS[tier]
			items.append(load("res://data/items/%s.tres" % names[rng.randi() % names.size()]))
			item_cells.append(spot)
		# 물웅덩이와 뼈
		if rng.randf() < 0.3:
			var pool: Vector2i = c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-1, 1))
			for p: Vector2i in [pool, pool + Vector2i.RIGHT]:
				if _cell_get(grid, w, h, p) == T.PAVED and not item_cells.has(p):
					_cell_set(grid, w, h, p, T.LAKE)
		for k: int in 2:
			var bone: Vector2i = c + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-2, 2))
			if _cell_get(grid, w, h, bone) == T.PAVED:
				_cell_set(grid, w, h, bone, T.DEBRIS)
	# 물웅덩이가 길을 끊었으면 되돌린다 (어느 방 가운데나 상자에 못 닿으면 물을 모두 지운다)
	var after: Dictionary = _distances(grid, w, h, start)
	var cut: bool = after.size() < dist.size() - 30
	for i: int in rooms.size():
		if dist.has(rooms[i]) and not after.has(rooms[i]):
			cut = true
	for spot: Vector2i in item_cells:
		if not after.has(spot):
			cut = true
	if cut:
		for i: int in grid.size():
			if grid[i] == T.LAKE:
				grid[i] = T.PAVED
	map.encounters = encounters
	map.placed_items = items
	map.placed_item_cells = item_cells
	map._terrain = grid
	return map


static func _boss_battle(tier: int, rng: RandomNumberGenerator) -> BattleData:
	var battle: BattleData = BattleData.new()
	var enemies: Array[MonsterData] = []
	var counts: Array[int] = []
	for pair: Array in BOSSES[tier]:
		enemies.append(load(pair[0]))
		counts.append(int(pair[1]))
	battle.enemies = enemies
	battle.enemy_counts = counts
	var rewards: Array[ItemData] = []
	var names: Array = ITEMS[REWARD_TIER[tier]]
	for k: int in 2:
		rewards.append(load("res://data/items/%s.tres" % names[rng.randi() % names.size()]))
	battle.reward_items = rewards
	return battle


static func _cell_get(grid: PackedByteArray, w: int, h: int, c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
		return T.ROCK
	return grid[c.y * w + c.x]


static func _cell_set(grid: PackedByteArray, w: int, h: int, c: Vector2i, t: int) -> void:
	if c.x < 1 or c.y < 1 or c.x >= w - 1 or c.y >= h:
		return
	grid[c.y * w + c.x] = t


static func _blob(grid: PackedByteArray, w: int, h: int, c: Vector2i, r: Vector2, rng: RandomNumberGenerator) -> void:
	var phase: float = rng.randf() * TAU
	for y: int in range(c.y - int(r.y) - 2, c.y + int(r.y) + 3):
		for x: int in range(c.x - int(r.x) - 2, c.x + int(r.x) + 3):
			var dx: float = (x - c.x) / r.x
			var dy: float = (y - c.y) / r.y
			var angle: float = atan2(dy, dx)
			var edge: float = 1.0 + 0.22 * sin(angle * 3.0 + phase) + 0.12 * sin(angle * 5.0 + phase * 1.7)
			if dx * dx + dy * dy <= edge * edge:
				_cell_set(grid, w, h, Vector2i(x, y), T.PAVED)


## 구불구불한 굴: a에서 b 쪽으로 한 걸음씩 (가끔 옆으로 비켜 간다), 군데군데 두 칸 너비.
static func _tunnel(grid: PackedByteArray, w: int, h: int, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	var c: Vector2i = a
	var guard: int = 0
	while c != b and guard < 400:
		guard += 1
		var step: Vector2i
		var dx: int = signi(b.x - c.x)
		var dy: int = signi(b.y - c.y)
		if rng.randf() < 0.25:
			step = Vector2i(0, rng.randi_range(-1, 1)) if rng.randf() < 0.5 else Vector2i(rng.randi_range(-1, 1), 0)
		elif dx != 0 and (dy == 0 or rng.randf() < 0.5):
			step = Vector2i(dx, 0)
		else:
			step = Vector2i(0, dy)
		var n: Vector2i = c + step
		if n.x < 2 or n.y < 2 or n.x > w - 3 or n.y > h - 4:
			continue
		c = n
		_cell_set(grid, w, h, c, T.PAVED)
		if rng.randf() < 0.3:
			_cell_set(grid, w, h, c + (Vector2i.RIGHT if step.y != 0 else Vector2i.DOWN), T.PAVED)


static func _distances(grid: PackedByteArray, w: int, h: int, start: Vector2i) -> Dictionary:
	var dist: Dictionary = {start: 0}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			var t: int = _cell_get(grid, w, h, n)
			if dist.has(n) or not (t == T.PAVED or t == T.DEBRIS):
				continue
			dist[n] = dist[c] + 1
			queue.append(n)
	return dist


static func _open_near(grid: PackedByteArray, w: int, h: int, p: Vector2i) -> Vector2i:
	for r: int in 5:
		for y: int in range(p.y - r, p.y + r + 1):
			for x: int in range(p.x - r, p.x + r + 1):
				if _cell_get(grid, w, h, Vector2i(x, y)) == T.PAVED:
					return Vector2i(x, y)
	return p
