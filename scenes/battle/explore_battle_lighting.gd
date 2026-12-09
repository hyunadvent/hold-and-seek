class_name ExploreBattleLighting
extends BattleLighting
## 탐색 전투 2D 조명 (상위 세션 요청, 사용자 승인 "탐색 전투에도"). 디펜스 조명(BattleLighting)을 그대로 이어받는다:
## 같은 스킬 그림 빛(SkillVfx.light_*), 바탕 밝기(BattleData.ambient, 기본 흰색 = 어둡게 하지 않음), F10·`-- --lighting=off`.
## 다른 점: 성채가 없어 횃불·화로 대신 배경에 빛나는 것(붉은 강, 마법 건물, 불탄 땅의 불씨)이 약하게 비춘다.
## 배경 그림 자체는 그대로이고 빛만 더한다. 자리·세기는 모두 [임시].
## 유닛 보정(바탕을 어둡게 할 때만 쓰인다)은 배경 자식 층(싸움 흔적, 앞 겹, 대기)과 그림자 층을 빼고 몬스터·영웅·스킬에만 준다.

## 배경 겹 자식 중 유닛이 아닌 층 (ExploreBattleField가 만드는 층과 battle.tscn의 그림자 층).
const BACKDROP_LAYERS: Array[String] = ["Marks", "Front", "Air", "Shadows"]
## 붉은 강 빛 [색, 세기, 반지름, 간격 px]. 강 띠는 땅이 시작되는 곳(ExploreBattleField.HORIZON_Y) 바로 앞.
const RIVER_GLOW: Array = [Color("c0301e"), 0.32, 72.0, 120.0]
## 마법 건물 빛 [색, 세기, 반지름, 수]. 건물은 가운데 겹(땅 뒤 끝)에 선다.
const MAGIC_GLOW: Array = [Color("c070f0"), 0.38, 84.0, 4]
## 불씨 빛 [색, 세기, 반지름, 수] (불탄 땅, 헬그림 들판).
const EMBER_GLOW: Array = [Color("f5a547"), 0.26, 44.0, 6]

## 배경 (ExploreBattleField.setup의 고른 결과). 붙이기 전에 정한다.
var region: int = 2
var kind: int = BattleBackdrop.Kind.PLAIN
var seed_value: int = 7


## 횃불·화로 대신 배경 빛. 붙은 빛은 [빛, 기본 세기, 흔들림 씨앗, -1]: BattleLighting이 늘 켜 두고 흔들어 준다.
func _build_fires() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 313
	var horizon: float = ExploreBattleField.HORIZON_Y
	var width: float = ExploreBattleField.SCREEN.x
	var red_water: bool = kind == BattleBackdrop.Kind.RED_RIVER or (region == 0 and (kind == BattleBackdrop.Kind.WATER or kind == BattleBackdrop.Kind.BRIDGE))
	if red_water:
		var step: float = RIVER_GLOW[3]
		var x: float = rng.randf_range(20.0, step * 0.5)
		while x < width:
			_add_glow(Vector2(x, horizon + 6.0), RIVER_GLOW, rng)
			x += step + rng.randf_range(-20.0, 20.0)
	if kind == BattleBackdrop.Kind.MAGIC:
		for i: int in int(MAGIC_GLOW[3]):
			var x: float = (i + 0.5) * width / float(MAGIC_GLOW[3]) + rng.randf_range(-40.0, 40.0)
			_add_glow(Vector2(x, horizon - 14.0), MAGIC_GLOW, rng)
	if kind == BattleBackdrop.Kind.SCORCHED or (region == 0 and kind == BattleBackdrop.Kind.PLAIN):
		for i: int in int(EMBER_GLOW[3]):
			var at: Vector2 = Vector2(rng.randf_range(20.0, width - 20.0), rng.randf_range(horizon + 20.0, 290.0))
			_add_glow(at, EMBER_GLOW, rng)


func _add_glow(point: Vector2, spec: Array, rng: RandomNumberGenerator) -> void:
	var energy: float = float(spec[1])
	_fires.append([_new_light(point, spec[0], energy, float(spec[2])), energy, rng.randf() * TAU, -1])


func _is_unit(node: CanvasItem) -> bool:
	var field: Node = get_parent()
	if node == field or node == self or is_ancestor_of(node):
		return false
	var top: Node = node
	while top != null and top.get_parent() != field:
		top = top.get_parent()
	if top == null:
		return false
	return not BACKDROP_LAYERS.has(String(top.name))
