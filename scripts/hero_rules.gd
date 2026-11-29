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

## 사다리로 성벽 앞에 내려가거나 올라오는 데 걸리는 시간(초).
@export var climb_time: float = 2.0
## 성벽 앞(전장)에서 보이는 영웅 크기 배율. 탐색에서 성채에 오를 때와 같은 비율이다:
## 탐색 사람 높이(20) / 디펜스 영웅 높이(32) = 0.625. 그래서 성벽 앞 영웅은 탐색 화면의 영웅과 같은 크기로 보인다.
@export var field_scale: float = 0.5
## 사다리로 뛰어가거나 전장에서 걸어가는 속도(단위/초). 설계에 없어 임시로 정한 값이다.
@export var run_speed: float = 30.0
