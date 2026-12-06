class_name RouletteData
extends Resource
## 디펜스 룰렛: 처치 수가 kills_per_spin에 닿을 때마다 한 번 돌린다 (100, 200, 300 …마리째).
## 결과마다 확률(%)이 있고, 나머지 확률은 꽝이다. `data/defense/roulette.tres`에서 고친다.

enum Outcome { NOTHING, SCROLL, HEAL_ALL, HEAL_RANDOM, PUSH_BACK }

const NAMES: Dictionary = {
	Outcome.NOTHING: "꽝",
	Outcome.SCROLL: "스크롤",
	Outcome.HEAL_ALL: "전체 영웅 체력 완전 회복",
	Outcome.HEAL_RANDOM: "랜덤 영웅 체력 50% 회복",
	Outcome.PUSH_BACK: "몬스터들을 맨 뒤로",
}

## 몇 마리를 잡을 때마다 돌리는지.
@export var kills_per_spin: int = 100
## 결과마다 확률(%). 꽝은 100에서 나머지를 뺀 값이다.
@export var scroll_chance: float = 20.0
@export var heal_all_chance: float = 1.0
@export var heal_random_chance: float = 10.0
@export var push_back_chance: float = 5.0
## 랜덤 영웅 회복: 최대 체력의 이 비율만큼 회복한다.
@export var heal_random_rate: float = 0.5
## 룰렛 회복(전체 회복, 랜덤 영웅 회복) 때 회복받는 영웅마다 보이는 그림 (클레어 빛이여!와 같은 치유 빛).
@export var heal_vfx: SkillVfx
## 스크롤(인스턴트 아이템, 액티브 스킬 하나): 이 중 하나를 얻는다. 한 번 쓰면 사라진다.
@export var scrolls: Array[SkillData] = []
## 디펜스에서 한 번에 가질 수 있는 인스턴트 아이템(스크롤) 수. 다 찬 채로 또 얻으면 버려진다.
@export var max_instant_items: int = 5


## 확률대로 결과 하나를 고른다. roll은 0~100 (시험에서 정해 넣을 수 있다).
func pick(roll: float = -1.0) -> Outcome:
	if roll < 0.0:
		roll = randf() * 100.0
	for pair: Array in [[Outcome.HEAL_ALL, heal_all_chance], [Outcome.PUSH_BACK, push_back_chance],
			[Outcome.HEAL_RANDOM, heal_random_chance], [Outcome.SCROLL, scroll_chance]]:
		roll -= float(pair[1])
		if roll < 0.0:
			return pair[0]
	return Outcome.NOTHING


## 꽝 확률(%).
func get_nothing_chance() -> float:
	return maxf(100.0 - scroll_chance - heal_all_chance - heal_random_chance - push_back_chance, 0.0)
