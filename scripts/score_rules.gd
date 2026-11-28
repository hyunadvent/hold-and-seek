class_name ScoreRules
extends Resource
## 디펜스 점수와 탐색 안개 걷기 횟수 계산. `data/defense/score_rules.tres`에서 고친다.
## 지금 식은 임시다 (점수 계산식과 칸수 환산식은 아직 정하지 않았다).
##
## 점수 = 처치 수 x kill_points
##      + 남은 성벽 내구도(%) x wall_percent_points
##      + 기준 시간보다 빨리 끝낸 초 x time_points_per_second
## 안개 걷기 횟수 = 점수 / points_per_cell (올림). 패배하면 0.

@export var kill_points: int = 0
@export var wall_percent_points: int = 0
## 기준 시간(초). 이보다 빨리 끝내면 시간 보너스를 받는다.
@export var par_time: float = 0.0
@export var time_points_per_second: int = 0
@export var points_per_cell: int = 0


func get_kill_score(kills: int) -> int:
	return kills * kill_points


func get_wall_score(wall_hp: int, wall_max_hp: int) -> int:
	if wall_max_hp <= 0:
		return 0
	@warning_ignore("integer_division")
	return (wall_hp * 100 / wall_max_hp) * wall_percent_points


func get_time_score(elapsed: float) -> int:
	return int(maxf(par_time - elapsed, 0.0)) * time_points_per_second


func get_cells(score: int) -> int:
	if points_per_cell <= 0:
		return 0
	return ceili(float(score) / float(points_per_cell))
