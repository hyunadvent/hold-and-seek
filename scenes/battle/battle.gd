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
## [임시] 몬스터가 처음 모여 서는 세로 폭(px). 들판 가운데를 중심으로 이만큼 퍼진다.
const ENEMY_SPREAD_Y: float = 70.0

var ended: bool = false
var won: bool = false
var monsters: Array[Monster] = []

@onready var _field: Node2D = $GameView/GameViewport/Field
@onready var _monster_layer: Node2D = $GameView/GameViewport/Field/Monsters
@onready var _squad: BattleSquad = $GameView/GameViewport/Field/Squad
@onready var _caster: BattleSkillCaster = $GameView/GameViewport/Field/Caster
@onready var _skill_bar: SkillBar = $SkillBar
@onready var _numbers: DamageNumbers = $DamageNumbers
var _result_label: Label
var _retry_button: Button


func _ready() -> void:
	_build_result_ui()
	_caster.damage_dealt.connect(_numbers.add_monster_damage)
	_squad.hero_number.connect(_numbers.add_hero_number)
	_squad.hero_died.connect(func(_i: int) -> void: _check_end())
	start()


func _build_result_ui() -> void:
	_result_label = Label.new()
	_result_label.position = Vector2(0, 120)
	_result_label.size = Vector2(640, 30)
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
	_retry_button.pressed.connect(start)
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
	var count: int = battle.heroes.size()
	for i: int in count:
		starts.append(Vector2(HERO_START_X, _lane_y(i, count)))
	_squad.bounds = bounds
	_squad.setup_battle(battle.heroes, monsters, starts)
	_caster.setup(battle.heroes, monsters, rules, _squad)
	_skill_bar.setup(battle.heroes, _caster, rules)

	var list: Array[MonsterData] = battle.get_enemy_list()
	for i: int in list.size():
		var data: MonsterData = list[i]
		var monster: BattleMonster = BattleMonster.new()
		monster.setup_battle(data, battle.speed_table.get_speed(data.speed_tier) * battle.monster_speed_scale,
				_squad, battle.same_element_rate)
		monster.others = monsters
		monster.bounds = bounds
		# 원거리 몬스터는 뒤쪽, 근접 몬스터는 앞쪽에 흩어져 선다.
		var back: float = ENEMY_SPREAD_X * 0.5 if data.attack_kind == MonsterData.AttackKind.RANGED else 0.0
		# 들판 위아래의 가운데에 모여서 나타난다.
		var middle: float = (FIELD_TOP + FIELD_BOTTOM) * 0.5
		monster.position = Vector2(ENEMY_START_X + back + randf() * ENEMY_SPREAD_X * 0.5,
				middle + randf_range(-ENEMY_SPREAD_Y, ENEMY_SPREAD_Y) * 0.5)
		monster.died.connect(_on_monster_died)
		_monster_layer.add_child(monster)
		monsters.append(monster)
	_squad.fighting = true
	_caster.active = true
	_caster.state_changed.emit()


func _lane_y(index: int, count: int) -> float:
	if count <= 1:
		return (FIELD_TOP + FIELD_BOTTOM) * 0.5
	return lerpf(FIELD_TOP + 18.0, FIELD_BOTTOM - 4.0, float(index) / float(count - 1))


func _on_monster_died(monster: Monster) -> void:
	monsters.erase(monster)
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
	_caster.cancel_aim()
	_caster.active = false
	_caster.state_changed.emit()
	for monster: Monster in monsters:
		monster.set_process(false)
	_result_label.text = "승리!" if victory else "패배..."
	_retry_button.visible = true


# --- 입력 (디펜스와 같다) ------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if ended or not _caster.is_aiming():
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


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or ended:
		return
	if key.keycode == KEY_ESCAPE:
		_caster.cancel_aim()
		return
	var hero_index: int = -1
	if key.keycode >= KEY_1 and key.keycode <= KEY_5:
		hero_index = key.keycode - KEY_1
	elif key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_5:
		hero_index = key.keycode - KEY_KP_1
	if hero_index >= 0 and hero_index < battle.heroes.size():
		_caster.request_aim(hero_index)
		_caster.update_aim(get_local_mouse_position())
		get_viewport().set_input_as_handled()
