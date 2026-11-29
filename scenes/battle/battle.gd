extends Control
## 탐색 전투 (턴제) 시험판.
## 한 판(라운드) = 영웅 전원이 위에서부터 차례로 행동 → 몬스터 전원이 차례로 행동.
## 영웅의 행동은 "기본 공격" 또는 "액티브 스킬". 스킬은 디펜스의 스킬 데이터를 그대로 쓰고,
## 쿨타임만 턴으로 바꾼다 (BattleData.seconds_per_turn, 임시).
## 몬스터는 살아 있는 영웅 하나를 무작위로 친다 (도발 중이면 도발한 영웅).
## 몬스터를 모두 쓰러뜨리면 승리, 영웅이 모두 쓰러지거나 주인공이 쓰러지면 패배.
## 이 씬만 따로 실행해서 시험한다 (아직 탐색 맵과 이어지지 않았다).

enum Phase { CHOOSE, TARGET_ENEMY, TARGET_HERO, ENEMY, ENDED }

## 몬스터 하나가 행동하는 사이의 시간(초). 시험에서는 0으로 둔다.
@export var enemy_delay: float = 0.5
@export var battle: BattleData
@export var rules: HeroRules

const HERO_X: float = 170.0
const ENEMY_X: float = 470.0
const TOP_Y: float = 70.0
const BOTTOM_Y: float = 275.0
const HERO_SIZE: Vector2 = Vector2(20, 32)
const FONT_SIZE: int = 8


class Unit:
	var name: String = ""
	var color: Color = Color.WHITE
	var hp: float = 0.0
	var max_hp: float = 0.0
	var pos: Vector2 = Vector2.ZERO
	var size: Vector2 = Vector2.ZERO
	var hero: HeroData
	var monster: MonsterData
	var skill: SkillData
	var cooldown_left: int = 0
	var buff_turns: int = 0
	var attack_bonus: float = 0.0
	var skill_bonus: float = 0.0
	var shield: float = 0.0
	var shield_turns: int = 0

	func alive() -> bool:
		return hp > 0.0

	func rect() -> Rect2:
		return Rect2(pos - Vector2(size.x * 0.5, size.y), size)


var heroes: Array[Unit] = []
var enemies: Array[Unit] = []
var phase: Phase = Phase.CHOOSE
var round_number: int = 1
## 지금 행동하는 영웅 (heroes의 번호).
var current: int = 0
var won: bool = false
## 지금 고른 행동이 스킬인지 (아니면 기본 공격).
var _using_skill: bool = false
var _taunter: Unit
var _taunt_turns: int = 0
var _message: String = ""
var _hover: Unit

var _basic_button: Button
var _skill_button: Button
var _cancel_button: Button
var _result_label: Label
var _retry_button: Button
@onready var _numbers: DamageNumbers = $DamageNumbers


func _ready() -> void:
	_build_ui()
	start()


func _build_ui() -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.position = Vector2(170, 318)
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	_basic_button = _make_button(bar, "기본 공격")
	_basic_button.pressed.connect(choose_basic)
	_skill_button = _make_button(bar, "스킬")
	_skill_button.pressed.connect(choose_skill)
	_cancel_button = _make_button(bar, "취소")
	_cancel_button.pressed.connect(cancel)

	_result_label = Label.new()
	_result_label.position = Vector2(0, 150)
	_result_label.size = Vector2(640, 30)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 20)
	_result_label.add_theme_constant_override("outline_size", 4)
	_result_label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_result_label)
	_retry_button = Button.new()
	_retry_button.text = "다시 하기"
	_retry_button.add_theme_font_size_override("font_size", 10)
	_retry_button.position = Vector2(290, 190)
	_retry_button.size = Vector2(60, 20)
	_retry_button.pressed.connect(start)
	add_child(_retry_button)
	move_child(_numbers, -1)


func _make_button(parent: Control, text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(90, 22)
	button.add_theme_font_size_override("font_size", 9)
	parent.add_child(button)
	return button


func start() -> void:
	heroes.clear()
	enemies.clear()
	for i: int in battle.heroes.size():
		var data: HeroData = battle.heroes[i]
		var unit: Unit = Unit.new()
		unit.hero = data
		unit.name = data.display_name
		unit.color = data.color
		unit.max_hp = data.max_hp
		unit.hp = data.max_hp
		unit.size = HERO_SIZE
		unit.skill = data.get_active_skill(rules)
		unit.pos = Vector2(HERO_X - (i % 2) * 30.0, _row_y(i, battle.heroes.size()))
		heroes.append(unit)
	for i: int in battle.enemies.size():
		var data: MonsterData = battle.enemies[i]
		var unit: Unit = Unit.new()
		unit.monster = data
		unit.name = data.display_name
		unit.color = data.color
		unit.max_hp = data.max_hp
		unit.hp = data.max_hp
		unit.size = Vector2(data.size, data.size) * 1.5
		unit.pos = Vector2(ENEMY_X + (i % 2) * 30.0, _row_y(i, battle.enemies.size()))
		enemies.append(unit)
	round_number = 1
	won = false
	_taunter = null
	_taunt_turns = 0
	_result_label.text = ""
	_retry_button.visible = false
	current = -1
	_next_hero()


func _row_y(index: int, count: int) -> float:
	if count <= 1:
		return (TOP_Y + BOTTOM_Y) * 0.5
	return lerpf(TOP_Y + 20.0, BOTTOM_Y, float(index) / float(count - 1))


# --- 영웅의 차례 ---------------------------------------------------------

## 다음으로 행동할 살아 있는 영웅에게 차례를 넘긴다. 없으면 몬스터의 차례.
func _next_hero() -> void:
	current += 1
	while current < heroes.size() and not heroes[current].alive():
		current += 1
	if current >= heroes.size():
		_enemy_phase()
		return
	phase = Phase.CHOOSE
	_message = "%d판 — %s의 차례. 행동을 고르세요." % [round_number, heroes[current].name]
	_refresh()


func current_hero() -> Unit:
	if current >= 0 and current < heroes.size():
		return heroes[current]
	return null


func choose_basic() -> void:
	if phase != Phase.CHOOSE:
		return
	_using_skill = false
	phase = Phase.TARGET_ENEMY
	_message = "%s: %s — 칠 몬스터를 누르세요." % [current_hero().name, current_hero().hero.basic_attack.display_name]
	_refresh()


func choose_skill() -> void:
	var unit: Unit = current_hero()
	if phase != Phase.CHOOSE or unit.skill == null or unit.cooldown_left > 0:
		return
	_using_skill = true
	match _skill_target_kind(unit.skill):
		Phase.TARGET_ENEMY:
			phase = Phase.TARGET_ENEMY
			_message = "%s: %s — 몬스터를 누르세요." % [unit.name, unit.skill.display_name]
		Phase.TARGET_HERO:
			phase = Phase.TARGET_HERO
			_message = "%s: %s — 영웅을 누르세요." % [unit.name, unit.skill.display_name]
		_:
			_use_skill(unit, null)
			return
	_refresh()


func cancel() -> void:
	if phase == Phase.TARGET_ENEMY or phase == Phase.TARGET_HERO:
		phase = Phase.CHOOSE
		_message = "%d판 — %s의 차례. 행동을 고르세요." % [round_number, current_hero().name]
		_refresh()


## 고른 대상에게 행동한다. 테스트에서도 이 함수를 부른다.
func choose_target(target: Unit) -> void:
	if target == null or not target.alive():
		return
	if phase == Phase.TARGET_ENEMY and enemies.has(target):
		if _using_skill:
			_use_skill(current_hero(), target)
		else:
			_basic_attack(current_hero(), target)
	elif phase == Phase.TARGET_HERO and heroes.has(target):
		_use_skill(current_hero(), target)


## 스킬이 무엇을 골라야 하는지: 치유(고른 영웅)는 영웅, 직선 피해는 몬스터, 나머지는 바로 쓴다.
func _skill_target_kind(skill: SkillData) -> Phase:
	for effect: SkillEffect in skill.effects:
		if effect is HealEffect and (effect as HealEffect).target == HealEffect.Target.SELECTED:
			return Phase.TARGET_HERO
		if effect is LineDamageEffect:
			return Phase.TARGET_ENEMY
	return Phase.CHOOSE


func _basic_attack(unit: Unit, target: Unit) -> void:
	var damage: float = unit.hero.get_basic_damage() * (1.0 + unit.attack_bonus)
	_damage_enemy(target, damage)
	_after_action()


func _use_skill(unit: Unit, target: Unit) -> void:
	var bonus: float = unit.hero.get_skill_damage_bonus()
	for effect: SkillEffect in unit.skill.effects:
		if effect is AreaDamageEffect:
			# [임시] 범위 피해는 몬스터 전체에 들어간다.
			var damage: float = ((effect as AreaDamageEffect).damage + bonus) * (1.0 + unit.skill_bonus)
			for enemy: Unit in enemies:
				if enemy.alive():
					_damage_enemy(enemy, damage)
		elif effect is LineDamageEffect:
			# [임시] 직선 피해는 고른 몬스터 하나에 들어간다.
			if target != null:
				_damage_enemy(target, ((effect as LineDamageEffect).damage + bonus) * (1.0 + unit.skill_bonus))
		elif effect is HealEffect:
			var heal: HealEffect = effect
			for hero: Unit in heroes:
				if not hero.alive():
					continue
				var hit: bool = false
				match heal.target:
					HealEffect.Target.SELECTED:
						hit = hero == target
					HealEffect.Target.OTHERS:
						hit = hero != target
					HealEffect.Target.SELF:
						hit = hero == unit
				if hit:
					_heal(hero, heal.amount)
		elif effect is BuffEffect:
			# [임시] 버프는 살아 있는 영웅 전원에게 status_turns 턴 동안.
			var buff: BuffEffect = effect
			for hero: Unit in heroes:
				if hero.alive():
					hero.attack_bonus = buff.attack_bonus
					hero.skill_bonus = buff.skill_bonus
					hero.buff_turns = battle.status_turns
		elif effect is TauntEffect:
			_taunter = unit
			_taunt_turns = battle.status_turns
		elif effect is ShieldEffect:
			unit.shield = (effect as ShieldEffect).amount
			unit.shield_turns = battle.status_turns
	unit.cooldown_left = ceili(unit.skill.cooldown / battle.seconds_per_turn)
	_after_action()


func _damage_enemy(target: Unit, damage: float) -> void:
	var dealt: float = minf(damage, target.hp)
	target.hp -= dealt
	_numbers.add_monster_damage(_number_point(target), dealt)


func _heal(hero: Unit, amount: float) -> void:
	var healed: float = minf(amount, hero.max_hp - hero.hp)
	hero.hp += healed
	_numbers.add_hero_number(_number_point(hero), healed, true)


func _number_point(unit: Unit) -> Vector2:
	return unit.pos - Vector2(0, unit.size.y + 4.0)


func _after_action() -> void:
	if _check_end():
		return
	_next_hero()


# --- 몬스터의 차례 -------------------------------------------------------

func _enemy_phase() -> void:
	phase = Phase.ENEMY
	_message = "%d판 — 몬스터의 차례." % round_number
	_refresh()
	for enemy: Unit in enemies:
		if not enemy.alive():
			continue
		if enemy_delay > 0.0:
			await get_tree().create_timer(enemy_delay).timeout
		if phase != Phase.ENEMY:
			return
		var target: Unit = _enemy_target()
		if target == null:
			break
		_damage_hero(target, float(enemy.monster.attack_damage))
		_refresh()
		if _check_end():
			return
	_end_round()


func _enemy_target() -> Unit:
	if _taunter != null and _taunt_turns > 0 and _taunter.alive():
		return _taunter
	var living: Array[Unit] = []
	for hero: Unit in heroes:
		if hero.alive():
			living.append(hero)
	if living.is_empty():
		return null
	return living.pick_random()


func _damage_hero(hero: Unit, damage: float) -> void:
	var absorbed: float = minf(hero.shield, damage)
	hero.shield -= absorbed
	var dealt: float = minf(damage - absorbed, hero.hp)
	hero.hp -= dealt
	_numbers.add_hero_number(_number_point(hero), dealt, false)


## 판이 끝나면 버프·도발·보호막의 턴과 스킬 쿨타임이 하나씩 준다.
func _end_round() -> void:
	for hero: Unit in heroes:
		hero.cooldown_left = maxi(hero.cooldown_left - 1, 0)
		if hero.buff_turns > 0:
			hero.buff_turns -= 1
			if hero.buff_turns == 0:
				hero.attack_bonus = 0.0
				hero.skill_bonus = 0.0
		if hero.shield_turns > 0:
			hero.shield_turns -= 1
			if hero.shield_turns == 0:
				hero.shield = 0.0
	_taunt_turns = maxi(_taunt_turns - 1, 0)
	if _taunt_turns == 0:
		_taunter = null
	round_number += 1
	current = -1
	_next_hero()


func _check_end() -> bool:
	if enemies.all(func(u: Unit) -> bool: return not u.alive()):
		_finish(true)
		return true
	var protagonist_down: bool = heroes.any(func(u: Unit) -> bool: return u.hero.is_protagonist and not u.alive())
	if protagonist_down or heroes.all(func(u: Unit) -> bool: return not u.alive()):
		_finish(false)
		return true
	return false


func _finish(victory: bool) -> void:
	phase = Phase.ENDED
	won = victory
	_message = ""
	_result_label.text = "승리!" if victory else "패배..."
	_retry_button.visible = true
	_refresh()


# --- 입력과 그리기 -------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hover: Unit = _unit_at((event as InputEventMouseMotion).position)
		if hover != _hover:
			_hover = hover
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			choose_target(_unit_at(button.position))
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			cancel()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed:
		return
	match (event as InputEventKey).keycode:
		KEY_1:
			choose_basic()
		KEY_2:
			choose_skill()
		KEY_ESCAPE:
			cancel()


func _unit_at(point: Vector2) -> Unit:
	for unit: Unit in heroes + enemies:
		if unit.alive() and unit.rect().grow(4.0).has_point(point):
			return unit
	return null


func _refresh() -> void:
	var choosing: bool = phase == Phase.CHOOSE
	var unit: Unit = current_hero()
	_basic_button.disabled = not choosing
	_skill_button.disabled = true
	_skill_button.text = "스킬"
	if unit != null and unit.skill != null and phase != Phase.ENDED and phase != Phase.ENEMY:
		if unit.cooldown_left > 0:
			_skill_button.text = "%s (%d턴)" % [unit.skill.display_name, unit.cooldown_left]
		else:
			_skill_button.text = unit.skill.display_name
			_skill_button.disabled = not choosing
	if unit != null and phase != Phase.ENDED and phase != Phase.ENEMY:
		_basic_button.text = unit.hero.basic_attack.display_name
	_cancel_button.disabled = not (phase == Phase.TARGET_ENEMY or phase == Phase.TARGET_HERO)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, Vector2(640, 360)), Color(0.16, 0.2, 0.17))
	draw_rect(Rect2(0, 290, 640, 70), Color(0.12, 0.14, 0.12))
	draw_string(font, Vector2(16, 24), _message, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
	var targets: Array[Unit] = []
	if phase == Phase.TARGET_ENEMY:
		targets = enemies
	elif phase == Phase.TARGET_HERO:
		targets = heroes
	for unit: Unit in heroes + enemies:
		_draw_unit(font, unit, targets.has(unit))


func _draw_unit(font: Font, unit: Unit, targetable: bool) -> void:
	var rect: Rect2 = unit.rect()
	if not unit.alive():
		draw_rect(rect, Color(0.3, 0.3, 0.3, 0.5))
		return
	draw_rect(rect, unit.color)
	if unit == current_hero() and phase != Phase.ENEMY and phase != Phase.ENDED:
		draw_rect(rect.grow(3.0), Color(1.0, 0.9, 0.3), false, 1.5)
	if targetable:
		var color: Color = Color(1.0, 0.5, 0.4) if unit == _hover else Color(1.0, 0.5, 0.4, 0.45)
		draw_rect(rect.grow(5.0), color, false, 1.0)
	# 이름, 체력 막대, 상태.
	var top: Vector2 = Vector2(unit.pos.x, rect.position.y)
	_draw_centered(font, top + Vector2(0, -14), unit.name, Color.WHITE)
	var bar: Rect2 = Rect2(top + Vector2(-20, -10), Vector2(40, 3))
	draw_rect(bar, Color(0.2, 0.05, 0.05))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * unit.hp / unit.max_hp, bar.size.y)), Color(0.4, 0.9, 0.4) if unit.hero != null else Color(0.9, 0.35, 0.3))
	if unit.shield > 0.0:
		draw_rect(Rect2(bar.position + Vector2(0, -2), Vector2(bar.size.x * minf(unit.shield / unit.max_hp, 1.0), 1.5)), Color(0.6, 0.8, 1.0))
	_draw_centered(font, unit.pos + Vector2(0, 10), "%d/%d" % [roundi(unit.hp), roundi(unit.max_hp)], Color(0.85, 0.85, 0.85))
	# 상태는 몸 옆에 적는다 (영웅은 오른쪽, 몬스터는 왼쪽).
	var status: PackedStringArray = []
	if unit.buff_turns > 0:
		status.append("버프")
	if unit == _taunter and _taunt_turns > 0:
		status.append("도발")
	if unit.shield > 0.0:
		status.append("보호막 %d" % roundi(unit.shield))
	var side: float = 1.0 if unit.hero != null else -1.0
	for i: int in status.size():
		var text: String = status[i]
		var x: float = unit.pos.x + side * (unit.size.x * 0.5 + 4.0)
		if side < 0.0:
			x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		draw_string(font, Vector2(x, rect.position.y + 8.0 + i * 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(1.0, 0.85, 0.5))


func _draw_centered(font: Font, point: Vector2, text: String, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(font, point - Vector2(width * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
