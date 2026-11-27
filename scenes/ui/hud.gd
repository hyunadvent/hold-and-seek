class_name Hud
extends ColorRect
## 상단 HUD. 값은 디펜스 씬이 넣어 준다.

@onready var _wall_hp_label: Label = $Items/WallHp


func set_wall_hp(current: int, maximum: int) -> void:
	_wall_hp_label.text = "성벽 내구도 %d / %d" % [current, maximum]
