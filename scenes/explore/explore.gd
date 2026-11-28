extends Control
## 탐색 화면: 바둑판 맵을 상하좌우로 한 칸씩 돌아다닌다.
## 새 칸이 밝혀지는 이동에만 안개 걷기 횟수를 쓴다. 밝혀진 곳 안에서는 계속 돌아다닐 수 있다.
## "디펜스로"를 누르면 언제든 탐색을 끝낸다.

const KEY_DIRECTIONS: Dictionary = {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP,
	KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT,
	KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}

@onready var _map_view: ExploreMap = $MapView/MapViewport/ExploreMap
@onready var _viewport: SubViewport = $MapView/MapViewport
@onready var _round: Label = $Top/Items/Round
@onready var _clears: Label = $Top/Items/Clears
@onready var _hint: Label = $Bottom/Items/Hint
@onready var _to_defense: Button = $Bottom/Items/ToDefense


func _ready() -> void:
	_map_view.setup(GameState.map)
	_to_defense.pressed.connect(GameState.start_defense)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and KEY_DIRECTIONS.has(key.keycode):
		_try_move(KEY_DIRECTIONS[key.keycode])
		get_viewport().set_input_as_handled()
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		# 상하좌우 옆 칸을 누르면 그 칸으로 간다.
		var world: Vector2 = _viewport.get_canvas_transform().affine_inverse() * button.position
		var offset: Vector2i = _map_view.cell_at(world) - GameState.run.explore_cell
		if absi(offset.x) + absi(offset.y) == 1:
			_try_move(offset)
			get_viewport().set_input_as_handled()


func _try_move(direction: Vector2i) -> void:
	if GameState.move_explore(direction):
		_map_view.walk_to_current()
	_refresh()


func _refresh() -> void:
	var run: RunData = GameState.run
	_round.text = "첫 탐색 (튜토리얼)" if run.round == 0 else "판 %d 탐색" % run.round
	_clears.text = "남은 안개 걷기 %d회" % run.fog_clears
	if run.fog_clears > 0:
		_hint.text = "방향키·WASD 또는 옆 칸 클릭으로 이동. 노란 테두리 칸은 안개 걷기 1회를 씁니다"
	else:
		_hint.text = "안개 걷기를 다 썼습니다. 밝혀진 곳은 계속 돌아다닐 수 있습니다"
