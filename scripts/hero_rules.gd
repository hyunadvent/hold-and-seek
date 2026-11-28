class_name HeroRules
extends Resource
## 모든 영웅에게 공통인 규칙. `data/heroes/hero_rules.tres`에서 고친다.

## 액티브 스킬의 단계.
enum Stage { BASE, SPECIAL, EVOLVED }

## 이 레벨부터 액티브 스킬에 특수효과가 붙는다.
@export var special_level: int = 10
## 이 레벨부터 액티브 스킬이 진화한다.
@export var evolve_level: int = 20


func get_stage(level: int) -> Stage:
	if level >= evolve_level:
		return Stage.EVOLVED
	if level >= special_level:
		return Stage.SPECIAL
	return Stage.BASE
