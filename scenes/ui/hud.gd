class_name Hud
extends ColorRect
## 상단 HUD. 값은 디펜스 씬이 넣어 준다.

@onready var _wall_hp_label: Label = $Items/WallHp
@onready var _kills_label: Label = $Items/Kills
@onready var _troops_label: Label = $Items/Troops


func set_wall_hp(current: int, maximum: int) -> void:
	_wall_hp_label.text = "성벽 내구도 %d / %d" % [current, maximum]


func set_kills(kills: int) -> void:
	_kills_label.text = "처치 %d" % kills


func set_troops(troops: int) -> void:
	_troops_label.text = "병력 %d" % troops


func set_round(round_number: int) -> void:
	$Items/Round.text = "판 %d" % round_number


## 웨이브 번호와 남은 몬스터 수.
func set_wave(wave_number: int, remaining: int) -> void:
	$Items/Wave.text = "웨이브 %d: 남은 %d" % [wave_number, remaining]


func set_time(seconds: float) -> void:
	var total: int = int(seconds)
	@warning_ignore("integer_division")
	$Items/Time.text = "시간 %d:%02d" % [total / 60, total % 60]
