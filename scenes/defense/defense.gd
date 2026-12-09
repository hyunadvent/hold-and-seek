extends Control
## 디펜스 한 판의 진행.
## 게임 흐름으로 들어왔으면: 영웅 배치 → 몬스터 정보와 장애물 고르기 → 장애물 배치 → (대화) → 웨이브.
## 디펜스 씬을 바로 실행하면(시험용): 장애물 배치 → 웨이브 (영웅은 시험용 설정대로 선다).
## 웨이브에서는 몬스터를 내보내고, 병력이 화살을 쏘고, 성벽 내구도와 처치 수를 관리한다.

enum Phase { HERO_SETUP, BRIEFING, PLACEMENT, TALK, WAVE, RESULT }

## 병력(궁수)은 화면에 보이지 않는 양옆 성벽 위에 절반씩 서 있다.
## 화면 끝에서 FIRST_MARGIN만큼 떨어진 곳부터 SPACING 간격으로 바깥쪽으로 퍼져 있다.
const ARCHER_FIRST_MARGIN: int = 16
const ARCHER_SPACING: int = 16
## 사거리 반원의 중심 높이 (성벽 위).
const ARCHER_RANGE_CENTER_Y: int = Battlefield.WALL_TOP + 28
## 화살이 보이기 시작하는 높이. 멀리서 날아오므로 성벽보다 높은 곳으로 들어온다.
const ARROW_ORIGIN_Y: int = Battlefield.WALL_TOP - 40
## 몬스터 정보 화면에서 남은 근원 때문에 또 나오는 몬스터 줄의 색.
const COLOR_REINFORCEMENT: Color = Color(1.0, 0.55, 0.45)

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
@onready var _hero_setup: HeroSetupLayer = $GameView/GameViewport/Battlefield/HeroSetupLayer
@onready var _dialogue: DialogueBox = $DialogueBox
## 떨어진 아이템 표시 (전장 위, 몬스터보다 아래에 그린다).
var _item_drops: ItemDropLayer
## 몬스터를 발 높이 순서로 그리는 층.
var _monster_layer: Node2D
## 룰렛 표시와 스크롤 버튼 (게임 화면 밖 UI).
var _roulette: RoulettePanel
## 시험용 스크롤(`--scrolls=all`)을 이미 주었는지 (웨이브마다 또 주지 않게).
var _test_scrolls_given: bool = false
var _instant_bar: GridContainer
var _instant_buttons: Array[Button] = []
## 인스턴트 아이템 칸 (아래 영웅 판 오른쪽 끝): 칸 크기·간격(px), 한 줄 칸 수, 오른쪽 여백, 영웅 판에서 비워 둘 너비. [임시]
const INSTANT_CELL: int = 20
const INSTANT_GAP: int = 2
const INSTANT_COLUMNS: int = 3
const INSTANT_RIGHT_MARGIN: float = 7.0
const INSTANT_RESERVE: float = 32.0
## 영웅 배치 단계에서 자리를 고르면 뜨는 영웅 목록, 몬스터 정보와 장애물 고르기 창.
var _hero_pick: PanelContainer = null
var _briefing: PanelContainer = null
## 몬스터 정보 화면에서 여는 장비 화면 (게임 흐름의 디펜스에서만 만든다).
var _equipment: EquipmentScreen = null
## 정해진 패배로 끝나 후퇴 대화를 하는 중인지.
var _retreating: bool = false
## 이 디펜스에 서는 일행 (영웅 배치 단계의 순서).
var _party_heroes: Array[HeroData] = []
## 배치 변경 중에만 보이는 "취소" 버튼 (처음 필요할 때 만든다).
var _cancel_button: Button = null
## 남은 근원 때문에 더해진 몬스터: config.monsters에서 이 번호부터 (없으면 -1)와, 그 근원 이름들.
var _reinforcement_from: int = -1
var _reinforcement_sources: Array[String] = []


func _ready() -> void:
	_build_roulette()
	_caster.state_changed.connect(func() -> void:
		if _instant_bar != null:
			_refresh_scroll_button())
	_item_drops = ItemDropLayer.new()
	_battlefield.add_child(_item_drops)
	_battlefield.move_child(_item_drops, _obstacles.get_index() + 1)
	# 몬스터 층 (사용자 요청: 뒤에 있는 몬스터가 앞 몬스터를 가렸다): 발 높이 순서로 그려 화면 아래(앞) 몬스터가 위에 온다.
	# 떨어진 아이템 위, 그 뒤에 넣는 화살·효과 아래.
	_monster_layer = Node2D.new()
	_monster_layer.name = "MonsterLayer"
	_monster_layer.y_sort_enabled = true
	_battlefield.add_child(_monster_layer)
	_battlefield.move_child(_monster_layer, _item_drops.get_index() + 1)
	# 게임 흐름으로 들어왔으면 일행(보유 영웅)이 성벽에 선다.
	var use_party: bool = GameState.in_game and not GameState.run.party.is_empty()
	if GameState.in_game and GameState.get_defense_config() != null:
		# 이번 디펜스의 설정 (최후의 성채: 스테이지 1).
		config = GameState.get_defense_config()
	# 첫 성채(잃어버린 수도의 튜토리얼 성채)는 낡고 부서진 성벽으로 그린다.
	_battlefield.ruined_fortress = GameState.in_game and not GameState.run.at_last_wall
	# 시험용: 디펜스를 따로 띄울 때 `-- --fortress=ruined`(튜토리얼 성채) / `--fortress=last`(최후의 성채, 기본)로 고른다.
	if not GameState.in_game:
		_battlefield.ruined_fortress = OS.get_cmdline_user_args().has("--fortress=ruined")
	if use_party:
		config = config.duplicate()
		config.heroes = GameState.run.party.duplicate()
		# 없애지 않은 근원의 몬스터가 이번 웨이브에 더해진다 (첫 웨이브의 근원: 그 몬스터 50마리).
		var reinforcements: Array[Array] = GameState.get_source_reinforcements()
		if not reinforcements.is_empty():
			config.monsters = config.monsters.duplicate()
			config.monster_counts = config.monster_counts.duplicate()
			_reinforcement_from = config.monsters.size()
			for pair: Array in reinforcements:
				config.monsters.append(pair[0])
				config.monster_counts.append(int(pair[1]))
				_reinforcement_sources.append(str(pair[2]))
	# 스테이지의 어두운 정도 (2D 조명, [임시] 지금은 모두 흰색 = 조명 전 밝기).
	_battlefield.lighting.set_ambient(config.ambient)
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
	_battlefield.set_movement_rules(Units.to_px(config.hero_rules.run_speed), config.hero_rules.climb_time, config.hero_rules.field_scale)
	# 아래 스킬바의 영웅 묶음을 누르면 그 영웅을 고른다 (전장에서 영웅을 누른 것과 같다. 같은 영웅이면 취소).
	_skill_bar.hero_clicked.connect(func(hero_index: int) -> void:
		if _phase == Phase.WAVE and not _caster.is_aiming():
			_set_move_selected(-1 if hero_index == _move_selected else hero_index))
	_squad.hero_died.connect(func(hero_index: int) -> void:
		if _squad.get_state(hero_index).data.is_protagonist:
			_end_wave(false, "주인공이 쓰러졌습니다")
		if hero_index == _move_selected:
			_set_move_selected(-1))
	_caster.damage_dealt.connect(_damage_numbers.add_monster_damage)
	_squad.hero_number.connect(_damage_numbers.add_hero_number)
	_dialogue.finished.connect(_on_talk_finished)

	_obstacles.setup(
		config.obstacle_count,
		config.obstacle_length,
		config.obstacle_thickness,
		config.obstacle_slow_multiplier,
		config.obstacle_max_hp
	)
	_obstacles.changed.connect(_update_placement_info)
	_start_button.pressed.connect(_on_start_pressed)
	mouse_exited.connect(_obstacles.hide_ghost)

	if use_party:
		_party_heroes = config.heroes.duplicate()
		_hero_setup.all_placed.connect(_on_heroes_placed)
		var saved: Dictionary = _saved_slots(_party_heroes)
		if not saved.is_empty():
			# 전에 배치한 자리가 있으면 그대로 세우고 바로 몬스터 정보로 넘어간다 (거기서 배치를 바꿀 수 있다).
			_hero_setup.hide()
			_apply_slots(saved)
		else:
			# 사다리로 올라온 일행을 성벽 위 자리에 세운다.
			# 이 성채를 지키던 영웅(첫 성채: 루이, 클레어, 찰스)은 이미 자기 자리에 서 있다.
			var garrison: Dictionary = GameState.get_garrison()
			_begin_hero_setup(_party_heroes, [] as Array[float], garrison["heroes"], garrison["slots"])
	else:
		_hero_setup.hide()
		_setup_heroes(config.heroes, [] as Array[float], [] as Array[int])
		_update_placement_info()


## 성벽 위에 영웅을 세우고 영웅 관련 부분(기본 공격, 스킬, 스킬바)을 준비한다.
## xs: 영웅마다 자리의 가로 중심, slots: 자리 번호(0~4). 비어 있으면 영웅 수에 맞춰 가운데 기준으로 선다.
func _setup_heroes(heroes: Array[HeroData], xs: Array[float], slots: Array[int]) -> void:
	config.heroes = heroes
	_battlefield.set_hero_count(heroes.size())
	var colors: Array[Color] = []
	for hero: HeroData in heroes:
		colors.append(hero.color)
	_battlefield.set_hero_colors(colors)
	var frames: Array[SpriteFrames] = []
	for hero: HeroData in heroes:
		frames.append(hero.sprite_frames)
	_battlefield.set_hero_frames(frames)
	_battlefield.squad = _squad
	if not xs.is_empty():
		_battlefield.set_hero_homes(xs)
	_squad.setup(heroes, _monsters)
	_caster.setup(heroes, _monsters, config.hero_rules, _squad)
	_skill_bar.setup(heroes, _caster, config.hero_rules, slots)


## 영웅 배치를 시작한다: 성벽 위 빈 자리가 반짝이고, 자리를 고르면 영웅 목록이 뜬다.
## start_xs: 영웅들이 서 있는 곳 (배치 변경: 지금 자리. 비어 있으면 사다리 옆에서 기다린다).
func _begin_hero_setup(heroes: Array[HeroData], start_xs: Array[float],
		garrison: Array[HeroData] = [], garrison_slots: Array[int] = []) -> void:
	_phase = Phase.HERO_SETUP
	# 배치하는 동안 성벽 위 영웅은 배치 화면이 그린다 (배치 변경이면 세워 둔 영웅을 치운다).
	var none: Array[HeroData] = []
	_squad.setup(none, _monsters)
	_caster.setup(none, _monsters, config.hero_rules, _squad)
	_battlefield.set_hero_count(0)
	_hero_setup.setup(heroes, Units.to_px(config.hero_rules.run_speed), garrison, garrison_slots, start_xs)
	_hero_setup.show()
	# 배치가 끝나기 전에는 스킬바를 비워 둔다.
	_skill_bar.setup([] as Array[HeroData], _caster, config.hero_rules)
	_placement_info.text = "성벽 위 빛나는 자리를 눌러 영웅을 배치하세요"
	_start_button.hide()
	_placement_panel.show()


## 일행 모두의 전에 고른 자리 (영웅 → 자리). 한 명이라도 없거나 자리가 겹치면 빈 사전.
func _saved_slots(heroes: Array[HeroData]) -> Dictionary:
	var saved: Dictionary = {}
	for hero: HeroData in heroes:
		if not GameState.run.hero_slots.has(hero):
			return {}
		var slot: int = int(GameState.run.hero_slots[hero])
		if slot < 0 or slot >= Battlefield.SLOT_COUNT or saved.values().has(slot):
			return {}
		saved[hero] = slot
	return saved


## 영웅 → 자리로 성벽에 세우고(자리 왼쪽부터의 순서), 몬스터 정보와 장애물 고르기를 보인다.
func _apply_slots(slot_of: Dictionary) -> void:
	var heroes: Array[HeroData] = []
	for hero: Variant in slot_of.keys():
		heroes.append(hero as HeroData)
	heroes.sort_custom(func(a: HeroData, b: HeroData) -> bool: return int(slot_of[a]) < int(slot_of[b]))
	var xs: Array[float] = []
	var slots: Array[int] = []
	for hero: HeroData in heroes:
		slots.append(int(slot_of[hero]))
		xs.append(Battlefield.slot_x(int(slot_of[hero])))
		GameState.run.hero_slots[hero] = int(slot_of[hero])
	_setup_heroes(heroes, xs, slots)
	_phase = Phase.BRIEFING
	_placement_panel.hide()
	_show_briefing()


## 영웅 배치가 끝났다: 고른 자리를 기억하고(다음 디펜스에서 그대로 쓴다) 자리대로 세운다.
func _on_heroes_placed() -> void:
	_close_hero_pick()
	_show_cancel_button(false)
	var result: Dictionary = _hero_setup.get_result()
	var heroes: Array[HeroData] = result["heroes"]
	var xs: Array[float] = result["xs"]
	var slot_of: Dictionary = {}
	for k: int in heroes.size():
		slot_of[heroes[k]] = roundi((xs[k] - Battlefield.slot_x(0)) / Battlefield.HERO_SPACING)
	_hero_setup.hide()
	_apply_slots(slot_of)


## 몬스터 정보 화면의 "영웅 배치 변경": 영웅들이 지금 자리에 선 채로 배치를 다시 한다.
func _change_hero_placement() -> void:
	if _briefing != null:
		_briefing.queue_free()
		_briefing = null
	var start_xs: Array[float] = []
	for hero: HeroData in _party_heroes:
		start_xs.append(Battlefield.slot_x(int(GameState.run.hero_slots.get(hero, 0))))
	_begin_hero_setup(_party_heroes, start_xs)
	_show_cancel_button(true)


## 배치 변경의 "취소": 배치를 시작하기 전의 자리(기억해 둔 자리)로 되돌리고 몬스터 정보로 돌아간다.
func _cancel_hero_placement() -> void:
	if _phase != Phase.HERO_SETUP:
		return
	var saved: Dictionary = _saved_slots(_party_heroes)
	if saved.is_empty():
		return
	_close_hero_pick()
	_show_cancel_button(false)
	_hero_setup.stop()
	_hero_setup.hide()
	_apply_slots(saved)


## 배치 변경 중에만 배치 안내 아래에 "취소" 버튼을 보인다.
func _show_cancel_button(visible_now: bool) -> void:
	if _cancel_button == null:
		_cancel_button = Button.new()
		_cancel_button.text = "취소"
		_cancel_button.focus_mode = Control.FOCUS_NONE
		_cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_cancel_button.pressed.connect(_cancel_hero_placement)
		_start_button.get_parent().add_child(_cancel_button)
	_cancel_button.visible = visible_now


## 영웅 배치: 빈 자리를 누르면 그 자리 위에 아직 자리가 없는 영웅 목록이 뜬다.
func _handle_hero_setup_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_RIGHT:
		_close_hero_pick()
		return
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	var slot: int = _hero_setup.slot_at_point(button.position)
	if slot < 0 or _hero_setup.is_slot_taken(slot):
		_close_hero_pick()
		return
	_open_hero_pick(slot)


func _open_hero_pick(slot: int) -> void:
	_close_hero_pick()
	_hero_setup.selected_slot = slot
	_hero_pick = PanelContainer.new()
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	_hero_pick.add_child(rows)
	var title: Label = Label.new()
	title.text = "이 자리에 설 영웅"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	for k: int in _hero_setup.get_unplaced():
		var hero: HeroData = config.heroes[k]
		var line: HBoxContainer = HBoxContainer.new()
		if hero.portrait != null:
			# 얼굴 그림 (16x16을 2배로, 픽셀이 고르게)
			var face: TextureRect = TextureRect.new()
			face.texture = hero.portrait
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.custom_minimum_size = Vector2(32, 32)
			face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(face)
		else:
			var swatch: ColorRect = ColorRect.new()
			swatch.color = hero.color
			swatch.custom_minimum_size = Vector2(8, 8)
			swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(swatch)
		var pick: Button = Button.new()
		pick.text = "%s (%s Lv%d)" % [hero.display_name, hero.role, hero.level]
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pressed.connect(func() -> void:
			_hero_setup.assign(k, slot)
			_close_hero_pick())
		line.add_child(pick)
		rows.add_child(line)
	add_child(_hero_pick)
	# 고른 자리 바로 위 (화면 밖으로 나가지 않게).
	_hero_pick.reset_size()
	var x: float = clampf(Battlefield.slot_x(slot) - _hero_pick.size.x * 0.5, 4.0, 636.0 - _hero_pick.size.x)
	_hero_pick.position = Vector2(x, Battlefield.WALL_TOP - _hero_pick.size.y - 6.0)


func _close_hero_pick() -> void:
	if _hero_pick != null:
		_hero_pick.queue_free()
		_hero_pick = null
	_hero_setup.selected_slot = -1


## 몬스터 정보와 장애물 고르기를 한 화면에 보인다. 장애물을 고르면 장애물 배치로 넘어간다.
## (장애물 종류는 아직 판 하나뿐이다. 고르는 방식과 종류는 설계를 받으면 바꾼다.)
func _show_briefing() -> void:
	_briefing = PanelContainer.new()
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	_briefing.add_child(columns)

	var info: VBoxContainer = VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	columns.add_child(info)
	var info_title: Label = Label.new()
	info_title.text = "이번 웨이브 몬스터" if config.stage_name == "" else "%s · 이번 웨이브 몬스터" % config.stage_name
	info_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	info.add_child(info_title)
	for i: int in mini(config.monsters.size(), config.monster_counts.size()):
		if config.monster_counts[i] <= 0:
			continue
		var line: Label = _monster_line(config.monsters[i], "%d마리" % config.monster_counts[i])
		if _reinforcement_from >= 0 and i >= _reinforcement_from:
			# 없애지 않은 근원 때문에 지난 웨이브의 몬스터가 또 나온다.
			line.text = "[또 나옴] " + line.text
			line.add_theme_color_override("font_color", COLOR_REINFORCEMENT)
		info.add_child(line)
	if _reinforcement_from >= 0:
		var note: Label = Label.new()
		var names: String = ", ".join(_reinforcement_sources)
		note.text = "%s를 없애지 않아 지난 웨이브의 몬스터가 또 나옵니다" % names
		note.add_theme_color_override("font_color", COLOR_REINFORCEMENT)
		note.add_theme_font_size_override("font_size", 9)
		info.add_child(note)
	if config.boss != null:
		info.add_child(_monster_line(config.boss, "보스"))

	var pick: VBoxContainer = VBoxContainer.new()
	pick.add_theme_constant_override("separation", 4)
	columns.add_child(pick)
	var pick_title: Label = Label.new()
	pick_title.text = "장애물 고르기"
	pick_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	pick.add_child(pick_title)
	var plank: CheckBox = CheckBox.new()
	plank.text = "나무 판 x%d (내구도 %d)" % [config.obstacle_count, int(config.obstacle_max_hp)]
	plank.button_pressed = true
	plank.focus_mode = Control.FOCUS_NONE
	pick.add_child(plank)
	var done: Button = Button.new()
	done.text = "선택 완료"
	done.focus_mode = Control.FOCUS_NONE
	done.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done.pressed.connect(func() -> void: _finish_briefing(plank.button_pressed))
	pick.add_child(done)
	if not _party_heroes.is_empty():
		# 게임 흐름의 디펜스: 성벽 위 영웅 자리를 다시 정할 수 있다.
		var change: Button = Button.new()
		change.text = "영웅 배치 변경"
		change.focus_mode = Control.FOCUS_NONE
		change.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		change.pressed.connect(_change_hero_placement)
		pick.add_child(change)
		var equip: Button = Button.new()
		equip.text = "장비 (I)"
		equip.focus_mode = Control.FOCUS_NONE
		equip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		equip.pressed.connect(_open_equipment)
		pick.add_child(equip)

	add_child(_briefing)
	_briefing.reset_size()
	_briefing.position = ((Vector2(640.0, 360.0) - _briefing.size) * 0.5).round()


func _monster_line(data: MonsterData, count_text: String) -> Label:
	var kind: String = ("근접" if data.attack_kind == MonsterData.AttackKind.MELEE else "원거리") \
			+ "-" + ("지상" if data.movement == MonsterData.Movement.GROUND else "비행")
	var line: Label = Label.new()
	line.text = "%s  %s · %s · 체력 %d · 방어 %d · %s" % [data.display_name, count_text, kind, int(data.max_hp), int(data.defense),
			Element.NAMES.get(data.element, "")]
	return line


## 몬스터 정보 화면의 "장비" (I 키): 장비 화면을 연다. 닫으면 바뀐 장비로 영웅을 다시 세운다.
func _open_equipment() -> void:
	if _phase != Phase.BRIEFING or _briefing == null or _party_heroes.is_empty():
		return
	if _equipment == null:
		_equipment = EquipmentScreen.new()
		add_child(_equipment)
		_equipment.closed.connect(_on_equipment_closed)
	elif _equipment.visible:
		return
	move_child(_equipment, -1)
	_briefing.hide()
	_equipment.open()


## 장비 화면을 닫았다: 바뀐 장비 수치(체력, 공격 등)로 영웅을 다시 세우고 몬스터 정보를 다시 보인다.
func _on_equipment_closed() -> void:
	if _briefing != null:
		_briefing.queue_free()
		_briefing = null
	var saved: Dictionary = _saved_slots(_party_heroes)
	if saved.is_empty():
		_show_briefing()
	else:
		_apply_slots(saved)


## 장애물을 골랐다: 고른 장애물로 장애물 배치 단계를 시작한다.
func _finish_briefing(use_planks: bool) -> void:
	_briefing.queue_free()
	_briefing = null
	_obstacles.setup(
		config.obstacle_count if use_planks else 0,
		config.obstacle_length,
		config.obstacle_thickness,
		config.obstacle_slow_multiplier,
		config.obstacle_max_hp
	)
	_phase = Phase.PLACEMENT
	_start_button.show()
	_placement_panel.show()
	_update_placement_info()


## "웨이브 시작": 이번 디펜스에 웨이브 전 대화가 있으면 먼저 대화하고 웨이브를 시작한다.
func _on_start_pressed() -> void:
	var quest: QuestData = GameState.run.defense_quest if GameState.in_game else null
	var talk: String = quest.defense_start_dialogue if quest != null else ""
	if talk == "":
		_start_wave()
		return
	_phase = Phase.TALK
	_placement_panel.hide()
	_obstacles.drop_held()
	_obstacles.hide_ghost()
	_dialogue.open(talk)


func _on_talk_finished() -> void:
	if _retreating:
		GameState.start_retreat()
	elif _phase == Phase.TALK:
		_start_wave()


func _process(delta: float) -> void:
	if _phase != Phase.WAVE:
		return
	_elapsed += delta
	_hud.set_time(_elapsed)
	_step_selected_hero(delta)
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
	if _phase == Phase.BRIEFING or (_phase == Phase.RESULT and not _retreating):
		return
	if _phase == Phase.HERO_SETUP:
		_handle_hero_setup_input(event)
		return
	if _phase == Phase.TALK or _retreating:
		# 대화창: 클릭하면 다음 대사 (이 화면이 마우스를 먼저 받으므로 여기서 넘긴다).
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_dialogue.advance()
		return
	if _phase == Phase.WAVE:
		if _caster.is_aiming():
			# 스킬을 조준·사용해도 고른 영웅은 그대로 둔다 (사용자 요청).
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
		# 사다리를 타도 고르기는 그대로 둔다 (내려간 뒤 방향키로 옮기거나 Tab으로 다시 오르게).
		return
	if hero >= 0:
		# 다른 영웅을 누르면 그 영웅으로 바꾸고, 같은 영웅을 누르면 취소한다.
		_set_move_selected(-1 if hero == _move_selected else hero)
		return
	if _battlefield.is_hero_in_field(_move_selected) and point.y < FortressArt.wall_front_y(point.x):
		_battlefield.order_hero_walk(_move_selected, point)
	# 고르기는 그 영웅을 다시 누르거나 다른 영웅을 누를 때만 바뀐다 (오른쪽 클릭·Esc는 취소).


## 고른 영웅이 성벽 앞에 있으면 누르고 있는 방향키(또는 WASD) 쪽으로 걷는다.
func _step_selected_hero(delta: float) -> void:
	if _move_selected < 0 or _caster.is_aiming():
		return
	var dir: Vector2 = Vector2(
		float(_held(KEY_RIGHT, KEY_D)) - float(_held(KEY_LEFT, KEY_A)),
		float(_held(KEY_DOWN, KEY_S)) - float(_held(KEY_UP, KEY_W)))
	_battlefield.step_hero_field(_move_selected, dir, delta)


## 방향키나 그 자리의 WASD 중 하나라도 눌려 있는지 (자판 배열과 상관없이 같은 자리 키).
func _held(arrow: Key, letter: Key) -> bool:
	return Input.is_physical_key_pressed(arrow) or Input.is_physical_key_pressed(letter)


func _set_move_selected(hero_index: int) -> void:
	if hero_index >= 0 and not _squad.is_alive(hero_index):
		hero_index = -1
	_move_selected = hero_index
	_battlefield.set_move_selected(hero_index)
	_skill_bar.set_picked(hero_index)


## 배치 단계: Q/E로도 판의 각도를 돌린다. 웨이브: Esc로 조준이나 영웅 고르기를 취소한다.
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _phase in [Phase.RESULT, Phase.HERO_SETUP, Phase.BRIEFING, Phase.TALK]:
		if _phase == Phase.HERO_SETUP and key.keycode == KEY_ESCAPE:
			_close_hero_pick()
		elif _phase == Phase.BRIEFING and key.keycode == KEY_I:
			_open_equipment()
		return
	if _phase == Phase.WAVE:
		if key.keycode == KEY_ESCAPE:
			# 조준 중이면 조준만 취소하고, 아니면 영웅 고르기를 취소한다.
			if _caster.is_aiming():
				_caster.cancel_aim()
			else:
				_set_move_selected(-1)
			return
		# Tab: 고른 영웅이 가까운 사다리로 가서 타고 내려가거나 올라온다.
		if key.keycode == KEY_TAB:
			if _move_selected >= 0 and not _caster.is_aiming():
				_battlefield.order_hero_ladder(_move_selected, _battlefield.nearest_ladder(_move_selected))
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_Q:
			_use_scroll()
			get_viewport().set_input_as_handled()
			return
		# 스페이스: 숫자키로 고르는 중인 영웅이 있으면 그 영웅의 장비 스킬, 아니면 도는 룰렛을 멈춘다.
		if key.keycode == KEY_SPACE:
			if _caster.key_space():
				_caster.update_aim(get_local_mouse_position())
			else:
				_roulette.stop()
			get_viewport().set_input_as_handled()
			return
		# 숫자키 1~5: 그 번호 영웅의 스킬 조준을 시작한다 (스킬바 버튼을 누른 것과 같다).
		var hero_index: int = _get_hero_hotkey_index(key.keycode)
		if hero_index >= 0 and hero_index < config.heroes.size():
			_caster.key_hero(hero_index)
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
	_give_test_scrolls()
	_refresh_scroll_button()


## 시험용: 실행할 때 `-- --scrolls=all`을 붙이면 룰렛 스크롤을 종류별로 하나씩 든 채로 웨이브를 시작한다.
func _give_test_scrolls() -> void:
	if _test_scrolls_given or config.roulette == null or not OS.get_cmdline_user_args().has("--scrolls=all"):
		return
	_test_scrolls_given = true
	for scroll: SkillData in config.roulette.scrolls:
		if _caster.get_scrolls().size() < _max_instant_items():
			_caster.add_scroll(scroll)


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
	# 숲 속의 지상 몬스터는 숲에 가려 보이지 않고 공격받지 않는다.
	monster.forest_cover = true
	# 쓰러짐 그림이 있으면 다 보여 준 뒤 지운다.
	monster.play_death = true
	monster.attacked.connect(_on_monster_attacked)
	monster.wall_hit = _on_monster_attacked
	monster.attacked_hero.connect(func(hero_index: int, damage: int) -> void: _squad.damage_hero(hero_index, damage))
	monster.died.connect(_on_monster_died)
	_monsters.append(monster)
	monster.effect_layer = _battlefield
	_monster_layer.add_child(monster)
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
	var last: bool = _spawned >= _spawn_order.size() and (config.boss == null or _boss_spawned) and _monsters.is_empty()
	_try_drop_item(monster.position, last)
	_kills += 1
	_hud.set_kills(_kills)
	_hud.set_wave(1, config.get_total_count() - _kills)
	# 룰렛: 처치 수가 정해진 수에 닿을 때마다 (마지막 몬스터는 웨이브가 끝나므로 돌리지 않는다).
	if config.roulette != null and config.roulette.kills_per_spin > 0 and not last \
			and _kills % config.roulette.kills_per_spin == 0:
		_roulette.spin(config.roulette.pick())


## 웨이브를 끝낸다: 전장을 멈추고 점수와 탐색 안개 걷기 횟수를 결과 화면에 보인다.
## 패배하면 안개 걷기 횟수는 0이다.
func _end_wave(won: bool, reason: String) -> void:
	if _phase == Phase.RESULT:
		return
	_phase = Phase.RESULT
	_caster.cancel_aim()
	_instant_bar.hide()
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
	if GameState.defense_ends_in_retreat():
		# 프롤로그의 정해진 패배: 결과 화면 대신 후퇴 대화를 하고 최후의 성채로 후퇴한다 (이겨도 같다).
		_retreating = true
		var talk: String = GameState.run.defense_quest.retreat_dialogue
		if talk != "":
			_dialogue.open(talk)
		else:
			GameState.start_retreat()
		return
	_result_panel.show_result(won, reason, details, cells, GameState.is_first_round())


## 몬스터가 죽을 때 낮은 확률(config.item_drop_rate)로 아이템이 그 자리에 떨어진다 (게임 중일 때만).
## 전장에는 주머니가 남고, 탐색 맵의 그 칸에 놓여 끝난 뒤 탐색에서 줍는다.
## 마지막 몬스터(last)는 config.last_monster_drop을 반드시 떨어뜨린다.
func _try_drop_item(point: Vector2, last: bool = false) -> void:
	if not GameState.in_game:
		return
	if last and config.last_monster_drop != null:
		GameState.drop_item(point, config.last_monster_drop)
		_item_drops.add_drop(point)
	if config.item_drop_rate <= 0.0 or config.item_drop_pool.is_empty():
		return
	if randf() >= config.item_drop_rate:
		return
	GameState.drop_item(point, config.item_drop_pool.pick_random())
	_item_drops.add_drop(point)


# --- 룰렛과 스크롤 -------------------------------------------------------

func _build_roulette() -> void:
	_roulette = RoulettePanel.new()
	add_child(_roulette)
	_roulette.landed.connect(_on_roulette_landed)
	if config.roulette != null:
		_roulette.set_names(config.roulette.get_reel_names())
	# 스크롤 효과(성채 수리, 몬스터 되돌리기, 전장 흔들림)가 이 화면에 닿게 한다.
	_caster.field = self
	_caster.ground_squash = Battlefield.GROUND_SQUASH
	# 인스턴트 아이템 칸 (사용자 요청: 전장을 가리지 않게): 아래 영웅 판의 오른쪽 끝에 아이콘 칸 3x2.
	# 영웅 묶음들은 INSTANT_RESERVE의 절반만큼 왼쪽으로 비켜 준다. 이름과 설명은 말풍선으로 보인다.
	_skill_bar.reserve_right(INSTANT_RESERVE)
	_instant_bar = GridContainer.new()
	_instant_bar.columns = INSTANT_COLUMNS
	_instant_bar.add_theme_constant_override("h_separation", INSTANT_GAP)
	_instant_bar.add_theme_constant_override("v_separation", INSTANT_GAP)
	var rows: int = ceili(float(_max_instant_items()) / float(INSTANT_COLUMNS))
	var grid_size: Vector2 = Vector2(
			INSTANT_COLUMNS * INSTANT_CELL + (INSTANT_COLUMNS - 1) * INSTANT_GAP,
			rows * INSTANT_CELL + (rows - 1) * INSTANT_GAP)
	var bar_top: float = 360.0 - _skill_bar.size.y
	_instant_bar.position = Vector2(640.0 - INSTANT_RIGHT_MARGIN - grid_size.x,
			roundf(bar_top + (_skill_bar.size.y - grid_size.y) * 0.5))
	add_child(_instant_bar)
	for i: int in _max_instant_items():
		var button: Button = Button.new()
		# 빈 칸(누를 수 없음)은 어두운 홈, 아이템이 든 칸은 테두리가 빛난다 (테마의 InstantSlot).
		button.theme_type_variation = &"InstantSlot"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(INSTANT_CELL, INSTANT_CELL)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		if i == 0:
			# 첫 칸의 단축키 Q는 왼쪽 위 모서리에.
			var key: Label = Label.new()
			key.text = "Q"
			key.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key.position = Vector2(1.0, -3.0)
			key.add_theme_font_size_override("font_size", 7)
			key.add_theme_color_override("font_color", UiStyle.BRONZE_3)
			button.add_child(key)
		button.pressed.connect(_use_scroll.bind(i))
		_instant_bar.add_child(button)
		# 안쪽 여백을 2px로 (테두리 그림은 그대로): 16px 아이콘이 20px 칸에 줄지 않고 들어간다.
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box: StyleBox = button.get_theme_stylebox(state).duplicate()
			box.content_margin_top = 2.0
			box.content_margin_bottom = 2.0
			box.content_margin_left = 2.0
			box.content_margin_right = 2.0
			button.add_theme_stylebox_override(state, box)
		_instant_buttons.append(button)
	_instant_bar.hide()


## 룰렛이 멈췄다: 나온 스크롤을 인스턴트 아이템 칸에 넣는다 (웨이브 중일 때만). 꽝이면 아무것도 없다.
func _on_roulette_landed(result: int) -> void:
	if _phase != Phase.WAVE or result == RouletteData.NOTHING:
		return
	var roulette: RouletteData = config.roulette
	if result < 0 or result >= roulette.scrolls.size():
		return
	var scroll: SkillData = roulette.scrolls[result]
	if _caster.get_scrolls().size() >= _max_instant_items():
		# 칸이 다 찼으면 새로 얻은 인스턴트 아이템은 버려진다.
		_roulette.set_result_text("%s — 칸이 가득 차 버려졌습니다" % scroll.display_name)
	else:
		_caster.add_scroll(scroll)
		_roulette.set_result_text("스크롤 획득 — %s" % scroll.display_name)
	_refresh_scroll_button()


## 전장의 몬스터를 모두 맨 뒤(숲 맨 위, 나오는 자리)로 보낸다. 가로 위치는 그대로다 (시간 되감기 스크롤).
func push_monsters_back() -> void:
	for monster: Monster in _monsters:
		if is_instance_valid(monster):
			monster.position.y = Battlefield.FOREST_TOP + monster.get_radius() * 2.0
			monster.queue_redraw()


## 성벽 내구도를 amount만큼 되살린다. 최대 내구도를 넘지 않는다 (성채 수리 스크롤).
func repair_wall(amount: int) -> void:
	_wall_hp = mini(_wall_hp + amount, config.wall_max_hp)
	_hud.set_wall_hp(_wall_hp, config.wall_max_hp)


## 전장을 흔든다 (메테오 스크롤처럼 큰 스킬).
func shake_screen(px: int, time: float) -> void:
	_battlefield.shake(px, time)


## 땅에 그을린 자국을 남긴다 (메테오 스크롤이 떨어진 자리, 반지름 px).
func add_scorch(center: Vector2, radius: float, squash: float = 1.0) -> void:
	_battlefield.add_scorch(center, radius, squash)


func _use_scroll(index: int = 0) -> void:
	if _phase != Phase.WAVE:
		return
	_caster.request_scroll(index)
	_caster.update_aim(get_local_mouse_position())


## 인스턴트 아이템 칸을 다시 그린다: 가진 스크롤은 아이콘(이름·설명은 말풍선), 빈 칸은 어두운 홈. 조준 중인 칸은 밝게.
func _refresh_scroll_button() -> void:
	var scrolls: Array = _caster.get_scrolls()
	_instant_bar.visible = _phase == Phase.WAVE
	for i: int in _instant_buttons.size():
		var button: Button = _instant_buttons[i]
		if i < scrolls.size():
			var skill: SkillData = scrolls[i].skill
			button.text = ""
			button.icon = skill.icon
			button.disabled = false
			button.tooltip_text = "%s%s\n%s" % [skill.display_name, "  (단축키 Q)" if i == 0 else "", skill.description]
			button.modulate = Color(1.0, 0.9, 0.4) if _caster.is_aiming_slot(scrolls[i]) else Color.WHITE
		else:
			button.text = ""
			button.icon = null
			button.disabled = true
			button.tooltip_text = "빈 칸 (룰렛으로 스크롤을 얻으면 들어온다)"
			button.modulate = Color.WHITE


func _max_instant_items() -> int:
	return config.roulette.max_instant_items if config.roulette != null else 5
