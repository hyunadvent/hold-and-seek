class_name ResultPanel
extends PanelContainer
## 웨이브가 끝났을 때의 결과 화면: 승리/패배, 점수 내역, 탐색 안개 걷기 횟수.
## 아래 버튼: 승리면 "탐색으로", 패배면 "다시 하기" (직전 탐색부터, 첫 판은 디펜스부터).

## 아래 버튼을 누르면 보낸다.
signal continue_requested

const COLOR_WIN: Color = Color(1.0, 0.85, 0.35)
const COLOR_LOSE: Color = Color(1.0, 0.45, 0.4)

@onready var _title: Label = $Rows/Title
@onready var _reason: Label = $Rows/Reason
@onready var _details: Label = $Rows/Details
@onready var _cells: Label = $Rows/Cells
@onready var _continue: Button = $Rows/Continue


func _ready() -> void:
	hide()
	_continue.pressed.connect(func() -> void: continue_requested.emit())


## restart_from_defense: 패배했을 때 디펜스부터 다시 하는지 (첫 판). 아니면 직전 탐색부터.
func show_result(won: bool, reason: String, details: PackedStringArray, cells: int, restart_from_defense: bool) -> void:
	_title.text = "승리" if won else "패배"
	_title.modulate = COLOR_WIN if won else COLOR_LOSE
	_reason.text = reason
	_details.text = "\n".join(details)
	_cells.text = "탐색 안개 걷기: %d회" % cells
	if won:
		_continue.text = "탐색으로"
	elif restart_from_defense:
		_continue.text = "다시 하기 (디펜스부터)"
	else:
		_continue.text = "다시 하기 (직전 탐색부터)"
	show()
