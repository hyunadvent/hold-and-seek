extends Node
## 전역 상태와 화면 흐름: 타이틀 → 탐색 → 디펜스 → 결과 → 탐색 → ...
## 데이터는 회차를 넘어 유지되는 것(persistent)과 회차마다 초기화되는 것(run)으로 나눈다.

const TITLE_SCENE: String = "res://scenes/title/title.tscn"
const EXPLORE_SCENE: String = "res://scenes/explore/explore.tscn"
const DEFENSE_SCENE: String = "res://scenes/defense/defense.tscn"

## 회차를 넘어 유지되는 데이터.
var persistent: PersistentData = PersistentData.new()
## 회차마다 초기화되는 데이터.
var run: RunData = RunData.new()
## 직전 탐색을 시작한 때의 run. 디펜스에서 지면 여기로 되돌린다.
var _checkpoint: RunData = RunData.new()


## 타이틀의 "새 게임": 처음부터 시작한다. 게임 시작은 탐색(튜토리얼)부터다.
func start_new_game() -> void:
	persistent = PersistentData.new()
	run = RunData.new()
	go_to_explore()


## 탐색 화면으로 간다. 이 시점을 패배했을 때 되돌아올 곳으로 저장한다.
func go_to_explore() -> void:
	_checkpoint = run.duplicate()
	get_tree().change_scene_to_file(EXPLORE_SCENE)


## 탐색을 마치고 디펜스를 시작한다. 새 판이 시작된다.
func start_defense() -> void:
	run.round += 1
	run.move_cells = 0
	get_tree().change_scene_to_file(DEFENSE_SCENE)


## 디펜스 결과 화면의 버튼을 누르면 부른다.
## 승리: 점수로 정해진 칸수를 가지고 탐색으로 간다.
## 패배: 직전 탐색부터 다시 한다. 첫 판은 디펜스부터 다시 한다.
func finish_defense(won: bool, cells: int) -> void:
	if won:
		run.move_cells = cells
		go_to_explore()
		return
	var first_round: bool = run.round <= 1
	run = _checkpoint.duplicate()
	if first_round:
		start_defense()
	else:
		go_to_explore()


## 패배했을 때 어디서부터 다시 하는지 (결과 화면 버튼 글자용).
func is_first_round() -> bool:
	return run.round <= 1
