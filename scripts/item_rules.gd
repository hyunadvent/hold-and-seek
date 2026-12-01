class_name ItemRules
extends Resource
## 아이템 등급 규칙 (`data/items/item_rules.tres`).
## - 등급마다 붙는 능력치 수: 일반 1, 희귀 2, 에픽 3, 전설 4, 신화 5.
## - 등급마다 능력치 하나에 붙을 수 있는 최소 수치: 일반 기준 100%, 희귀 110%, 에픽 120%, 전설 130%, 신화 140%.
## - 최대 수치: 그 등급의 최소 수치 + 10 (쿨타임 감소는 +10%p). 아이템을 얻을 때 최소와 최대 사이에서 무작위로 정해진다.
## 능력치 종류마다 일반 등급의 최소 수치는 [임시]다. 아이템 데이터(.tres)는 "어떤 능력치가 붙는지"만 정하는 틀이다.

## 기본 능력치 종류 (ItemData의 변수 이름).
const STATS: Array[String] = ["max_hp", "attack", "skill_damage", "defense", "basic_cooldown_cut", "skill_cooldown_cut"]
const STAT_NAMES: Dictionary = {
	"max_hp": "체력", "attack": "기본 공격", "skill_damage": "스킬 공격", "defense": "방어력",
	"basic_cooldown_cut": "기본 공격 쿨타임 감소", "skill_cooldown_cut": "스킬 쿨타임 감소",
}

## 등급(HeroGrade.Type 순서: 일반, 희귀, 에픽, 전설, 신화)마다 능력치 수와 최소 수치 배율.
@export var stat_counts: Array[int] = [1, 2, 3, 4, 5]
@export var min_multipliers: Array[float] = [1.0, 1.1, 1.2, 1.3, 1.4]
## [임시] 일반 등급에서 능력치 하나의 최소 수치 (쿨타임 감소는 비율, 0.1 = 10%).
@export var normal_min_max_hp: float = 80.0
@export var normal_min_attack: float = 10.0
@export var normal_min_skill_damage: float = 15.0
@export var normal_min_defense: float = 3.0
@export var normal_min_basic_cooldown_cut: float = 0.1
@export var normal_min_skill_cooldown_cut: float = 0.1


## 이 등급에 붙는 능력치 수.
func get_stat_count(grade: HeroGrade.Type) -> int:
	return stat_counts[clampi(grade, 0, stat_counts.size() - 1)]


## 이 등급에서 그 능력치가 가질 수 있는 최소 수치 (일반 최소 수치 x 등급 배율).
func get_min_value(stat: String, grade: HeroGrade.Type) -> float:
	var base: float = float(get("normal_min_" + stat))
	return base * min_multipliers[clampi(grade, 0, min_multipliers.size() - 1)]


## 아이템이 붙인 능력치들 (0이 아닌 것).
static func get_item_stats(item: ItemData) -> Array[String]:
	var list: Array[String] = []
	for stat: String in STATS:
		if float(item.get(stat)) != 0.0:
			list.append(stat)
	return list


## 규칙에 맞는지 확인한다. 맞으면 빈 문자열, 아니면 무엇이 틀렸는지.
func check(item: ItemData) -> String:
	var stats: Array[String] = get_item_stats(item)
	var want: int = get_stat_count(item.grade)
	if stats.size() != want:
		return "%s: %s 등급은 능력치 %d개인데 %d개" % [item.display_name, HeroGrade.NAMES[item.grade], want, stats.size()]
	for stat: String in stats:
		var minimum: float = get_min_value(stat, item.grade)
		if float(item.get(stat)) < minimum - 0.0001:
			return "%s: %s %s < 최소 %s" % [item.display_name, STAT_NAMES[stat], item.get(stat), minimum]
	return ""


## 최대 수치 = 최소 수치 + 이 값. 쿨타임 감소(비율)는 MAX_BONUS_RATE(+10%p).
const MAX_BONUS: float = 10.0
const MAX_BONUS_RATE: float = 0.1
const RATE_STATS: Array[String] = ["basic_cooldown_cut", "skill_cooldown_cut"]


## 이 등급에서 그 능력치가 가질 수 있는 최대 수치.
func get_max_value(stat: String, grade: HeroGrade.Type) -> float:
	return get_min_value(stat, grade) + (MAX_BONUS_RATE if RATE_STATS.has(stat) else MAX_BONUS)


## 얻은 아이템 한 개를 만든다: 틀(template)을 복사하고, 붙는 능력치마다 그 등급의 최소~최대 사이에서 무작위로 정한다.
## 체력·공격·방어는 정수, 쿨타임 감소는 1% 단위로 정한다.
func roll_item(template: ItemData) -> ItemData:
	var item: ItemData = template.duplicate()
	for stat: String in get_item_stats(template):
		var low: float = get_min_value(stat, template.grade)
		var high: float = get_max_value(stat, template.grade)
		var value: float
		if RATE_STATS.has(stat):
			value = randi_range(ceili(low * 100.0 - 0.001), floori(high * 100.0 + 0.001)) / 100.0
		else:
			value = float(randi_range(ceili(low - 0.001), floori(high + 0.001)))
		item.set(stat, value)
	return item
