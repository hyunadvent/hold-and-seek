extends Node
## 전역 상태와 화면 흐름: 타이틀 → 탐색 → 디펜스 → 결과 → 탐색 → ...
## 데이터는 회차를 넘어 유지되는 것(persistent)과 회차마다 초기화되는 것(run)으로 나눈다.

const TITLE_SCENE: String = "res://scenes/title/title.tscn"
const EXPLORE_SCENE: String = "res://scenes/explore/explore.tscn"
const DEFENSE_SCENE: String = "res://scenes/defense/defense.tscn"
const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const ITEM_RULES: ItemRules = preload("res://data/items/item_rules.tres")
## 최후의 성채에 도착한 뒤 탐색의 안개 걷기 횟수 (설계에 없어 임시로 정한 값).
const RETREAT_FOG_CLEARS: int = 10
## 최후의 성채에서 하는 디펜스 (프롤로그 스테이지 1). 스테이지가 늘어나는 방식은 아직 정하지 않았다.
## 최후의 성채에서 하는 디펜스 순서 (스테이지 1, 2 …). 마지막 스테이지를 넘으면 [임시] 마지막 스테이지를 되풀이한다.
const LAST_WALL_STAGES: Array[DefenseConfig] = [
	preload("res://data/defense/stage1_defense.tres"),
	preload("res://data/defense/stage2_defense.tres"),
]
## 첫 성채의 디펜스: 첫 디펜스(막을 수 있다)와 근원을 찾은 뒤의 보스전(정해진 패배). 수치는 임시.
const FIRST_DEFENSE: DefenseConfig = preload("res://data/defense/first_defense.tres")
const BOSS_DEFENSE: DefenseConfig = preload("res://data/defense/test_defense.tres")

## 탐색 맵 (프롤로그).
var map: ExploreMapData = preload("res://data/explore/prologue_map.tres")
## 원래 탐색 맵 (던전 안에서는 map이 그 던전 맵이 된다).
var world_map: ExploreMapData = map
## 만든 던전 맵 (동굴 칸 → ExploreMapData). 같은 동굴은 늘 같은 던전이라 한 번 만들어 둔다.
var _dungeon_maps: Dictionary = {}
## 주인공. 새 게임의 일행은 주인공 혼자다.
var protagonist: HeroData = preload("res://data/heroes/chris.tres")
## 회차를 넘어 유지되는 데이터.
var persistent: PersistentData = PersistentData.new()
## 회차마다 초기화되는 데이터.
var run: RunData = RunData.new()
## 직전 탐색을 시작한 때의 run과 밝혀진 칸. 디펜스에서 지면 여기로 되돌린다.
var _checkpoint: RunData = RunData.new()
## 타이틀의 "새 게임"으로 시작했는지. 디펜스·탐색 씬을 바로 실행한 시험에서는 false다
## (그때 디펜스는 시험용 설정의 영웅 5명을 그대로 쓴다).
var in_game: bool = false
var _checkpoint_revealed: PackedByteArray = PackedByteArray()
## 탐색 화면으로 돌아갔을 때 한 번 띄울 알림 (예: 근원지를 전투로 없앴을 때). 띄우면 비운다.
var pending_notice: String = ""
## 처음 아이템을 얻었다: 탐색 화면에서 장비 화면 여는 법을 알려 준다 (한 번만).
var pending_equip_tip: bool = false


func _ready() -> void:
	# 타이틀을 거치지 않고 탐색이나 디펜스 씬을 바로 실행해도(시험용) 맵 상태가 있게 한다.
	_reset_run()
	_setup_test_speed()


## 타이틀의 "새 게임": 처음부터 시작한다. 게임 시작은 탐색(튜토리얼)부터다.
func start_new_game() -> void:
	in_game = true
	persistent = PersistentData.new()
	_reset_run()
	go_to_explore()


## 탐색 화면으로 간다. 이 시점을 패배했을 때 되돌아올 곳으로 저장한다.
func go_to_explore() -> void:
	_checkpoint = run.copy()
	_checkpoint_revealed = persistent.revealed.duplicate()
	get_tree().change_scene_to_file(EXPLORE_SCENE)


## 탐색을 마치고 디펜스를 시작한다. 새 판이 시작된다.
func start_defense() -> void:
	if in_dungeon():
		leave_dungeon(false)
	run.round += 1
	# 탐색에서 다친 영웅은 디펜스가 시작되면 모두 회복된다.
	run.hero_hp.clear()
	# 요청으로 시작한 디펜스면 그 요청을 남겨 둔다 (웨이브 전 대화, 끝난 뒤 후퇴. 첫 판에서 져서 다시 해도 같다).
	if run.quest != null:
		run.defense_quest = run.quest
	run.quest = null
	run.fog_clears = 0
	get_tree().change_scene_to_file(DEFENSE_SCENE)


## 디펜스 결과 화면의 버튼을 누르면 부른다.
## 승리: 점수로 정해진 칸수를 가지고 성채에서 탐색을 시작한다.
## 패배: 직전 탐색부터 다시 한다. 첫 판은 디펜스부터 다시 한다.
func finish_defense(won: bool, cells: int) -> void:
	if won:
		var quest: QuestData = run.defense_quest
		if quest != null:
			# 성벽을 지키던 영웅이 일행에 들어오고(첫 성채: 루이, 클레어, 찰스), 다음 요청을 받는다.
			if quest.garrison_join_after_win:
				for hero: HeroData in quest.garrison_heroes:
					if not run.party.has(hero):
						run.party.append(hero)
			if quest.next_quest != null:
				run.quest = quest.next_quest
		if run.at_last_wall:
			# 최후의 성채의 스테이지를 하나 깼다: 다음 디펜스는 다음 스테이지.
			run.last_wall_stage += 1
		run.defense_quest = null
		run.fog_clears = cells
		run.explore_cell = home_wall()
		# 성채 둘레는 안개 걷기를 쓰지 않고 밝혀진다 (일행이 서 있는 곳).
		_reveal_around(run.explore_cell)
		# 스테이지 1이 끝났다: 후퇴하며 밝힌 칸을 다시 가린다 (근원지와 최후의 성채는 그대로).
		_cover_retreat_fog()
		go_to_explore()
		return
	if run.round <= 1:
		# 첫 판: 튜토리얼 탐색은 되돌리지 않고(멀린 합류 등 그대로) 디펜스만 다시 한다.
		run.round -= 1
		start_defense()
		return
	run = _checkpoint.copy()
	_sync_map()
	persistent.revealed = _checkpoint_revealed.duplicate()
	# 스테이지 1에서 져서 최후의 성채 탐색부터 다시 해도, 후퇴하며 밝힌 칸은 가린다.
	_cover_retreat_fog()
	go_to_explore()


## 패배했을 때 어디서부터 다시 하는지 (결과 화면 버튼 글자용).
func is_first_round() -> bool:
	return run.round <= 1


## 탐색: 상하좌우로 한 칸 움직인다. 움직였으면 true.
## 밝혀진 칸에는 언제든 갈 수 있다. 그 칸에 섰을 때 새로 밝혀질 칸이 있고 안개 걷기 횟수가 남아 있으면
## 1회를 써서 둘레를 밝힌다. 횟수가 없으면 움직이기만 하고 안개는 그대로다.
## 밝혀지지 않은 칸으로 가려면 횟수가 있어야 한다.
func move_explore(direction: Vector2i) -> bool:
	var next: Vector2i = run.explore_cell + direction
	if not can_enter(next):
		return false
	run.explore_cell = next
	if in_dungeon():
		# 던전 안은 안개 걷기 횟수를 쓰지 않고 걸으며 밝혀진다.
		_reveal_around(next)
	elif run.fog_clears > 0 and would_clear_fog(next):
		run.fog_clears -= 1
		_reveal_around(next)
	return true


## 이 칸으로 갈 수 있는지: 맵 안이고, 강이 아니고, 영웅·NPC가 없고, 밝혀졌거나 안개 걷기 횟수가 남아 있어야 한다.
func can_enter(cell: Vector2i) -> bool:
	return map.has_cell(cell) and not map.is_blocked(cell) and entity_at(cell) == null \
			and (is_revealed(cell) or run.fog_clears > 0 or in_dungeon())


## 이 칸에 서면 새로 밝혀지는 칸이 있는지.
func would_clear_fog(center: Vector2i) -> bool:
	var r: int = map.reveal_radius
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			var cell: Vector2i = center + Vector2i(dx, dy)
			if map.has_cell(cell) and not is_revealed(cell):
				return true
	return false


func is_revealed(cell: Vector2i) -> bool:
	if not map.has_cell(cell):
		return false
	if in_dungeon():
		return run.dungeon_revealed[map.cell_index(cell)] != 0
	return persistent.revealed[map.cell_index(cell)] != 0


## 새 회차(또는 새 게임)의 run: 튜토리얼 시작 칸과 튜토리얼 안개 걷기 횟수.
func _reset_run() -> void:
	map = world_map
	run = RunData.new()
	# 맵에 놓인 아이템을 그 자리에 둔다 (떨어진 아이템과 같이 그 칸에 가면 줍는다).
	for i: int in mini(map.placed_items.size(), map.placed_item_cells.size()):
		run.dropped_items.append(map.placed_items[i])
		run.dropped_cells.append(map.placed_item_cells[i])
	run.explore_cell = map.tutorial_start
	run.fog_clears = map.tutorial_fog_clears
	run.party = [protagonist] as Array[HeroData]
	if persistent.revealed.size() != map.width * map.height:
		persistent.revealed.resize(map.width * map.height)
		persistent.revealed.fill(0)
	_reveal_around(run.explore_cell)


func _reveal_around(center: Vector2i) -> void:
	var r: int = map.reveal_radius
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			_reveal_cell(center + Vector2i(dx, dy))


## 칸 하나를 밝힌다. 후퇴하는 동안 새로 밝힌 칸은 기억해 둔다 (스테이지 1이 끝나면 다시 가린다).
func _reveal_cell(cell: Vector2i) -> void:
	if not map.has_cell(cell):
		return
	var index: int = map.cell_index(cell)
	if in_dungeon():
		run.dungeon_revealed[index] = 1
		return
	if persistent.revealed[index] == 0 and run.pending_retreat:
		run.retreat_revealed.append(index)
	persistent.revealed[index] = 1


## 후퇴하며 밝힌 칸을 다시 가린다 (스테이지 1이 끝났을 때). 근원지 칸과 최후의 성채(디펜스 장소)는 밝혀진 채로 둔다.
func _cover_retreat_fog() -> void:
	if run.retreat_revealed.is_empty():
		return
	var keep: Dictionary = {}
	for entity: ExploreEntity in map.entities:
		if entity.kind == ExploreEntity.Kind.SOURCE and map.has_cell(entity.cell):
			keep[map.cell_index(entity.cell)] = true
	var place: Rect2i = map.get_wall_cells(map.last_wall)
	for index: int in run.retreat_revealed:
		var cell: Vector2i = Vector2i(index % map.width, index / map.width)
		if keep.has(index) or place.has_point(cell):
			continue
		persistent.revealed[index] = 0
	run.retreat_revealed.clear()
	# 일행이 서 있는 성채 둘레는 밝혀 둔다.
	_reveal_around(run.explore_cell)


## 이 방향 옆 칸에 보이는(밝혀진) 영웅·NPC가 있으면 그것. 그 칸으로 가려고 하면 이벤트(대화)가 일어난다.
func entity_toward(direction: Vector2i) -> ExploreEntity:
	var cell: Vector2i = run.explore_cell + direction
	if not is_revealed(cell):
		return null
	return entity_at(cell)


## 이 칸에 남아 있는 영웅·NPC (합류해서 사라진 것은 뺀다). 없으면 null.
func entity_at(cell: Vector2i) -> ExploreEntity:
	for i: int in map.entities.size():
		var entity: ExploreEntity = map.entities[i]
		if entity.cell == cell and not run.gone_entities.has(i):
			return entity
	return null


## 대화가 끝난 뒤: 합류하는 영웅이면 일행에 넣고 맵에서 지운다. 합류했으면 true.
func finish_entity_event(entity: ExploreEntity) -> bool:
	if entity.kind != ExploreEntity.Kind.HERO or not entity.joins_party or entity.hero == null:
		return false
	if entity.quest != null:
		run.quest = entity.quest
	if not run.party.has(entity.hero):
		run.party.append(entity.hero)
	var index: int = map.entities.find(entity)
	if index >= 0 and not run.gone_entities.has(index):
		run.gone_entities.append(index)
	return true


## 자동으로 걷는 한 칸 (퀘스트, 후퇴): 안개 걷기 횟수를 쓰지 않고 둘레를 밝힌다.
## 성채(디펜스 장소)에 들어서면 그 장소 전체가 밝혀진다.
func walk_step(cell: Vector2i) -> void:
	run.explore_cell = cell
	_reveal_around(cell)
	for wall: Vector2i in [map.first_wall, map.last_wall]:
		var place: Rect2i = map.get_wall_cells(wall)
		if not place.has_point(cell):
			continue
		for y: int in range(place.position.y, place.end.y):
			for x: int in range(place.position.x, place.end.x):
				_reveal_cell(Vector2i(x, y))


## 일행이 지키는 성채(왼쪽 사다리 아래 칸): 처음에는 첫 성채, 후퇴한 뒤에는 최후의 성채.
## 디펜스에서 이긴 뒤 탐색은 여기서 시작한다.
func home_wall() -> Vector2i:
	return map.last_wall if run.at_last_wall else map.first_wall


## 이 디펜스가 끝나면 결과 화면 대신 최후의 성채로 후퇴하는지 (프롤로그의 정해진 패배).
func defense_ends_in_retreat() -> bool:
	return in_game and run.defense_quest != null and run.defense_quest.retreat_after_defense


## 정해진 패배 뒤 후퇴: 일반 패배 규칙(직전 탐색부터 다시)을 쓰지 않는다.
## 탐색 화면으로 가서 첫 성채 뒤쪽 사다리로 내려가 최후의 성채까지 걸어간다.
func start_retreat() -> void:
	run.pending_retreat = true
	# 요청에 정한 영웅들(첫 성채: 루이, 클레어, 찰스)은 일행에서 빠져 함께 걷다가 도중에 한 명씩 사라진다.
	run.retreat_companions.clear()
	if run.defense_quest != null:
		for hero: HeroData in run.defense_quest.retreat_leavers:
			if run.party.has(hero):
				run.party.erase(hero)
				run.retreat_companions.append(hero)
	run.explore_cell = map.first_wall_back
	_reveal_around(run.explore_cell)
	get_tree().change_scene_to_file(EXPLORE_SCENE)


## 후퇴가 끝났다 (최후의 성채 성벽에 올라왔다). 그 뒤의 탐색과 디펜스는 최후의 성채에서 한다.
func finish_retreat() -> void:
	run.pending_retreat = false
	run.retreat_companions.clear()
	run.at_last_wall = true
	run.defense_quest = null
	run.explore_cell = map.last_wall
	run.fog_clears = RETREAT_FOG_CLEARS
	_checkpoint = run.copy()
	_checkpoint_revealed = persistent.revealed.duplicate()


## 지금 칸에서 첫 성채(왼쪽 사다리 아래)까지 걸어가는 길. 강과 영웅·NPC 칸은 돌아간다.
## 가장 짧은 길 중에서 가로로 먼저 가는 길을 고른다 (멀린 칸에서는 왼쪽 10칸, 아래 20칸).
## 튜토리얼 "성벽으로 가"에서 아직 근원지를 발견하지 않았으면, 멈추는 칸(travel_stop)을 거쳐 간다.
func path_to_first_wall() -> Array[Vector2i]:
	var quest: QuestData = run.quest
	var stop: Vector2i = map.travel_stop
	if quest != null and quest.travel_discovery_dialogue != "" and not run.saw_travel_discovery \
			and map.has_cell(stop) and stop != run.explore_cell:
		var first_leg: Array[Vector2i] = path_between(run.explore_cell, stop)
		if not first_leg.is_empty():
			first_leg.append_array(path_between(stop, map.first_wall))
			return first_leg
	return path_between(run.explore_cell, map.first_wall)


## from에서 target까지 걸어가는 길 (from 다음 칸부터 target까지). 길이 없으면 빈 목록.
func path_between(from: Vector2i, target: Vector2i) -> Array[Vector2i]:
	# 도착 칸에서부터 거리를 잰다.
	var distance: Dictionary = {target: 0}
	var queue: Array[Vector2i] = [target]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if distance.has(next) or not _is_walkable(next):
				continue
			distance[next] = int(distance[cell]) + 1
			queue.append(next)
		# 출발 칸까지 거리가 정해지면 그만 잰다 (그보다 가까운 칸은 모두 이미 쟀다). 맵이 커서 끝까지 재면 느리다.
		if distance.has(from):
			break
	var path: Array[Vector2i] = []
	var here: Vector2i = from
	if not distance.has(here):
		return path
	while here != target:
		var best: Vector2i = here
		for direction: Vector2i in [Vector2i(signi(target.x - here.x), 0), Vector2i(0, signi(target.y - here.y)),
				Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = here + direction
			if direction != Vector2i.ZERO and distance.has(next) and int(distance[next]) < int(distance[here]):
				best = next
				break
		here = best
		path.append(here)
	return path


## 자동으로 걸을 때 지나갈 수 있는 칸 (안개와 상관없이 강과 영웅·NPC만 피한다).
func _is_walkable(cell: Vector2i) -> bool:
	return map.has_cell(cell) and not map.is_blocked(cell) and entity_at(cell) == null


## 이번 디펜스의 설정 (게임 흐름으로 들어온 디펜스).
## 첫 성채: 첫 판은 첫 디펜스(막을 수 있다), 그 뒤는 보스전(정해진 패배). 최후의 성채: 스테이지 1.
func get_defense_config() -> DefenseConfig:
	if run.at_last_wall:
		return LAST_WALL_STAGES[clampi(run.last_wall_stage, 0, LAST_WALL_STAGES.size() - 1)]
	return FIRST_DEFENSE if run.round <= 1 else BOSS_DEFENSE


## 없애지 않은 근원에서 이번 디펜스에 더해지는 몬스터: [[몬스터, 수, 근원 이름], ...].
## 근원마다 active_after_round 판이 지난 디펜스부터 더해진다 (첫 웨이브의 근원: 첫 디펜스 다음부터).
func get_source_reinforcements() -> Array[Array]:
	var list: Array[Array] = []
	for i: int in map.entities.size():
		var entity: ExploreEntity = map.entities[i]
		if entity.kind != ExploreEntity.Kind.SOURCE or run.gone_entities.has(i):
			continue
		if run.at_last_wall and not entity.reaches_last_wall:
			continue  # 첫 성채 근처의 근원은 최후의 성채 디펜스에는 몬스터를 보태지 않는다
		if entity.statue_monster == null or entity.reinforcement_count <= 0 or run.round <= entity.active_after_round:
			continue
		list.append([entity.statue_monster, entity.reinforcement_count, entity.get_display_name()])
	return list


## 근원지에서 동상을 부술 수 있는지 (그 근원이 깨어난 뒤: 첫 웨이브의 근원은 첫 디펜스를 마친 뒤).
func can_destroy_source(entity: ExploreEntity) -> bool:
	return entity.kind == ExploreEntity.Kind.SOURCE and entity.dialogue != "" \
			and entity.statue_monster != null and run.round >= entity.active_after_round


## 근원지의 동상을 부쉈다: 근원이 사라진다 (맵에서 지우고, 다음 디펜스에 몬스터가 더해지지 않는다).
func destroy_source(entity: ExploreEntity) -> void:
	var index: int = map.entities.find(entity)
	if index >= 0 and not run.gone_entities.has(index):
		run.gone_entities.append(index)


## 이 디펜스에서 일행이 도착하기 전부터 성벽 위에 서 있는 영웅들과 자리 (요청으로 정한다).
func get_garrison() -> Dictionary:
	var quest: QuestData = run.defense_quest if in_game else null
	if quest == null:
		return {"heroes": [] as Array[HeroData], "slots": [] as Array[int]}
	return {"heroes": quest.garrison_heroes, "slots": quest.garrison_slots}


# --- 던전 (동굴 속 작은 맵) -----------------------------------------------
## 동굴 입구 칸으로 가면 들어간다. 맵이 그 동굴의 던전(DungeonGen)으로 바뀌고 탐색 화면을 다시 연다.
## 원래 맵의 것(일행 칸, 이긴 무리, 떨어진 아이템)은 맡겨 두고 던전의 것으로 바꾼다. 나오면 되돌린다.
## 던전 안은 안개 걷기 횟수를 쓰지 않는다. 던전 상태는 run에 있어 회차가 바뀌면 다시 채워진다.

func in_dungeon() -> bool:
	return run.dungeon_cave.x >= 0


func dungeon_map(cave: Vector2i) -> ExploreMapData:
	if not _dungeon_maps.has(cave):
		_dungeon_maps[cave] = DungeonGen.build(world_map, cave)
	return _dungeon_maps[cave]


## 들어갈 때의 알림 (처음, 다시, 주인을 쓰러뜨린 뒤).
func dungeon_notice(cave: Vector2i) -> String:
	var dungeon: ExploreMapData = dungeon_map(cave)
	var state: Dictionary = run.dungeon_states.get(cave, {})
	if state.is_empty():
		return "%s에 들어왔습니다. 아래 입구 칸으로 나갈 수 있습니다" % dungeon.region_names[0]
	if (state["cleared"] as PackedInt32Array).has(int(dungeon.get_meta("boss_encounter", -1))):
		return "주인을 쓰러뜨린 동굴입니다"
	return "%s에 다시 들어왔습니다" % dungeon.region_names[0]


func enter_dungeon(cave: Vector2i) -> void:
	if in_dungeon():
		return
	var dungeon: ExploreMapData = dungeon_map(cave)
	pending_notice = dungeon_notice(cave)
	run.world_stash = {"cell": run.explore_cell, "cleared": run.cleared_encounters,
			"items": run.dropped_items, "cells": run.dropped_cells}
	var state: Dictionary = run.dungeon_states.get(cave, {})
	if state.is_empty():
		var revealed: PackedByteArray = PackedByteArray()
		revealed.resize(dungeon.width * dungeon.height)
		state = {"revealed": revealed, "cleared": PackedInt32Array(),
				"items": dungeon.placed_items.duplicate(), "cells": dungeon.placed_item_cells.duplicate()}
	run.dungeon_cave = cave
	run.dungeon_revealed = state["revealed"]
	run.cleared_encounters = state["cleared"]
	var items: Array[ItemData] = []
	items.assign(state["items"])
	var cells: Array[Vector2i] = []
	cells.assign(state["cells"])
	run.dropped_items = items
	run.dropped_cells = cells
	map = dungeon
	run.explore_cell = dungeon.tutorial_start
	_reveal_around(run.explore_cell)
	get_tree().change_scene_to_file(EXPLORE_SCENE)


## 던전에서 나온다: 원래 맵의 동굴 앞 칸으로. change_scene이 false면 탐색 화면을 다시 열지 않는다 (디펜스로 갈 때, 전투에서 졌을 때).
func leave_dungeon(change_scene: bool = true) -> void:
	if not in_dungeon():
		return
	run.dungeon_states[run.dungeon_cave] = {"revealed": run.dungeon_revealed, "cleared": run.cleared_encounters,
			"items": run.dropped_items.duplicate(), "cells": run.dropped_cells.duplicate()}
	var stash: Dictionary = run.world_stash
	run.cleared_encounters = stash.get("cleared", PackedInt32Array())
	var items: Array[ItemData] = []
	items.assign(stash.get("items", []))
	var cells: Array[Vector2i] = []
	cells.assign(stash.get("cells", []))
	run.dropped_items = items
	run.dropped_cells = cells
	run.explore_cell = stash.get("cell", run.explore_cell)
	run.dungeon_cave = Vector2i(-1, -1)
	run.dungeon_revealed = PackedByteArray()
	run.world_stash = {}
	map = world_map
	if change_scene:
		get_tree().change_scene_to_file(EXPLORE_SCENE)


## run을 되돌린 뒤 map을 run에 맞춘다 (던전 안에서 되돌렸으면 그 던전 맵).
func _sync_map() -> void:
	map = dungeon_map(run.dungeon_cave) if in_dungeon() else world_map


# --- 숨은 몬스터와 탐색 전투 -------------------------------------------

## 이 칸에 숨어 있는 (아직 이기지 않은) 몬스터 무리의 번호. 없으면 -1.
func encounter_at(cell: Vector2i) -> int:
	for i: int in map.encounters.size():
		if map.encounters[i].area.has_point(cell) and not run.cleared_encounters.has(i):
			return i
	return -1


## 숨은 몬스터와 마주쳤다: 탐색 전투 화면으로 간다. return_cell은 지면 돌아갈 칸 (들어오기 직전 칸).
func start_battle(encounter: int, return_cell: Vector2i) -> void:
	run.battle_encounter = encounter
	run.battle_source = -1
	run.battle_return_cell = return_cell
	run.battle_cell = run.explore_cell
	get_tree().change_scene_to_file(BATTLE_SCENE)


## 근원지를 지키는 몬스터와 싸운다 (전투로 없애는 근원지). 이기면 근원이 사라진다.
func start_source_battle(entity: ExploreEntity) -> void:
	run.battle_encounter = -1
	run.battle_source = map.entities.find(entity)
	run.battle_return_cell = run.explore_cell
	run.battle_cell = entity.cell
	get_tree().change_scene_to_file(BATTLE_SCENE)


## 지금 하는 탐색 전투의 구성. 탐색에서 만난 전투가 아니면(전투 씬만 따로 실행) null.
func get_current_battle() -> BattleData:
	if run.battle_source >= 0 and run.battle_source < map.entities.size():
		return map.entities[run.battle_source].guard_battle
	if run.battle_encounter < 0 or run.battle_encounter >= map.encounters.size():
		return null
	return map.encounters[run.battle_encounter].battle


## 탐색 전투가 끝났다: 탐색으로 돌아간다. hero_hp는 전투가 끝났을 때 영웅마다 남은 체력 (영웅 데이터 → 체력).
## - 이기면: 그 무리(또는 근원지)가 사라진다. 남은 체력은 그대로 이어진다.
##   [임시] 쓰러진 영웅은 체력 10%로 일어난다.
## - 지면: 안개 걷기 횟수가 0이 되고 들어오기 직전 칸으로 돌아간다. 무리는 남는다.
##   모든 영웅의 체력이 최대 체력의 10% 이하가 된다 (이미 그보다 낮으면 그대로, 쓰러졌으면 10%).
## 체력은 다음 디펜스가 시작될 때 모두 회복된다 (start_defense).
## 되돌릴 곳(checkpoint)은 바꾸지 않는다 (디펜스에서 지면 돌아가는 곳은 그대로).
func finish_battle(won: bool, hero_hp: Dictionary = {}, hero_max_hp: Dictionary = {}) -> void:
	for hero: Variant in hero_hp:
		var max_hp: float = float(hero_max_hp.get(hero, (hero as HeroData).max_hp))
		var floor_hp: float = max_hp * LOW_HP_RATE
		var hp: float = float(hero_hp[hero])
		if not won:
			hp = minf(hp, floor_hp)
		if hp <= 0.0:
			hp = floor_hp
		run.hero_hp[hero] = hp
	var boss_won: bool = won and in_dungeon() and run.battle_encounter >= 0 \
			and run.battle_encounter == int(map.get_meta("boss_encounter", -1))
	if won:
		var rewards: Array[String] = []
		var battle: BattleData = get_current_battle()
		if battle != null:
			for item: ItemData in battle.reward_items:
				add_item(item)
				rewards.append(item.display_name)
		if not rewards.is_empty():
			pending_notice = "획득: " + ", ".join(rewards)
		if run.battle_source >= 0:
			destroy_source(map.entities[run.battle_source])
			var gone: String = "%s가 사라졌습니다" % map.entities[run.battle_source].get_display_name()
			pending_notice = gone if pending_notice == "" else gone + " — " + pending_notice
		elif run.battle_encounter >= 0:
			run.cleared_encounters.append(run.battle_encounter)
		if boss_won:
			var cleared: String = "동굴의 주인을 쓰러뜨렸습니다"
			pending_notice = cleared if pending_notice == "" else cleared + " — " + pending_notice
	else:
		if in_dungeon():
			leave_dungeon(false)
		# 지면 탐색을 떠난 성채로 돌아간다 (사용자 요청: 튜토리얼 성채에서 나왔으면 튜토리얼 성채, 최후의 성채면 최후의 성채).
		run.fog_clears = 0
		run.explore_cell = home_wall()
		_reveal_around(run.explore_cell)
	run.battle_encounter = -1
	run.battle_source = -1
	get_tree().change_scene_to_file(EXPLORE_SCENE)


## 탐색 전투에서 진 뒤의 체력 비율 (최대 체력의 10%).
const LOW_HP_RATE: float = 0.1


## 탐색에서 지금 이 영웅의 체력 비율 (0~1). 다친 적이 없으면 1.
func get_hero_hp_rate(hero: HeroData) -> float:
	if not run.hero_hp.has(hero):
		return 1.0
	return clampf(float(run.hero_hp[hero]) / maxf(get_hero_max_hp(hero), 1.0), 0.0, 1.0)


## 시험용 시작: 최후의 성벽에서 스테이지 1을 마친 상태 (일행은 크리스와 멀린).
## 실행할 때 `-- --start=after-stage1`을 붙이면 타이틀에서 바로 여기로 간다.
## 밝혀진 칸은 실제로 플레이한 것과 비슷하게 맞춘다: 튜토리얼 길, 첫 성채, 근원지, 최후의 성채.
## [임시] 안개 걷기 횟수는 AFTER_STAGE1_FOG_CLEARS.
const AFTER_STAGE1_FOG_CLEARS: int = 30
const AFTER_STAGE1_ITEMS: Array[String] = [
	"res://data/items/leather_armor.tres",
	"res://data/items/guardian_necklace.tres",
	"res://data/items/apprentice_longsword.tres",
	"res://data/items/leather_shield.tres",
	"res://data/items/chain_armor.tres",
	"res://data/items/swift_ring.tres",
	"res://data/items/focus_necklace.tres",
]
const MERLIN: HeroData = preload("res://data/heroes/merlin.tres")

func start_after_stage1() -> void:
	in_game = true
	persistent = PersistentData.new()
	_reset_run()
	run.round = 3
	run.last_wall_stage = 1
	run.party = [protagonist, MERLIN] as Array[HeroData]
	for i: int in map.entities.size():
		if map.entities[i].kind == ExploreEntity.Kind.HERO and map.entities[i].joins_party:
			run.gone_entities.append(i)
	run.saw_travel_discovery = true
	run.warned = true
	run.at_last_wall = true
	for cell: Vector2i in path_between(map.tutorial_start, map.first_wall):
		_reveal_around(cell)
	for wall: Vector2i in [map.first_wall, map.last_wall]:
		walk_step(wall)
	# 실제 플레이에서 보게 되는 근원지(가는 길과 후퇴 길에서 멈춰 본 두 곳)만 밝힌다. 다른 근원지는 찾아야 한다.
	for entity: ExploreEntity in map.entities:
		if entity.kind == ExploreEntity.Kind.SOURCE and (entity.cell.distance_to(map.travel_stop) <= 1.5 \
				or entity.cell.distance_to(map.retreat_stop) <= 1.5):
			_reveal_cell(entity.cell)
	run.explore_cell = map.last_wall
	run.fog_clears = AFTER_STAGE1_FOG_CLEARS
	# [임시] 아직 게임 안에서 얻을 곳이 없는 아이템은 시험할 수 있게 처음부터 가방에 넣어 둔다.
	for path: String in AFTER_STAGE1_ITEMS:
		run.inventory.append(ITEM_RULES.roll_item(load(path)))
	_reveal_around(run.explore_cell)
	go_to_explore()


## 맵 에디터의 시험 실행 (scenes/tools/map_editor.gd, 시험용): 그 칸에서 탐색을 시작한다.
## 일행은 크리스와 멀린(멀린은 합류한 상태), 맵 전체가 밝혀져 있고 안개 걷기 횟수는 넉넉하다.
## 가까운 성채(첫 성채 / 최후의 성채)를 지금 성채로 삼는다. [임시] 판 번호와 스테이지는 스테이지 1을 마친 상태와 같다.
const EDITOR_TEST_FOG_CLEARS: int = 99

func start_editor_test(cell: Vector2i) -> void:
	in_game = true
	persistent = PersistentData.new()
	_reset_run()
	run.round = 3
	run.last_wall_stage = 1
	run.party = [protagonist, MERLIN] as Array[HeroData]
	for i: int in map.entities.size():
		if map.entities[i].kind == ExploreEntity.Kind.HERO and map.entities[i].joins_party:
			run.gone_entities.append(i)
	run.saw_travel_discovery = true
	run.warned = true
	run.at_last_wall = Vector2(cell).distance_to(Vector2(map.last_wall)) < Vector2(cell).distance_to(Vector2(map.first_wall))
	persistent.revealed.fill(1)
	run.explore_cell = cell
	run.fog_clears = EDITOR_TEST_FOG_CLEARS
	go_to_explore()


# --- 아이템과 장비 -------------------------------------------------------

## 아이템을 얻는다 (가방에 들어간다). 능력치는 등급 규칙의 최소~최대 사이에서 무작위로 정해진다. 얻은 아이템을 돌려준다.
func add_item(template: ItemData) -> ItemData:
	var item: ItemData = ITEM_RULES.roll_item(template)
	run.inventory.append(item)
	if not persistent.saw_equip_tip:
		pending_equip_tip = true
	return item


## 이 영웅이 낀 장비 (칸 5개, 빈 칸은 null). 돌려받은 배열을 고쳐도 원본은 바뀌지 않는다.
func get_equipment(hero: HeroData) -> Array:
	if not run.equipment.has(hero):
		var empty: Array = []
		empty.resize(EquipSlot.COUNT)
		return empty
	return (run.equipment[hero] as Array).duplicate()


## 가방의 아이템을 그 영웅의 그 칸에 낀다. 그 칸(양손 무기면 두 손)에 있던 것은 가방으로 돌아간다.
## 한손 무기를 끼는데 양손 무기를 들고 있으면 양손 무기를 뺀다. 끼었으면 true.
func equip(hero: HeroData, slot: EquipSlot.Type, item: ItemData) -> bool:
	if not run.inventory.has(item) or not item.fits(slot) or not item.can_wear(hero):
		return false
	var slots: Array = get_equipment(hero)
	if item.kind == ItemData.Kind.TWO_HAND:
		_take_off(slots, EquipSlot.Type.LEFT_HAND)
		_take_off(slots, EquipSlot.Type.RIGHT_HAND)
		slots[EquipSlot.Type.LEFT_HAND] = item
		slots[EquipSlot.Type.RIGHT_HAND] = item
	else:
		_take_off(slots, slot)
		slots[slot] = item
	run.inventory.erase(item)
	run.equipment[hero] = slots
	return true


## 그 칸의 장비를 빼서 가방에 넣는다. 양손 무기면 두 손이 모두 빈다.
func unequip(hero: HeroData, slot: EquipSlot.Type) -> void:
	var slots: Array = get_equipment(hero)
	_take_off(slots, slot)
	run.equipment[hero] = slots


func _take_off(slots: Array, slot: EquipSlot.Type) -> void:
	var item: ItemData = slots[slot]
	if item == null:
		return
	for i: int in slots.size():
		if slots[i] == item:
			slots[i] = null
	run.inventory.append(item)


## 이 영웅이 낀 장비가 더하는 수치: {"max_hp", "attack", "skill_damage", "defense", "basic_cooldown_cut", "skill_cooldown_cut"}. 양손 무기는 한 번만 센다.
func get_item_stats(hero: HeroData) -> Dictionary:
	var stats: Dictionary = {"max_hp": 0.0, "attack": 0.0, "skill_damage": 0.0, "defense": 0.0,
			"basic_cooldown_cut": 0.0, "skill_cooldown_cut": 0.0}
	var counted: Array[ItemData] = []
	for item: Variant in get_equipment(hero):
		if item == null or counted.has(item):
			continue
		counted.append(item)
		stats["max_hp"] += (item as ItemData).max_hp
		stats["attack"] += (item as ItemData).attack
		stats["skill_damage"] += (item as ItemData).skill_damage
		stats["defense"] += (item as ItemData).defense
		stats["basic_cooldown_cut"] += (item as ItemData).basic_cooldown_cut
		stats["skill_cooldown_cut"] += (item as ItemData).skill_cooldown_cut
	return stats


## 장비까지 더한 최대 체력.
func get_hero_max_hp(hero: HeroData) -> float:
	return hero.max_hp + float(get_item_stats(hero)["max_hp"])


# --- 떨어진 아이템 -------------------------------------------------------

## 디펜스에서 몬스터가 아이템을 떨어뜨렸다. field_point는 디펜스 화면(640x360) 좌표의 죽은 자리.
## 그 자리를 탐색 맵의 칸으로 바꿔 놓아 둔다 (디펜스 장소는 탐색 맵 위에 place_scale배로 그려져 있다).
## 디펜스에서 지면 되돌릴 곳(checkpoint)으로 돌아가므로 떨어진 아이템도 사라진다.
func drop_item(field_point: Vector2, item: ItemData) -> Vector2i:
	var world: Vector2 = map.get_wall_origin(home_wall()) + field_point * map.place_scale
	var cell: Vector2i = Vector2i(floori(world.x / map.cell_size), floori(world.y / map.cell_size))
	cell = cell.clamp(Vector2i.ZERO, Vector2i(map.width - 1, map.height - 1))
	run.dropped_items.append(item)
	run.dropped_cells.append(cell)
	return cell


## 이 칸에 떨어져 있는 아이템들.
func items_at(cell: Vector2i) -> Array[ItemData]:
	var found: Array[ItemData] = []
	for i: int in run.dropped_cells.size():
		if run.dropped_cells[i] == cell:
			found.append(run.dropped_items[i])
	return found


## 이 칸에 떨어진 아이템을 모두 주워 가방에 넣는다. 주운 아이템 이름들을 돌려준다.
func pick_up_items(cell: Vector2i) -> Array[String]:
	var names: Array[String] = []
	for i: int in range(run.dropped_cells.size() - 1, -1, -1):
		if run.dropped_cells[i] != cell:
			continue
		var item: ItemData = run.dropped_items[i]
		add_item(item)
		names.push_front(item.display_name)
		run.dropped_cells.remove_at(i)
		run.dropped_items.remove_at(i)
	return names


# --- 시험용 배속 ---------------------------------------------------------

## 시험용 배속: F2로 1배속 ↔ 2배속을 바꾼다. 실행할 때 `-- --speed=2`를 붙이면 2배속으로 시작한다.
## 게임 전체(디펜스, 탐색, 탐색 전투, 연출)의 시간이 함께 빨라진다 (Engine.time_scale).
## 2배속일 때는 화면 오른쪽 아래에 "2배속"이 보인다. 완성 게임에는 넣지 않는 시험용 기능이다.
const TEST_SPEED: float = 2.0
var _speed_label: Label


func _setup_test_speed() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_speed_label = Label.new()
	_speed_label.text = "2배속 (F2)"
	_speed_label.add_theme_font_size_override("font_size", 9)
	_speed_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_speed_label.add_theme_constant_override("outline_size", 3)
	_speed_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_speed_label.position = Vector2(4, 346)
	_speed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_speed_label)
	var speed: float = 1.0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--speed="):
			speed = maxf(float(arg.get_slice("=", 1)), 0.1)
	set_game_speed(speed)


func set_game_speed(speed: float) -> void:
	Engine.time_scale = speed
	if _speed_label != null:
		_speed_label.text = "%s배속 (F2)" % str(speed).trim_suffix(".0")
		_speed_label.visible = not is_equal_approx(speed, 1.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F2:
		set_game_speed(1.0 if Engine.time_scale > 1.0 else TEST_SPEED)
		get_viewport().set_input_as_handled()
