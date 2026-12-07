extends Control
## 탐색 화면: 바둑판 맵을 상하좌우로 한 칸씩 돌아다닌다.
## 새 칸이 밝혀지는 이동에만 안개 걷기 횟수를 쓴다. 밝혀진 곳 안에서는 계속 돌아다닐 수 있다.
## 방향키·WASD를 누르고 있으면 안개 속에서도 그대로 연속으로 움직인다 (안개를 걷는 칸마다 횟수를 쓴다).
## 영웅·NPC가 있는 칸으로 가려고 하면 들어가지 않고 대화가 나온다.
## 오른쪽 아래 버튼: 받은 요청(퀘스트)이 있으면 그 동작(예: "성벽으로 가"), 없으면 "디펜스로".

const KEY_DIRECTIONS: Dictionary = {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP,
	KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT,
	KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
## 키를 누르고 있을 때: 처음 한 칸 뒤 연속 이동을 시작하기까지의 시간, 연속 이동 간격(초).
const HOLD_DELAY: float = 0.25
const HOLD_INTERVAL: float = 0.14
## 퀘스트로 성벽까지 자동으로 걸을 때 한 칸 시간, 사다리를 오르는 시간, 디펜스 화면으로 확대하는 시간(초).
const AUTO_STEP_TIME: float = 0.09
const CLIMB_TIME: float = 1.0
const ZOOM_TIME: float = 1.2
## 후퇴 중 근원지 옆에서 멈춰 대화가 끝난 뒤 다시 걷기까지의 시간(초).
const RETREAT_STOP_TIME: float = 0.4
## 잠깐 보이는 알림이 남는 시간(초).
const NOTICE_TIME: float = 3.0
## 숨은 몬스터와 마주쳤을 때 화면이 번쩍인 뒤 전투로 넘어가기까지의 시간(초).
const ENCOUNTER_TIME: float = 0.8

## 누르고 있는 방향 키 (연속 이동용). 없으면 KEY_NONE.
var _held_key: Key = KEY_NONE
var _hold_timer: float = 0.0
## 지금 대화 중인 칸 이벤트.
var _event_entity: ExploreEntity = null
## 잠깐 보이는 알림 (영웅 합류 등)과 남은 시간.
var _notice: String = ""
var _notice_left: float = 0.0
## 퀘스트로 자동으로 걷는 남은 길. 걷는 동안과 성벽에 오르는 동안은 조작하지 않는다.
var _auto_path: Array[Vector2i] = []
var _auto_timer: float = 0.0
var _going_to_wall: bool = false
## 정해진 패배 뒤 최후의 성채로 후퇴하는 중인지.
var _retreating: bool = false
## 최후의 성채 도착 대화 중인지 (끝나면 스테이지 1 디펜스로 간다).
var _arrival_talk: bool = false
## 몬스터가 몰려오는 기운 대화 중인지 (끝나면 성벽으로 돌아간다).
var _warning_talk: bool = false
## 숨은 몬스터와 마주쳐 전투로 넘어가는 중인지.
var _encountering: bool = false
## 장비 화면과, 아래 띠의 장비 버튼.
var _equipment: EquipmentScreen
var _equipment_button: Button
## 처음 아이템을 얻었을 때 뜨는 장착 안내 창.
var _equip_tip: PanelContainer
## 마우스로 끌어 맵 보기: 누르고 있는지, 끄는 중인지, 누른 곳. 이만큼(px) 넘게 움직여야 끄는 것으로 본다.
var _press_active: bool = false
var _dragging: bool = false
var _press_position: Vector2 = Vector2.ZERO
const DRAG_THRESHOLD: float = 4.0

@onready var _map_view: ExploreMap = $MapView/MapViewport/ExploreMap
@onready var _viewport: SubViewport = $MapView/MapViewport
@onready var _top: Control = $Top
@onready var _bottom: Control = $Bottom
@onready var _round: Label = $Top/Items/Round
@onready var _clears: Label = $Top/Items/Clears
@onready var _party: Label = $Top/Items/Party
@onready var _hint: Label = $Bottom/Items/Hint
@onready var _action: Button = $Bottom/Items/Action
@onready var _dialogue: DialogueBox = $DialogueBox
@onready var _choice: Control = $Choice
@onready var _choice_prompt: Label = $Choice/Rows/Prompt
@onready var _choice_go: Button = $Choice/Rows/Buttons/GoNow
@onready var _choice_stay: Button = $Choice/Rows/Buttons/Stay


func _ready() -> void:
	_build_equipment()
	_map_view.setup(GameState.map)
	_map_view.zoom_in_finished.connect(GameState.start_defense)
	_action.pressed.connect(_on_action_pressed)
	_dialogue.finished.connect(_on_dialogue_finished)
	_choice_go.pressed.connect(func() -> void:
		_choice.hide()
		_start_quest())
	_choice_stay.pressed.connect(func() -> void:
		_choice.hide()
		_refresh())
	_choice.hide()
	_map_view.back_ladder_finished.connect(_on_back_ladder_finished)
	_map_view.climb_finished.connect(_on_last_wall_climbed)
	_refresh()
	if GameState.run.pending_retreat:
		_start_retreat()
	_pick_up_here()
	if GameState.pending_notice != "":
		_show_notice(GameState.pending_notice)
		GameState.pending_notice = ""


## 정해진 패배 뒤 후퇴: 첫 성채 뒤쪽 사다리로 내려가 지그재그로 최후의 성채까지 걸어간다.
## 도중에 첫 웨이브 몬스터의 근원지 옆에서 멈춰 대화하고, 최후의 성채 성벽 위로 올라가면 끝난다.
func _start_retreat() -> void:
	_going_to_wall = true
	_retreating = true
	_map_view.show_steps = false
	_top.hide()
	_bottom.hide()
	_map_view.start_retreat(ZOOM_TIME, CLIMB_TIME)


func _on_back_ladder_finished() -> void:
	_top.show()
	_bottom.show()
	_auto_path = GameState.map.get_retreat_path()
	_auto_timer = AUTO_STEP_TIME
	_refresh()


## 최후의 성채 성벽 위에 올라왔다: 도착 대화(크리스와 멀린, 병사의 외침)를 하고 스테이지 1 디펜스를 준비한다.
func _on_last_wall_climbed() -> void:
	var quest: QuestData = GameState.run.defense_quest
	GameState.finish_retreat()
	_retreating = false
	_show_notice("최후의 성벽에 도착했습니다")
	if quest != null and quest.arrival_dialogue != "":
		_arrival_talk = true
		_dialogue.open(quest.arrival_dialogue)
	else:
		_start_stage_defense()


## 최후의 성채에서 디펜스를 시작한다: 디펜스 화면 크기로 줄어든 뒤 넘어간다 (위아래 띠는 치운다).
func _start_stage_defense() -> void:
	_top.hide()
	_bottom.hide()
	_map_view.zoom_to_wall(GameState.map.last_wall, ZOOM_TIME)


## 대화창, 고르기 창이 떠 있거나 성벽으로 가는 중이면 직접 조작하지 않는다.
func _is_busy() -> bool:
	return _dialogue.is_open() or _choice.visible or _going_to_wall or _encountering or _equipment.visible \
			or (_equip_tip != null and _equip_tip.visible)


func _process(delta: float) -> void:
	if GameState.pending_equip_tip and not _is_busy():
		_show_equip_tip()
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_refresh()
	if _going_to_wall:
		if _retreating:
			_check_dropoff()
		_update_auto_walk(delta)
		return
	if _held_key == KEY_NONE:
		return
	if not Input.is_key_pressed(_held_key) or _is_busy():
		_held_key = KEY_NONE
		return
	_hold_timer -= delta
	if _hold_timer <= 0.0:
		_hold_timer = HOLD_INTERVAL
		if not _step(KEY_DIRECTIONS[_held_key], false):
			_held_key = KEY_NONE


func _unhandled_input(event: InputEvent) -> void:
	if _is_busy():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_I:
		get_viewport().set_input_as_handled()
		open_equipment()
		return
	if key != null and key.pressed and not key.echo and KEY_DIRECTIONS.has(key.keycode):
		get_viewport().set_input_as_handled()
		_held_key = key.keycode
		_hold_timer = HOLD_DELAY
		_step(KEY_DIRECTIONS[key.keycode], true)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _press_active and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		# 마우스를 누른 채 끌면 끈 방향으로 맵을 본다 (일행은 그 자리에 있다).
		if _dragging or motion.position.distance_to(_press_position) > DRAG_THRESHOLD:
			_dragging = true
			_map_view.pan_view(-motion.relative)
			get_viewport().set_input_as_handled()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_press_active = true
		_dragging = false
		_press_position = button.position
		return
	# 뗄 때: 끌지 않았으면 클릭이다. 상하좌우 옆 칸을 누르면 그 칸으로 간다.
	var was_drag: bool = _dragging
	_press_active = false
	_dragging = false
	if was_drag:
		get_viewport().set_input_as_handled()
		return
	var world: Vector2 = _viewport.get_canvas_transform().affine_inverse() * button.position
	var offset: Vector2i = _map_view.cell_at(world) - GameState.run.explore_cell
	if absi(offset.x) + absi(offset.y) == 1:
		get_viewport().set_input_as_handled()
		_step(offset, true)


## 한 칸 움직이거나 이벤트를 일으킨다. fresh가 false(키를 누르고 있어 연속 이동 중)이면
## 이벤트 칸 앞에서 멈춘다 (안개 속에서는 멈추지 않는다). 움직였으면 true.
func _step(direction: Vector2i, fresh: bool) -> bool:
	if _encountering:
		return false
	var entity: ExploreEntity = GameState.entity_toward(direction)
	if entity != null:
		if fresh:
			_start_event(entity)
		return false
	var next: Vector2i = GameState.run.explore_cell + direction
	if GameState.map.terrain_at(next) == ExploreMapData.Terrain.CAVE and GameState.is_revealed(next) and not _going_to_wall:
		# 동굴 입구: 밖에서는 던전에 들어가고, 던전 안에서는 (입구 칸) 나간다.
		if fresh:
			_held_key = KEY_NONE
			if GameState.in_dungeon():
				GameState.pending_notice = "동굴에서 나왔습니다"
				GameState.leave_dungeon()
			else:
				GameState.enter_dungeon(next)
		return false
	if GameState.map.is_blocked(next) and GameState.is_revealed(next):
		# 지나갈 수 없는 곳: 그 칸으로 가지 않고 알린다.
		if fresh:
			_show_notice(GameState.map.blocked_notice(next))
		return false
	var from: Vector2i = GameState.run.explore_cell
	var moved: bool = GameState.move_explore(direction)
	if moved:
		_map_view.walk_to_current(direction)
		_map_view.recenter_view()
		_pick_up_here()
		var encounter: int = GameState.encounter_at(GameState.run.explore_cell)
		if encounter >= 0:
			_start_encounter(encounter, from)
			return true
	_refresh()
	_check_warning()
	return moved


## 영웅·NPC: 대화를 시도한다. 근원지: 동상을 부술 수 있을 때(첫 디펜스를 마친 뒤)만 대화하고, 아니면 이름만 알린다.
func _start_event(entity: ExploreEntity) -> void:
	_held_key = KEY_NONE
	_event_entity = entity
	if entity.kind == ExploreEntity.Kind.SOURCE and entity.guard_battle != null:
		# 전투로 없애는 근원지: 지키는 몬스터가 나타난다.
		_event_entity = null
		_start_source_battle(entity)
		return
	if entity.kind == ExploreEntity.Kind.SOURCE and not GameState.can_destroy_source(entity):
		_event_entity = null
		_show_notice(entity.get_display_name())
		return
	if entity.dialogue != "":
		_dialogue.open(entity.dialogue)
	else:
		_on_dialogue_finished()


## 요청을 받은 탐색에서 안개 걷기 횟수를 다 쓰면: 몬스터가 몰려오는 기운을 느낀다는 대화를 한 번 하고,
## 대화가 끝나면 저절로 그 요청(성벽으로 돌아가)을 한다.
func _check_warning() -> void:
	var run: RunData = GameState.run
	var quest: QuestData = run.quest
	if quest == null or quest.warning_dialogue == "" or run.warned or run.fog_clears > 0 or _is_busy() or GameState.in_dungeon():
		return
	run.warned = true
	_warning_talk = true
	_held_key = KEY_NONE
	_dialogue.open(quest.warning_dialogue)


## 대화가 끝난 뒤: 합류하는 영웅이면 일행에 들어오고 맵에서 사라진다.
## 요청(퀘스트)을 받았으면 바로 할지, 좀 더 돌아볼지 묻는다.
func _on_dialogue_finished() -> void:
	if _arrival_talk:
		_arrival_talk = false
		_start_stage_defense()
		return
	if _warning_talk:
		_warning_talk = false
		_start_quest()
		return
	var entity: ExploreEntity = _event_entity
	_event_entity = null
	if entity != null and entity.kind == ExploreEntity.Kind.SOURCE:
		# 근원지의 동상을 부쉈다: 근원이 사라진다. 요청이 있으면 바로 할지, 이어서 탐색할지 묻는다.
		GameState.destroy_source(entity)
		_show_notice("%s가 사라졌습니다" % entity.get_display_name())
		_show_quest_choice(GameState.run.quest)
		return
	if entity != null and GameState.finish_entity_event(entity):
		var hero_name: String = entity.get_display_name()
		_show_notice("%s%s 일행에 합류했습니다" % [hero_name, "이" if _has_final_consonant(hero_name) else "가"])
	if entity != null and entity.quest != null:
		_show_quest_choice(entity.quest)
	_refresh()


## 요청을 바로 할지, 좀 더 돌아볼지 고르기 창.
func _show_quest_choice(quest: QuestData) -> void:
	if quest == null or quest.prompt == "":
		_refresh()
		return
	_choice_prompt.text = quest.prompt
	_choice_go.text = quest.go_now_label
	_choice_stay.text = quest.stay_label
	_choice.show()
	_refresh()


func _on_action_pressed() -> void:
	if _is_busy():
		return
	if GameState.in_dungeon() and GameState.run.quest != null:
		# 요청(성벽으로 가)은 원래 맵에서 한다: 먼저 동굴에서 나간다.
		GameState.pending_notice = "동굴에서 나왔습니다"
		GameState.leave_dungeon()
	elif GameState.run.quest != null:
		_start_quest()
	else:
		GameState.start_defense()


## 받은 요청을 한다. 지금은 "성벽으로 가"뿐이다: 성채까지 걸어가 사다리로 성벽에 오르고 디펜스로 넘어간다.
func _start_quest() -> void:
	var quest: QuestData = GameState.run.quest
	if quest == null or quest.kind != QuestData.Kind.GO_TO_WALL:
		return
	_held_key = KEY_NONE
	_going_to_wall = true
	_auto_path = GameState.path_to_first_wall()
	_map_view.recenter_view()
	_map_view.show_steps = false
	_auto_timer = 0.0
	_refresh()
	if _auto_path.is_empty():
		# 이미 성채(왼쪽 사다리 아래)에 있다: 바로 사다리를 오른다.
		_climb_first_wall()


func _update_auto_walk(delta: float) -> void:
	if _auto_path.is_empty() or _dialogue.is_open():
		return
	_auto_timer -= delta
	if _auto_timer > 0.0:
		return
	_auto_timer = AUTO_STEP_TIME
	var from: Vector2i = GameState.run.explore_cell
	GameState.walk_step(_auto_path.pop_front())
	_map_view.walk_to_current(GameState.run.explore_cell - from, AUTO_STEP_TIME)
	_refresh()
	if not _retreating:
		var travel_quest: QuestData = GameState.run.quest
		if GameState.run.explore_cell == GameState.map.travel_stop and travel_quest != null \
				and travel_quest.travel_discovery_dialogue != "" and not GameState.run.saw_travel_discovery:
			# 성벽으로 가는 길에 근원지 옆에서 멈춰 대화한다 (처음 근원지를 발견). 대화가 끝나면 다시 걷는다.
			GameState.run.saw_travel_discovery = true
			_auto_timer = RETREAT_STOP_TIME
			get_tree().create_timer(AUTO_STEP_TIME * 2.0).timeout.connect(
					func() -> void: _dialogue.open(travel_quest.travel_discovery_dialogue))
			return
	if _retreating:
		var quest: QuestData = GameState.run.defense_quest
		if GameState.run.explore_cell == GameState.map.retreat_stop and quest != null and quest.discovery_dialogue != "":
			# 근원지 옆에서 멈춰 대화한다. 대화가 끝나면 다시 걷는다 (대화 중에는 걷지 않는다).
			_auto_timer = RETREAT_STOP_TIME
			get_tree().create_timer(AUTO_STEP_TIME * 2.0).timeout.connect(
					func() -> void: _dialogue.open(quest.discovery_dialogue))
		elif _auto_path.is_empty():
			get_tree().create_timer(AUTO_STEP_TIME).timeout.connect(
					func() -> void: _map_view.climb_last_wall(CLIMB_TIME))
		return
	if _auto_path.is_empty():
		_climb_first_wall()


## 첫 성채 도착: 사다리를 타고 성벽에 오른 뒤 디펜스 화면 크기로 줄어든다.
## 줄어드는 동안 탐색 화면의 위아래 띠를 치워 디펜스 화면과 같은 모습이 되게 한다.
func _climb_first_wall() -> void:
	_top.hide()
	_bottom.hide()
	get_tree().create_timer(AUTO_STEP_TIME).timeout.connect(
			func() -> void: _map_view.climb_and_zoom_in(CLIMB_TIME, ZOOM_TIME))


func _refresh() -> void:
	var run: RunData = GameState.run
	_round.text = "첫 탐색 (튜토리얼)" if run.round == 0 else "판 %d 탐색" % run.round
	_clears.text = "남은 안개 걷기 %d회" % run.fog_clears
	if GameState.in_dungeon():
		_round.text = GameState.map.region_names[0]
		_clears.text = "동굴 안 (안개 걷기를 쓰지 않음, 남은 %d회)" % run.fog_clears
	# 탐색 전투에서 다친 영웅은 이름 뒤에 남은 체력 비율이 붙는다 (디펜스가 시작되면 회복).
	_party.text = "일행: " + ", ".join(run.party.map(func(hero: HeroData) -> String:
		var rate: float = GameState.get_hero_hp_rate(hero)
		return hero.display_name if rate >= 1.0 else "%s(체력 %d%%)" % [hero.display_name, ceili(rate * 100.0)]))
	_equipment_button.visible = not _going_to_wall
	# 오른쪽 아래 버튼: 받은 요청의 동작. 요청이 없으면 "디펜스로" (튜토리얼에서는 요청을 받기 전까지 없다).
	if _going_to_wall:
		# 저절로 걷는 동안(성벽으로 가는 중, 후퇴 중)에는 버튼을 숨긴다.
		_action.hide()
	elif run.quest != null:
		_action.text = "동굴에서 나가기" if GameState.in_dungeon() else run.quest.action_label
		_action.show()
	elif run.round > 0:
		_action.text = "디펜스로"
		_action.show()
	else:
		_action.hide()
	if _retreating:
		_hint.text = "최후의 성벽으로 후퇴하는 중..."
	elif _notice_left > 0.0:
		_hint.text = _notice
	elif _going_to_wall:
		_hint.text = "성벽으로 가는 중..."
	elif GameState.in_dungeon():
		_hint.text = "동굴 안은 걸으면 밝혀집니다. 아래 동굴 입구 칸으로 가면 나갑니다"
	elif run.fog_clears > 0:
		_hint.text = "방향키·WASD(누르고 있으면 연속) 또는 옆 칸 클릭으로 이동, 마우스로 끌어 둘러보기. 노란 테두리 칸은 안개 걷기 1회"
	else:
		_hint.text = "안개 걷기를 다 썼습니다. 밝혀진 곳은 계속 돌아다닐 수 있습니다"


## 한글 이름의 마지막 글자에 받침이 있는지 (이/가 고르기용).
func _has_final_consonant(text: String) -> bool:
	if text.is_empty():
		return false
	var code: int = text.unicode_at(text.length() - 1)
	if code < 0xAC00 or code > 0xD7A3:
		return false
	return (code - 0xAC00) % 28 != 0


## 오른쪽 아래 안내 글 자리에 잠깐 알림을 보인다.
func _show_notice(text: String) -> void:
	_notice = text
	_notice_left = NOTICE_TIME
	_refresh()


## 후퇴 중: 함께 가던 영웅(루이, 클레어, 찰스 순서)이 사라지는 칸(구멍, 몬스터, 다른 영웅이 있는 칸)에
## 들어서면 그 영웅이 그 자리에서 흐려지며 사라진다.
func _check_dropoff() -> void:
	var run: RunData = GameState.run
	var dropoffs: Array[Vector2i] = GameState.map.retreat_dropoffs
	if run.retreat_companions.is_empty():
		return
	var dropped: int = GameState.map.retreat_dropoffs.size() - run.retreat_companions.size()
	if dropped < 0 or dropped >= dropoffs.size():
		return
	var index: int = run.party.size()
	if _map_view.walker_cell(index) == dropoffs[dropped]:
		_map_view.drop_walker(index)
		run.retreat_companions.pop_front()


## 숨은 몬스터와 마주쳤다: 화면이 붉게 번쩍이고 알림이 뜬 뒤 탐색 전투로 넘어간다.
## from은 들어오기 직전 칸 (지면 여기로 돌아온다).
func _start_encounter(encounter: int, from: Vector2i) -> void:
	_flash_into_battle("몬스터가 나타났다!", GameState.start_battle.bind(encounter, from))


## 전투로 없애는 근원지에 다가갔다: 지키는 몬스터가 나타나 탐색 전투로 넘어간다.
func _start_source_battle(entity: ExploreEntity) -> void:
	var source_name: String = entity.get_display_name()
	var particle: String = "을" if _has_final_consonant(source_name) else "를"
	_flash_into_battle("%s%s 지키는 몬스터가 나타났다!" % [source_name, particle], GameState.start_source_battle.bind(entity))


func _flash_into_battle(notice: String, go: Callable) -> void:
	_encountering = true
	_held_key = KEY_NONE
	_refresh()
	_show_notice(notice)
	var flash: ColorRect = ColorRect.new()
	flash.color = Color(0.85, 0.1, 0.1, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flash)
	var tween: Tween = create_tween()
	tween.tween_property(flash, "color:a", 0.45, ENCOUNTER_TIME * 0.2)
	tween.tween_property(flash, "color:a", 0.1, ENCOUNTER_TIME * 0.3)
	tween.tween_property(flash, "color:a", 0.6, ENCOUNTER_TIME * 0.5)
	tween.tween_callback(go)


## 장비 화면: 아래 띠의 "장비" 버튼이나 I 키로 연다 (탐색 중, 다른 창이 없을 때).
func _build_equipment() -> void:
	_equipment = EquipmentScreen.new()
	add_child(_equipment)
	_equipment.closed.connect(_refresh)
	_equipment_button = Button.new()
	_equipment_button.text = "장비 (I)"
	_equipment_button.focus_mode = Control.FOCUS_NONE
	_bottom.get_node("Items").add_child(_equipment_button)
	_bottom.get_node("Items").move_child(_equipment_button, _action.get_index())
	_equipment_button.pressed.connect(open_equipment)


func open_equipment() -> void:
	if _is_busy():
		return
	_held_key = KEY_NONE
	_equipment.open()


## 지금 칸에 떨어진 아이템(디펜스에서 몬스터가 떨어뜨린 것)을 줍는다.
func _pick_up_here() -> void:
	var names: Array[String] = GameState.pick_up_items(GameState.run.explore_cell)
	if not names.is_empty():
		_show_notice("획득: " + ", ".join(names))


## 프롤로그 장착 안내: 처음 아이템을 얻으면 한 번만, 장비 화면 여는 법(I 키)을 알려 준다.
func _show_equip_tip() -> void:
	GameState.pending_equip_tip = false
	GameState.persistent.saw_equip_tip = true
	_held_key = KEY_NONE
	if _equip_tip == null:
		_equip_tip = PanelContainer.new()
		_equip_tip.add_theme_stylebox_override("panel", _choice.get_theme_stylebox("panel"))
		var rows: VBoxContainer = VBoxContainer.new()
		rows.add_theme_constant_override("separation", 8)
		_equip_tip.add_child(rows)
		var title: Label = Label.new()
		title.text = "아이템을 얻었습니다!"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		rows.add_child(title)
		var body: Label = Label.new()
		body.text = "얻은 아이템은 가방에 들어갑니다.\nI 키나 아래의 \"장비 (I)\" 버튼으로 장비 화면을 열고,\n영웅을 고른 뒤 칸을 눌러 아이템을 끼울 수 있습니다."
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_theme_font_size_override("font_size", 9)
		rows.add_child(body)
		var buttons: HBoxContainer = HBoxContainer.new()
		buttons.alignment = BoxContainer.ALIGNMENT_CENTER
		buttons.add_theme_constant_override("separation", 12)
		rows.add_child(buttons)
		var open: Button = Button.new()
		open.text = "장비 열기 (I)"
		open.focus_mode = Control.FOCUS_NONE
		open.pressed.connect(func() -> void:
			_equip_tip.hide()
			open_equipment())
		buttons.add_child(open)
		var later: Button = Button.new()
		later.text = "확인"
		later.focus_mode = Control.FOCUS_NONE
		later.pressed.connect(func() -> void:
			_equip_tip.hide()
			_refresh())
		buttons.add_child(later)
		add_child(_equip_tip)
		move_child(_equip_tip, _equipment.get_index())
	_equip_tip.show()
	_equip_tip.reset_size()
	_equip_tip.position = (Vector2(640, 360) - _equip_tip.size) * 0.5


## 안내 창이 떠 있을 때 I 키: 창을 닫고 장비 화면을 연다. Esc나 Enter: 닫는다.
func _unhandled_key_input(event: InputEvent) -> void:
	if _equip_tip == null or not _equip_tip.visible:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_I:
		_equip_tip.hide()
		get_viewport().set_input_as_handled()
		open_equipment()
	elif key.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		_equip_tip.hide()
		get_viewport().set_input_as_handled()
		_refresh()
