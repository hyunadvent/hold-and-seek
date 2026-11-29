extends Control
## 타이틀 화면: 게임 제목과 "새 게임". 제목은 프로젝트 설정에서만 가져온다.

@onready var _title: Label = $Center/Rows/Title
@onready var _subtitle: Label = $Center/Rows/Subtitle
@onready var _new_game: Button = $Center/Rows/NewGame


func _ready() -> void:
	_title.text = ProjectSettings.get_setting("application/config/name")
	var localized: Dictionary = ProjectSettings.get_setting("application/config/name_localized", {})
	_subtitle.text = localized.get("ko", "")
	_new_game.pressed.connect(GameState.start_new_game)
	_new_game.grab_focus()
	# 시험용: 실행할 때 `-- --start=after-stage1`을 붙이면 스테이지 1을 마친 상태에서 시작한다.
	if OS.get_cmdline_user_args().has("--start=after-stage1"):
		GameState.start_after_stage1.call_deferred()
