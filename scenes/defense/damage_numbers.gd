class_name DamageNumbers
extends Control
## 전투 숫자: 액티브 스킬이 몬스터에게 준 피해, 보스 액티브 스킬이 영웅에게 준 피해, 치유량.
## 피해는 "-300"처럼 앞에 -를 붙이고, 치유는 수치만 보인다.
## 게임 화면(SubViewport) 밖에서 그려 글자가 또렷하다. 게임 화면이 (0, 0)에 640x360으로
## 놓여 있어서, 전장 좌표를 그대로 쓴다.

## 숫자가 보이는 시간(초), 떠오르는 높이(px), 글자 크기, 테두리 두께.
const TIME: float = 0.8
const RISE: float = 10.0
const FONT_SIZE: int = 9
const OUTLINE: int = 3
## 몬스터가 받은 피해 / 영웅이 받은 피해 / 치유.
const COLOR_MONSTER_DAMAGE: Color = Color(1.0, 0.92, 0.4)
const COLOR_HERO_DAMAGE: Color = Color(1.0, 0.35, 0.3)
const COLOR_HEAL: Color = Color(0.45, 1.0, 0.5)

## [위치, 글자, 색, 남은 시간]
var _numbers: Array[Array] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 액티브 스킬이 몬스터에게 준 피해.
func add_monster_damage(point: Vector2, amount: float) -> void:
	_add(point, "-%d" % roundi(amount), COLOR_MONSTER_DAMAGE, amount)


## 영웅이 받은 피해(is_heal = false) 또는 치유(is_heal = true).
func add_hero_number(point: Vector2, amount: float, is_heal: bool) -> void:
	if is_heal:
		_add(point, "%d" % roundi(amount), COLOR_HEAL, amount)
	else:
		_add(point, "-%d" % roundi(amount), COLOR_HERO_DAMAGE, amount)


func _add(point: Vector2, text: String, color: Color, amount: float) -> void:
	if amount <= 0.0:
		return
	_numbers.append([point, text, color, TIME])
	queue_redraw()


func _process(delta: float) -> void:
	if _numbers.is_empty():
		return
	for number: Array in _numbers:
		number[3] = float(number[3]) - delta
	_numbers = _numbers.filter(func(number: Array) -> bool: return float(number[3]) > 0.0)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	for number: Array in _numbers:
		var t: float = 1.0 - float(number[3]) / TIME
		var text: String = number[1]
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var pos: Vector2 = Vector2(number[0]) + Vector2(-width * 0.5, -6.0 - RISE * t)
		# 처음 절반은 또렷하게 보이고 나머지 절반 동안 사라진다.
		var fade: float = clampf(2.0 - 2.0 * t, 0.0, 1.0)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, OUTLINE, Color(0.0, 0.0, 0.0, fade))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(Color(number[2]), fade))
