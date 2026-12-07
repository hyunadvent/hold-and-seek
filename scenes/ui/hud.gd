class_name Hud
extends Panel
## 상단 HUD: 쇠판에 청동 테두리(테마의 Panel), 항목마다 16x16 아이콘(assets/icons/hud/). 값은 디펜스 씬이 넣어 준다.
## 성벽 내구도는 숫자 옆에 막대로도 보인다 (어두운 홈 안의 청동 경사, 30% 아래는 불빛 경사. UiStyle).

@onready var _wall_hp_label: Label = $Items/WallItem/WallHp
@onready var _wall_bar: Control = $Items/WallItem/WallBar
@onready var _kills_label: Label = $Items/KillsItem/Kills
@onready var _troops_label: Label = $Items/TroopsItem/Troops

var _wall_ratio: float = 1.0


func _ready() -> void:
	_wall_bar.draw.connect(_draw_wall_bar)


func set_wall_hp(current: int, maximum: int) -> void:
	_wall_hp_label.text = "성벽 %d / %d" % [current, maximum]
	_wall_ratio = clampf(float(current) / float(maximum), 0.0, 1.0) if maximum > 0 else 0.0
	_wall_bar.queue_redraw()


func set_kills(kills: int) -> void:
	_kills_label.text = "처치 %d" % kills


func set_troops(troops: int) -> void:
	_troops_label.text = "병력 %d" % troops


func set_round(round_number: int) -> void:
	$Items/RoundItem/Round.text = "판 %d" % round_number


## 웨이브 번호와 남은 몬스터 수.
func set_wave(wave_number: int, remaining: int) -> void:
	$Items/WaveItem/Wave.text = "웨이브 %d: 남은 %d" % [wave_number, remaining]


func set_time(seconds: float) -> void:
	var total: int = int(seconds)
	@warning_ignore("integer_division")
	$Items/TimeItem/Time.text = "시간 %d:%02d" % [total / 60, total % 60]


func _draw_wall_bar() -> void:
	var inner: Rect2 = UiStyle.draw_groove(_wall_bar, Rect2(Vector2.ZERO, _wall_bar.size))
	var ramp: Array[Color] = UiStyle.RAMP_WALL_LOW if _wall_ratio < UiStyle.LOW_RATIO else UiStyle.RAMP_WALL
	UiStyle.draw_ramp_bar(_wall_bar, inner, 0.0, _wall_ratio, ramp)
