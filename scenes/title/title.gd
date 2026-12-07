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
	# 맵 에디터의 시험 실행: `-- --start=editor-test=x,y` → 그 칸에서 안개 없이 탐색을 시작한다.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--start=editor-test="):
			var parts: PackedStringArray = arg.get_slice("=", 2).split(",")
			if parts.size() == 2:
				GameState.start_editor_test.call_deferred(Vector2i(int(parts[0]), int(parts[1])))
