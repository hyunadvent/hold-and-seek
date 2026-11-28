extends Control
## 디펜스 한 판의 진행: 장애물 배치 단계 → 웨이브.
## 웨이브에서는 몬스터를 내보내고, 병력이 화살을 쏘고, 성벽 내구도와 처치 수를 관리한다.

enum Phase { PLACEMENT, WAVE, RESULT }

## 병력(궁수)은 화면에 보이지 않는 양옆 성벽 위에 절반씩 서 있다.
## 화면 끝에서 FIRST_MARGIN만큼 떨어진 곳부터 SPACING 간격으로 바깥쪽으로 퍼져 있다.
const ARCHER_FIRST_MARGIN: int = 16
const ARCHER_SPACING: int = 16
## 사거리 반원의 중심 높이 (성벽 위).
const ARCHER_RANGE_CENTER_Y: int = Battlefield.WALL_TOP + 28
## 화살이 보이기 시작하는 높이. 멀리서 날아오므로 성벽보다 높은 곳으로 들어온다.
const ARROW_ORIGIN_Y: int = Battlefield.WALL_TOP - 40

@export var config: DefenseConfig

var _phase: Phase = Phase.PLACEMENT
var _wall_hp: int = 0
var _kills: int = 0
var _spawn_timer: float = 0.0
## 이번 웨이브에 나온 몬스터 수와 웨이브 시작 후 지난 시간(초).
var _spawned: int = 0
## 이번 웨이브의 일반 몬스터가 나오는 순서 (종류별 수만큼 섞어 둔 것).
var _spawn_order: Array[MonsterData] = []
var _boss_spawned: bool = false
var _elapsed: float = 0.0
## 마지막 웨이브 결과 (시험과 이후 단계에서 쓴다).
var last_result: Dictionary = {}
var _monsters: Array[Monster] = []
## 옮기려고 고른 영웅 (없으면 -1). 사다리를 누르면 내려가거나 올라가고,
## 전장에 있는 영웅은 전장을 누르면 그리로 걸어간다.
var _move_selected: int = -1
## 궁수 한 명마다의 가로 위치와 다음 발사까지 쌓인 시간.
var _archer_x: Array[float] = []
var _archer_timer: Array[float] = []

@onready var _battlefield: Battlefield = $GameView/GameViewport/Battlefield
@onready var _obstacles: ObstacleLayer = $GameView/GameViewport/Battlefield/ObstacleLayer
@onready var _squad: HeroSquad = $GameView/GameViewport/Battlefield/HeroSquad
@onready var _caster: SkillCaster = $GameView/GameViewport/Battlefield/SkillCaster
@onready var _damage_numbers: DamageNumbers = $DamageNumbers
@onready var _skill_bar: SkillBar = $SkillBar
@onready var _hud: Hud = $Hud
@onready var _placement_panel: Control = $PlacementPanel
@onready var _placement_info: Label = $PlacementPanel/Rows/Info
@onready var _start_button: Button = $PlacementPanel/Rows/StartButton
@onready var _result_panel: ResultPanel = $ResultPanel


func _ready() -> void:
	# 게임 흐름으로 들어왔으면 일행(보유 영웅)이 성벽에 선다. 첫 자리는 주인공이다.
	if GameState.in_game and not GameState.run.party.is_empty():
		config = config.duplicate()
		config.heroes = GameState.run.party.duplicate()
	_wall_hp = config.wall_max_hp
	_spawn_order = config.build_spawn_order()
	_hud.set_wall_hp(_wall_hp, config.wall_max_hp)
	_hud.set_kills(_kills)
	_hud.set_troops(config.troop_count)
	# 디펜스 씬을 바로 실행하면(시험용) 판 번호가 0이라 1로 보인다.
	_hud.set_round(maxi(GameState.run.round, 1))
	_hud.set_wave(1, config.get_total_count())
	_hud.set_time(0.0)
	_result_panel.continue_requested.connect(func() -> void: GameState.finish_defense(bool(last_result["won"]), int(last_result["cells"])))
	if config.wave_type != DefenseConfig.WaveType.KILL_ALL:
		push_warning("타임어택 웨이브는 아직 만들지 않았다. 모든 몬스터 없애기로 진행한다.")
	_place_archers()

	_battlefield.set_hero_count(config.heroes.size())
	var colors: Array[Color] = []
	for hero: HeroData in config.heroes:
		colors.append(hero.color)
	_battlefield.set_hero_colors(colors)
	_battlefield.set_movement_rules(Units.to_px(config.hero_rules.run_speed), config.hero_rules.climb_time, config.hero_rules.field_scale)
	_squad.setup(config.heroes, _monsters)
	_squad.hero_died.connect(func(hero_index: int) -> void:
		if _squad.get_state(hero_index).data.is_protagonist:
			_end_wave(false, "주인공이 쓰러졌습니다")
		if hero_index == _move_selected:
			_set_move_selected(-1))
	_caster.setup(config.heroes, _monsters, config.hero_rules, _squad)
	_caster.damage_dealt.connect(_damage_numbers.add_monster_damage)
	_squad.hero_number.connect(_damage_numbers.add_hero_number)
	_skill_bar.setup(config.heroes, _caster, config.hero_rules)

	_obstacles.setup(
		config.obstacle_count,
		config.obstacle_length,
		config.obstacle_thickness,
		config.obstacle_slow_multiplier,
		config.obstacle_max_hp
	)
	_obstacles.changed.connect(_update_placement_info)
	_start_button.pressed.connect(_start_wave)
	mouse_exited.connect(_obstacles.hide_ghost)
	_update_placement_info()


func _process(delta: float) -> void:
	if _phase != Phase.WAVE:
		return
	_elapsed += delta
	_hud.set_time(_elapsed)
	_spawn_timer += delta
	if _spawned < _spawn_order.size() and _spawn_timer >= config.spawn_interval:
		_spawn_timer -= config.spawn_interval
		_spawn_monster(_spawn_order[_spawned])
		_spawned += 1
	# 보스: 일반 몬스터가 정해진 비율만큼 나왔을 때 한 마리 (가운데 위쪽에서).
	if config.boss != null and not _boss_spawned \
			and _spawned >= ceili(_spawn_order.size() * config.boss_spawn_ratio):
		_boss_spawned = true
		var boss: Monster = _spawn_monster(config.boss)
		boss.position.x = Battlefield.SCREEN_WIDTH * 0.5
	# 모든 몬스터 없애기: 다 나오고 다 처치하면 승리.
	var boss_done: bool = config.boss == null or _boss_spawned
	if _spawned >= _spawn_order.size() and boss_done and _monsters.is_empty():
		_end_wave(true, "모든 몬스터를 처치했습니다")
		return
	_update_archers(delta)


## 배치 단계: 들판을 눌러 판을 놓거나 치우고, 휠로 각도를 돌린다.
## 웨이브: 수동 스킬을 조준 중이면 전장을 눌러 위치를 정하고, 오른쪽 클릭으로 취소한다.
## 좌표는 640x360 기준이다.
func _gui_input(event: InputEvent) -> void:
	if _phase == Phase.RESULT:
		return
	if _phase == Phase.WAVE:
		if _caster.is_aiming():
			_set_move_selected(-1)
			_handle_aim_input(event)
		else:
			_handle_move_input(event)
		return
	if event is InputEventMouseMotion:
		_obstacles.show_ghost((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if not button.pressed:
			return
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				_obstacles.click_at(button.position)
				_obstacles.show_ghost(button.position)
			MOUSE_BUTTON_WHEEL_UP:
				_obstacles.rotate_ghost(-1)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				_obstacles.rotate_ghost(1)
				accept_event()


func _handle_aim_input(event: InputEvent) -> void:
	if not _caster.is_aiming():
		return
	if event is InputEventMouseMotion:
		_caster.update_aim((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if not button.pressed:
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			_caster.confirm_aim(button.position)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_caster.cancel_aim()


## 웨이브 중 영웅 옮기기 (스킬을 조준하고 있지 않을 때):
##  - 영웅을 눌러 고른다 (성벽 위든 전장이든).
##  - 고른 뒤 양쪽 끝 사다리를 누르면: 성벽 위 영웅은 사다리로 뛰어가 내려가고,
##    전장의 영웅은 사다리로 걸어가 올라와서 자기 자리로 돌아간다.
##  - 전장의 영웅을 고른 뒤 전장을 누르면 그리로 걸어간다.
##  - 오른쪽 클릭이나 Esc로 고르기를 취소한다.
func _handle_move_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_set_move_selected(-1)
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var point: Vector2 = button.position
	var ladder: int = _battlefield.ladder_at_point(point)
	var hero: int = _squad.hero_at_point(point)
	if _move_selected < 0:
		if hero >= 0:
			_set_move_selected(hero)
		return
	if ladder >= 0:
		_battlefield.order_hero_ladder(_move_selected, ladder)
		_set_move_selected(-1)
		return
	if hero >= 0:
		# 다른 영웅을 누르면 그 영웅으로 바꾸고, 같은 영웅을 누르면 취소한다.
		_set_move_selected(-1 if hero == _move_selected else hero)
		return
	if _battlefield.is_hero_in_field(_move_selected) and point.y < Battlefield.WALL_TOP:
		_battlefield.order_hero_walk(_move_selected, point)
	_set_move_selected(-1)


func _set_move_selected(hero_index: int) -> void:
	if hero_index >= 0 and not _squad.is_alive(hero_index):
		hero_index = -1
	_move_selected = hero_index
	_battlefield.set_move_selected(hero_index)


## 배치 단계: Q/E로도 판의 각도를 돌린다. 웨이브: Esc로 조준이나 영웅 고르기를 취소한다.
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _phase == Phase.RESULT:
		return
	if _phase == Phase.WAVE:
		if key.keycode == KEY_ESCAPE:
			_caster.cancel_aim()
			_set_move_selected(-1)
			return
		# 숫자키 1~5: 그 번호 영웅의 스킬 조준을 시작한다 (스킬바 버튼을 누른 것과 같다).
		var hero_index: int = _get_hero_hotkey_index(key.keycode)
		if hero_index >= 0 and hero_index < config.heroes.size():
			_set_move_selected(-1)
			_caster.request_aim(hero_index)
			# 마우스를 움직이기 전에도 지금 마우스 위치에 조준 원이 보이게 한다.
			_caster.update_aim(get_local_mouse_position())
			get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_Q:
		_obstacles.rotate_ghost(-1)
	elif key.keycode == KEY_E:
		_obstacles.rotate_ghost(1)


## 숫자키(윗줄, 숫자 패드)를 영웅 번호(0부터)로 바꾼다. 해당 없으면 -1.
func _get_hero_hotkey_index(keycode: Key) -> int:
	if keycode >= KEY_1 and keycode <= KEY_5:
		return keycode - KEY_1
	if keycode >= KEY_KP_1 and keycode <= KEY_KP_5:
		return keycode - KEY_KP_1
	return -1


func _update_placement_info() -> void:
	var lines: PackedStringArray = [
		"들판을 눌러 판을 놓고, 휠이나 Q/E로 돌리세요",
		"놓은 판을 누르면 다시 집어서 옮길 수 있습니다",
		"남은 판 %d / %d" % [_obstacles.get_remaining(), config.obstacle_count],
	]
	if _obstacles.is_holding():
		lines[2] += " (판을 들고 있음)"
	_placement_info.text = "\n".join(lines)


func _start_wave() -> void:
	_phase = Phase.WAVE
	_placement_panel.hide()
	_obstacles.drop_held()
	_obstacles.hide_ghost()
	_caster.active = true
	_squad.active = true


## 몬스터 하나를 숲 위쪽에서 내보낸다.
func _spawn_monster(data: MonsterData) -> Monster:
	var monster: Monster = Monster.new()
	monster.setup(
		data,
		config.speed_table.get_speed(data.speed_tier),
		Battlefield.WALL_TOP,
		_obstacles,
		_squad,
		config.same_element_damage_rate
	)
	# 전장 가로 전체에 퍼져서, 숲 맨 위에서 나온다.
	@warning_ignore("integer_division")
	var half: int = data.size / 2
	monster.position = Vector2(
		randi_range(half, Battlefield.SCREEN_WIDTH - half),
		Battlefield.FOREST_TOP + data.size
	)
	monster.attacked.connect(_on_monster_attacked)
	monster.wall_hit = _on_monster_attacked
	monster.attacked_hero.connect(func(hero_index: int, damage: int) -> void: _squad.damage_hero(hero_index, damage))
	monster.died.connect(_on_monster_died)
	_monsters.append(monster)
	_battlefield.add_child(monster)
	return monster


## 병력을 왼쪽과 오른쪽에 절반씩 나누어 세운다 (홀수면 왼쪽이 한 명 더 많다).
func _place_archers() -> void:
	var interval: float = _get_archer_interval()
	@warning_ignore("integer_division")
	var right_count: int = config.troop_count / 2
	var left_count: int = config.troop_count - right_count
	for i: int in left_count:
		_archer_x.append(-ARCHER_FIRST_MARGIN - ARCHER_SPACING * i)
	for i: int in right_count:
		_archer_x.append(Battlefield.SCREEN_WIDTH + ARCHER_FIRST_MARGIN + ARCHER_SPACING * i)
	for i: int in _archer_x.size():
		# 한꺼번에 쏘지 않도록 첫 발 시점을 흩어 놓는다.
		_archer_timer.append(randf_range(0.0, interval))


func _get_archer_interval() -> float:
	var rate: float = config.troops.arrows_per_troop_per_second
	if rate <= 0.0:
		return INF
	return 1.0 / rate


func _update_archers(delta: float) -> void:
	var interval: float = _get_archer_interval()
	if interval == INF:
		return
	for i: int in _archer_x.size():
		_archer_timer[i] += delta
		if _archer_timer[i] < interval:
			continue
		var target: Monster = _find_arrow_target(_archer_x[i])
		if target == null:
			# 쏠 대상이 없으면 장전한 채로 기다린다.
			_archer_timer[i] = interval
			continue
		_archer_timer[i] -= interval
		_fire_arrow(_archer_x[i], target)


## 이 궁수의 사거리 반원 안에 있고 성벽에 가장 가까운 몬스터 중,
## 이미 날아가는 화살로 죽지 않을 몬스터를 고른다.
func _find_arrow_target(archer_x: float) -> Monster:
	var center: Vector2 = Vector2(archer_x, ARCHER_RANGE_CENTER_Y)
	var best: Monster = null
	for monster: Monster in _monsters:
		if monster.is_doomed():
			continue
		if center.distance_to(monster.get_center()) > config.troops.arrow_range:
			continue
		if best == null or monster.position.y > best.position.y:
			best = monster
	return best


func _fire_arrow(archer_x: float, target: Monster) -> void:
	var arrow: Arrow = Arrow.new()
	arrow.position = Vector2(archer_x, ARROW_ORIGIN_Y)
	# 주인공 버프가 걸려 있으면 병사 화살도 강해진다.
	arrow.setup(target, config.troops.arrow_damage * _squad.get_troop_multiplier(), config.troops.arrow_speed)
	_battlefield.add_child(arrow)


func _on_monster_attacked(damage: int) -> void:
	_wall_hp = maxi(_wall_hp - damage, 0)
	_hud.set_wall_hp(_wall_hp, config.wall_max_hp)
	if _wall_hp <= 0:
		_end_wave(false, "성벽이 무너졌습니다")


func _on_monster_died(monster: Monster) -> void:
	_monsters.erase(monster)
	_kills += 1
	_hud.set_kills(_kills)
	_hud.set_wave(1, config.get_total_count() - _kills)


## 웨이브를 끝낸다: 전장을 멈추고 점수와 탐색 안개 걷기 횟수를 결과 화면에 보인다.
## 패배하면 안개 걷기 횟수는 0이다.
func _end_wave(won: bool, reason: String) -> void:
	if _phase == Phase.RESULT:
		return
	_phase = Phase.RESULT
	_caster.cancel_aim()
	_set_move_selected(-1)
	_caster.active = false
	_squad.active = false
	# 몬스터, 화살, 영웅 움직임을 모두 멈춘다.
	_battlefield.process_mode = Node.PROCESS_MODE_DISABLED

	var rules: ScoreRules = config.score_rules
	var kill_score: int = rules.get_kill_score(_kills)
	var wall_score: int = rules.get_wall_score(_wall_hp, config.wall_max_hp)
	var time_score: int = rules.get_time_score(_elapsed)
	var score: int = kill_score + wall_score + time_score if won else 0
	var cells: int = rules.get_cells(score) if won else 0
	var total: int = int(_elapsed)
	@warning_ignore("integer_division")
	var details: PackedStringArray = [
		"처치 %d  →  %d점" % [_kills, kill_score],
		"남은 성벽 내구도 %d / %d  →  %d점" % [_wall_hp, config.wall_max_hp, wall_score],
		"걸린 시간 %d:%02d  →  %d점" % [total / 60, total % 60, time_score],
		"점수 %d" % score,
	]
	if not won:
		# 패배하면 점수가 없으므로 항목별 점수 없이 기록만 보인다.
		details = [
			"처치 %d" % _kills,
			"남은 성벽 내구도 %d / %d" % [_wall_hp, config.wall_max_hp],
			"버틴 시간 %d:%02d" % [total / 60, total % 60],
			"점수 0 (패배)",
		]
	last_result = {"won": won, "reason": reason, "kills": _kills, "wall_hp": _wall_hp,
			"elapsed": _elapsed, "score": score, "cells": cells}
	_result_panel.show_result(won, reason, details, cells, GameState.is_first_round())
