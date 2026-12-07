class_name BattleBackdrop
## 탐색 전투 배경 고르기 (docs/art/explore_battle.md 3장): 전투가 난 맵 칸의 지역과, 그 칸과 둘레 칸의 지형으로 배경 종류를 정한다.
## 같은 칸에서는 늘 같은 배경이 나온다 (시드 = 칸 좌표).
## 시험판(battle.tscn을 따로 실행)은 실행 인자로 고른다:
##   `-- --battle-cell=x,y` (맵의 그 칸), 또는 `-- --battle-bg=지역,종류` (예: hell,magic. 지역 hell·capital·forest, 종류는 KIND_NAMES).

## 배경 종류: 들판(지역 기본), 숲 속, 물가, 붉은 강가, 다리, 무너진 건물, 모래 언덕, 바위, 불탄 땅, 마법 건물.
enum Kind {PLAIN, FOREST, WATER, RED_RIVER, BRIDGE, RUIN, DUNE, ROCK, SCORCHED, MAGIC}
const KIND_NAMES: Array[String] = ["plain", "forest", "water", "red_river", "bridge", "ruin", "dune", "rock", "scorched", "magic"]
const REGION_NAMES: Array[String] = ["hell", "capital", "forest"]
## 둘레를 보는 칸 수 (가운데 칸에서 상하좌우로). [임시]
const LOOK_RADIUS: int = 3
## 그 종류로 볼 둘레 칸 비율 (물·붉은 강은 몇 칸만 있어도 물가). [임시]
const KIND_RATE: float = 0.2
const WATER_CELLS: int = 3
## 가운데 칸의 지형에 더하는 무게 (칸 수로). [임시]
const CENTER_WEIGHT: int = 6


## 배경 고르기 결과: {"region": 0~2, "kind": Kind, "seed": int}.
static func choose(map: ExploreMapData, cell: Vector2i) -> Dictionary:
	var region: int = map.region_at(cell)
	var result: Dictionary = {"region": region, "kind": Kind.PLAIN, "seed": _seed(cell)}
	var center: int = _kind_of(map, cell)
	if center == Kind.BRIDGE:
		result["kind"] = Kind.BRIDGE
		return result
	var counts: Array[int] = []
	counts.resize(Kind.size())
	counts.fill(0)
	var total: int = 0
	for dy: int in range(-LOOK_RADIUS, LOOK_RADIUS + 1):
		for dx: int in range(-LOOK_RADIUS, LOOK_RADIUS + 1):
			var near: Vector2i = cell + Vector2i(dx, dy)
			if not map.has_cell(near):
				continue
			counts[_kind_of(map, near)] += 1
			total += 1
	counts[center] += CENTER_WEIGHT
	total += CENTER_WEIGHT
	# 물가가 먼저다 (물이 조금만 보여도 강가에서 싸운다)
	if counts[Kind.RED_RIVER] >= WATER_CELLS:
		result["kind"] = Kind.RED_RIVER
		return result
	if counts[Kind.WATER] >= WATER_CELLS:
		result["kind"] = Kind.WATER
		return result
	# 나머지는 가장 많은 종류 (둘레의 KIND_RATE 이상일 때만, 아니면 들판)
	var best: int = Kind.PLAIN
	var best_count: int = int(ceilf(total * KIND_RATE)) - 1
	for kind: int in [Kind.FOREST, Kind.RUIN, Kind.DUNE, Kind.ROCK, Kind.SCORCHED, Kind.MAGIC]:
		if counts[kind] > best_count:
			best = kind
			best_count = counts[kind]
	result["kind"] = best
	return result


## 실행 인자로 고른 배경 (없으면 빈 Dictionary). map은 --battle-cell에 쓴다.
static func from_args(map: ExploreMapData) -> Dictionary:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--battle-cell=") and map != null:
			var parts: PackedStringArray = arg.trim_prefix("--battle-cell=").split(",")
			if parts.size() == 2:
				return choose(map, Vector2i(int(parts[0]), int(parts[1])))
		if arg.begins_with("--battle-bg="):
			var parts: PackedStringArray = arg.trim_prefix("--battle-bg=").split(",")
			var region: int = maxi(REGION_NAMES.find(parts[0]), 0)
			var kind: int = maxi(KIND_NAMES.find(parts[1]), 0) if parts.size() > 1 else Kind.PLAIN
			return {"region": region, "kind": kind, "seed": 7 + region * 31 + kind * 977}
	return {}


## 칸 하나가 어느 배경 종류에 드는지 (지형 종류는 ExploreMapData 그대로, 새로 만들지 않는다).
static func _kind_of(map: ExploreMapData, cell: Vector2i) -> int:
	if map.is_water(cell):
		return Kind.WATER
	match map.terrain_at(cell):
		ExploreMapData.Terrain.FOREST:
			return Kind.FOREST
		ExploreMapData.Terrain.LAKE:
			return Kind.WATER
		ExploreMapData.Terrain.RED_RIVER:
			return Kind.RED_RIVER
		ExploreMapData.Terrain.BRIDGE:
			return Kind.BRIDGE
		ExploreMapData.Terrain.RUIN, ExploreMapData.Terrain.WALL_RUIN:
			return Kind.RUIN
		ExploreMapData.Terrain.SAND, ExploreMapData.Terrain.DUNE:
			return Kind.DUNE
		ExploreMapData.Terrain.ROCK, ExploreMapData.Terrain.CAVE:
			return Kind.ROCK
		ExploreMapData.Terrain.SCORCHED, ExploreMapData.Terrain.DEBRIS:
			return Kind.SCORCHED
		ExploreMapData.Terrain.MAGIC:
			return Kind.MAGIC
	return Kind.PLAIN


static func _seed(cell: Vector2i) -> int:
	var h: int = (cell.x * 73856093) ^ (cell.y * 19349663) ^ 0x5bd1e995
	return (h ^ (h >> 13)) & 0x7fffffff
