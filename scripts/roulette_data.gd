class_name RouletteData
extends Resource
## 디펜스 룰렛: 처치 수가 kills_per_spin에 닿을 때마다 한 번 돌린다 (100, 200, 300 …마리째).
## 결과는 스크롤(인스턴트 아이템) 아니면 꽝이다. 스크롤이 나올 확률은 모두 합쳐 scroll_chance %이고, 스크롤마다 똑같이 나눠 갖는다.
## `data/defense/roulette.tres`에서 고친다.

## 꽝 칸의 이름 (룰렛 릴에 스크롤 이름들과 함께 보인다).
const NOTHING_NAME: String = "꽝"
## pick()이 꽝일 때 돌려주는 값.
const NOTHING: int = -1

## 몇 마리를 잡을 때마다 돌리는지.
@export var kills_per_spin: int = 100
## 스크롤이 나올 확률(%, 모든 스크롤을 합친 값). 스크롤 하나는 이 값을 스크롤 수로 나눈 확률이다. 꽝은 100에서 이 값을 뺀 값이다.
@export var scroll_chance: float = 30.0
## 룰렛에서 나오는 스크롤들 (액티브 스킬 하나씩). 한 번 쓰면 사라진다.
@export var scrolls: Array[SkillData] = []
## 디펜스에서 한 번에 가질 수 있는 인스턴트 아이템(스크롤) 수. 다 찬 채로 또 얻으면 버려진다.
@export var max_instant_items: int = 5


## 확률대로 결과 하나를 고른다: 스크롤 번호(scrolls 안), 꽝이면 NOTHING. roll은 0~100 (시험에서 정해 넣을 수 있다).
func pick(roll: float = -1.0) -> int:
	if roll < 0.0:
		roll = randf() * 100.0
	for i: int in scrolls.size():
		roll -= get_each_chance()
		if roll < 0.0:
			return i
	return NOTHING


## 꽝 확률(%).
func get_nothing_chance() -> float:
	return maxf(100.0 - scroll_chance, 0.0) if not scrolls.is_empty() else 100.0


## 스크롤 하나가 나올 확률(%).
func get_each_chance() -> float:
	return scroll_chance / float(scrolls.size()) if not scrolls.is_empty() else 0.0


## 룰렛 릴에 보일 이름들: 스크롤 이름들 다음에 꽝. 릴 칸 번호 = pick() 결과 (꽝은 마지막 칸).
func get_reel_names() -> Array[String]:
	var names: Array[String] = []
	for scroll: SkillData in scrolls:
		names.append(scroll.display_name)
	names.append(NOTHING_NAME)
	return names
