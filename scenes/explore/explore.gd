extends Control
## 탐색 화면 (임시). 2단계 2번에서 바둑판 맵을 만든다.
## 지금은 판 번호와 이동 칸수만 보이고, 버튼으로 디펜스를 시작한다.

@onready var _round: Label = $Center/Rows/Round
@onready var _cells: Label = $Center/Rows/Cells
@onready var _start_defense: Button = $Center/Rows/StartDefense


func _ready() -> void:
	var run: RunData = GameState.run
	_round.text = "첫 탐색 (튜토리얼)" if run.round == 0 else "판 %d 탐색" % run.round
	_cells.text = "이동 칸수: %d" % run.move_cells
	_start_defense.pressed.connect(GameState.start_defense)
	_start_defense.grab_focus()
