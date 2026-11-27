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
