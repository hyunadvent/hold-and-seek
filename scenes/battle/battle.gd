extends Control
## 탐색 전투 (실시간, 횡스크롤) 시험판. 이 씬만 따로 실행한다 (아직 탐색 맵과 이어지지 않았다).
## 영웅은 화면 왼쪽 1/6 자리에 한 줄로 서서 시작하고, 몬스터는 오른쪽 5/6 자리에서 다가온다.
## 기본 공격은 자동이다. 근접 영웅은 앞으로 나가 싸우고, 원거리 영웅은 사거리만큼 떨어져 쏜다.
## 액티브 스킬은 디펜스와 같다: 아래 스킬바(또는 숫자키 1~5)로 조준하고 전장을 눌러 쓴다.
## 오른쪽 클릭이나 Esc로 조준을 취소한다. 자동 사용도 디펜스처럼 영웅마다 켜고 끈다.
## 몬스터를 모두 쓰러뜨리면 승리, 영웅이 모두 쓰러지거나 주인공이 쓰러지면 패배.

@export var battle: BattleData
@export var rules: HeroRules

## 영웅이 서는 x (화면 1/6), 몬스터가 나오는 x (화면 5/6).
const HERO_START_X: float = 640.0 / 6.0
const ENEMY_START_X: float = 640.0 * 5.0 / 6.0
## 영웅·몬스터가 서는 들판의 위아래 (발 위치). 스킬바 위까지.
const FIELD_TOP: float = 118.0
const FIELD_BOTTOM: float = 296.0
## [임시] 몬스터가 처음 흩어져 서는 가로 폭(px).
const ENEMY_SPREAD_X: float = 60.0
## 영웅 줄 사이의 간격(px). 5명이 들판 위아래를 채우는 간격이다.
const HERO_LANE_GAP: float = 39.0
## 영웅 수에 따라 서는 자리 (위에서부터 1~5). 1명일 때 가운데(3)는 임시로 정했다.
const HERO_SLOTS: Dictionary = {1: [3], 2: [2, 4], 3: [1, 3, 5], 4: [1, 2, 3, 5], 5: [1, 2, 3, 4, 5]}

var ended: bool = false
var won: bool = false
var monsters: Array[Monster] = []

@onready var _field: ExploreBattleField = $GameView/GameViewport/Field
@onready var _monster_layer: Node2D = $GameView/GameViewport/Field/Monsters
@onready var _shadow_layer: BattleShadows = $GameView/GameViewport/Field/Shadows/Draw
@onready var _squad: BattleSquad = $GameView/GameViewport/Field/Squad
@onready var _caster: BattleSkillCaster = $GameView/GameViewport/Field/Caster
@onready var _skill_bar: SkillBar = $SkillBar
@onready var _numbers: DamageNumbers = $DamageNumbers
var _result_label: Label
var _retry_button: Button
## 탐색에서 마주쳐 온 전투인지 (아니면 전투 씬만 따로 실행한 시험).
var _from_explore: bool = false
## 싸우는 영웅: 전투 구성에 영웅이 없으면 지금 일행.
var _heroes: Array[HeroData] = []
## 2D 조명 (디펜스와 같은 BattleLighting을 이어받는다. F10, `-- --lighting=off`).
var lighting: ExploreBattleLighting


func _ready() -> void:
	# 탐색에서 숨은 몬스터와 마주쳐 온 전투면 그 구성으로 싸우고, 끝나면 탐색으로 돌아간다.
	var from_explore: BattleData = GameState.get_current_battle()
	if from_explore != null:
		battle = from_explore
		_from_explore = true
	_heroes = battle.heroes if not battle.heroes.is_empty() else GameState.run.party
	var backdrop: Dictionary = _choose_backdrop()
	_field.setup(backdrop)
	lighting = ExploreBattleLighting.new()
	lighting.name = "Lighting"
	lighting.region = _field.region
	lighting.kind = _field.kind
	lighting.seed_value = _field.seed_value
	_field.add_child(lighting)
	lighting.set_ambient(battle.ambient)
	_shadow_layer.monsters = monsters
	_shadow_layer.squad = _squad
	_build_result_ui()
	_caster.damage_dealt.connect(_numbers.add_monster_damage)
	_squad.hero_number.connect(_numbers.add_hero_number)
	_squad.hero_died.connect(func(_i: int) -> void: _check_end())
	# 아래 스킬바의 영웅 묶음을 누르면 그 영웅을 고른다 (디펜스와 같다. 같은 영웅이면 취소).
	_skill_bar.hero_clicked.connect(func(hero_index: int) -> void:
		if not ended and not _caster.is_aiming():
			_squad.set_selected(-1 if hero_index == _squad.selected else hero_index))
	start()


## 고른 영웅을 누르고 있는 방향키(또는 WASD) 쪽으로 걷게 한다 (디펜스와 같다. 조준 중에는 하지 않는다).
func _process(delta: float) -> void:
	_skill_bar.set_picked(_squad.selected)
	if ended or _squad.selected < 0 or _caster.is_aiming():
		return
	var dir: Vector2 = Vector2(
		float(_held(KEY_RIGHT, KEY_D)) - float(_held(KEY_LEFT, KEY_A)),
		float(_held(KEY_DOWN, KEY_S)) - float(_held(KEY_UP, KEY_W)))
	_squad.step_selected(dir, delta)


func _held(arrow: Key, letter: Key) -> bool:
	return Input.is_physical_key_pressed(arrow) or Input.is_physical_key_pressed(letter)


## 배경: 탐색에서 온 전투면 마주친 칸(GameState.run.battle_cell)으로 고르고, 따로 실행한 시험이면 실행 인자
## (`-- --battle-cell=x,y` 또는 `-- --battle-bg=지역,종류`, BattleBackdrop). 둘 다 없으면 숲 들판.
func _choose_backdrop() -> Dictionary:
	var cell: Vector2i = GameState.run.battle_cell
	if _from_explore and GameState.map != null and GameState.map.has_cell(cell):
		return BattleBackdrop.choose(GameState.map, cell)
	return BattleBackdrop.from_args(GameState.map)


func _build_result_ui() -> void:
	_result_label = Label.new()
	_result_label.position = Vector2(0, 98)
	_result_label.size = Vector2(640, 58)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 20)
	_result_label.add_theme_constant_override("outline_size", 4)
	_result_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_result_label)
	_retry_button = Button.new()
	_retry_button.text = "다시 하기"
	_retry_button.add_theme_font_size_override("font_size", 10)
	_retry_button.position = Vector2(290, 160)
	_retry_button.size = Vector2(60, 20)
	_retry_button.pressed.connect(_on_result_pressed)
	add_child(_retry_button)


func start() -> void:
	for monster: Monster in monsters:
		if is_instance_valid(monster):
			monster.queue_free()
	monsters.clear()
	for child: Node in _field.get_children():
		if child is HeroProjectile:
			child.queue_free()
	ended = false
	won = false
	_result_label.text = ""
	_retry_button.visible = false

	var bounds: Rect2 = Rect2(8.0, FIELD_TOP, 624.0, FIELD_BOTTOM - FIELD_TOP)
	var starts: Array[Vector2] = []
	var count: int = _heroes.size()
	for i: int in count:
		starts.append(Vector2(HERO_START_X, _lane_y(i, count)))
	_squad.bounds = bounds
	_squad.move_speed_px = Units.to_px(battle.base_move_speed)
	_squad.setup_battle(_heroes, monsters, starts)
	if _from_explore:
		# 탐색에서 다친 영웅은 남은 체력으로 싸운다 (디펜스가 시작되어야 회복된다).
		for i: int in _heroes.size():
			if GameState.run.hero_hp.has(_heroes[i]):
				var state: HeroSquad.HeroState = _squad.get_state(i)
				state.hp = clampf(float(GameState.run.hero_hp[_heroes[i]]), 1.0, state.max_hp)
	_caster.monster_direction = Vector2.LEFT
	# 원형 스킬의 범위 판정·조준 원·사거리·이펙트 그림 모두 디펜스와 같은 바닥 타원 (사용자 요청).
	_caster.ground_squash = Battlefield.GROUND_SQUASH
	_caster.setup(_heroes, monsters, rules, _squad)
	_skill_bar.setup(_heroes, _caster, rules)

	var list: Array[MonsterData] = battle.get_enemy_list()
	# 들판 위에서 아래까지 고르게 퍼져 선다: 높이를 몬스터 수만큼 나눈 칸에 한 마리씩 (종류가 섞이도록 순서를 섞는다).
	var rows: Array = range(list.size())
	rows.shuffle()
	for i: int in list.size():
		var data: MonsterData = list[i]
		var monster: BattleMonster = BattleMonster.new()
		monster.setup_battle(data, Units.to_px(battle.base_move_speed * data.battle_speed_rate),
				_squad, battle.same_element_rate)
		monster.others = monsters
		monster.bounds = bounds
		# 원거리 몬스터는 뒤쪽, 근접 몬스터는 앞쪽에 흩어져 선다.
		var back: float = ENEMY_SPREAD_X * 0.5 if data.attack_kind == MonsterData.AttackKind.RANGED else 0.0
		monster.position = Vector2(ENEMY_START_X + back + randf() * ENEMY_SPREAD_X * 0.5,
				lerpf(FIELD_TOP + 6.0, FIELD_BOTTOM, (float(rows[i]) + randf()) / float(list.size())))
		monster.died.connect(_on_monster_died)
		_monster_layer.add_child(monster)
		monsters.append(monster)
	_squad.fighting = true
	_caster.active = true
	_caster.state_changed.emit()


## 영웅이 서는 줄: 위에서부터 자리 1~5 (5명이면 들판을 꽉 채운다). 영웅 수에 따라 서는 자리는 HERO_SLOTS.
func _lane_y(index: int, count: int) -> float:
	var slots: Array = HERO_SLOTS.get(count, [1, 2, 3, 4, 5])
	var slot: int = int(slots[index]) if index < slots.size() else index + 1
	var middle: float = (FIELD_TOP + 18.0 + FIELD_BOTTOM - 4.0) * 0.5
	return middle + (slot - 3) * HERO_LANE_GAP


func _on_monster_died(monster: Monster) -> void:
	monsters.erase(monster)
	_field.add_mark(monster.position)
	_check_end()


func _check_end() -> void:
	if ended:
		return
	if monsters.is_empty():
		_finish(true)
		return
	var all_down: bool = true
	for i: int in _squad.count():
		var state: HeroSquad.HeroState = _squad.get_state(i)
		if state.alive:
			all_down = false
		elif state.data.is_protagonist:
			_finish(false)
			return
	if all_down:
		_finish(false)


func _finish(victory: bool) -> void:
	ended = true
	won = victory
	_squad.fighting = false
	_squad.set_selected(-1)
	_caster.cancel_aim()
	_caster.active = false
	_caster.state_changed.emit()
	for monster: Monster in monsters:
		monster.set_process(false)
	_result_label.text = "승리!" if victory else "패배..."
	if _from_explore:
		_retry_button.text = "탐색으로"
		if victory and not battle.reward_items.is_empty():
			var names: PackedStringArray = []
			for item: ItemData in battle.reward_items:
				names.append(item.display_name)
			_result_label.text += "\n획득: " + ", ".join(names)
	_retry_button.visible = true


## 결과 버튼: 탐색에서 온 전투면 탐색으로 돌아가고, 따로 실행한 시험이면 다시 한다.
func _on_result_pressed() -> void:
	if _from_explore:
		var hp: Dictionary = {}
		var max_hp: Dictionary = {}
		for i: int in _squad.count():
			var state: HeroSquad.HeroState = _squad.get_state(i)
			hp[state.data] = state.hp
			max_hp[state.data] = state.max_hp
		GameState.finish_battle(won, hp, max_hp)
	else:
		start()


# --- 입력 (디펜스와 같다) ------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if ended:
		return
	if not _caster.is_aiming():
		_handle_move_input(event)
		return
	if event is InputEventMouseMotion:
		_caster.update_aim((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if not button.pressed:
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			_caster.confirm_aim(button.position)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_caster.cancel_aim()


## 영웅 고르기와 옮기기 (스킬을 조준하고 있지 않을 때, 디펜스와 같다):
##  - 영웅을 눌러 고른다. 같은 영웅을 다시 누르면 취소, 다른 영웅을 누르면 그 영웅으로 바꾼다.
##  - 고른 뒤 들판을 누르면 그리로 걸어간다 (고르기는 그대로).
##  - 오른쪽 클릭이나 Esc로 고르기를 푼다. 풀면 그 영웅은 다시 스스로 움직인다.
func _handle_move_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_squad.set_selected(-1)
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var hero: int = _squad.hero_at_point(button.position)
	if hero >= 0:
		_squad.set_selected(-1 if hero == _squad.selected else hero)
		return
	_squad.order_walk(button.position)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or ended:
		return
	if key.keycode == KEY_ESCAPE:
		# 조준 중이면 조준만 취소하고, 아니면 영웅 고르기를 푼다 (디펜스와 같다).
		if _caster.is_aiming():
			_caster.cancel_aim()
		else:
			_squad.set_selected(-1)
		return
	if key.keycode == KEY_F9:
		# 색 보정 켜고 끄기 (디펜스와 같다)
		BattleGrade.toggle(_field)
		return
	if key.keycode == KEY_SPACE and _caster.key_space():
		_caster.update_aim(get_local_mouse_position())
		get_viewport().set_input_as_handled()
		return
	var hero_index: int = -1
	if key.keycode >= KEY_1 and key.keycode <= KEY_5:
		hero_index = key.keycode - KEY_1
	elif key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_5:
		hero_index = key.keycode - KEY_KP_1
	if hero_index >= 0 and hero_index < _heroes.size():
		_caster.key_hero(hero_index)
		_caster.update_aim(get_local_mouse_position())
		get_viewport().set_input_as_handled()
