class_name MapEditor
extends Control
## 맵 에디터 (사용자 요청, 1차): 탐색 맵(data/explore/prologue_map.tres)을 게임과 같은 그림으로 보면서
## 지형을 칠하고 맵 물건(영웅·NPC, 근원지, 팻말, 놓인 아이템, 숨은 무리, 후퇴 길 점과 표시 칸)을 옮겨 저장한다.
## 실행: godot --path . res://scenes/tools/map_editor.tscn
## 조작: 왼쪽 클릭 = 칠하기 / 옮기기, 오른쪽·가운데 끌기 또는 방향키·WASD = 맵 둘러보기, 휠 = 확대·축소,
## Ctrl+Z = 되돌리기, Ctrl+S = 저장, P = 지형 칠하기, M = 물건 옮기기.
## 저장하면 지형 그림(PNG)을 다시 쓰고, 맵 .tres에서는 옮긴 물건의 칸 줄만 고쳐 쓴다 (다른 줄은 그대로).
## 저장한 뒤 길이 막히지 않았는지 검사해 알려 준다.

const MAP_PATH: String = "res://data/explore/prologue_map.tres"
## 2%면 맵 세로 450칸이 화면에 다 들어온다 (아래 상태 줄에 가리지 않고).
const ZOOMS: Array[float] = [0.02, 0.025, 0.04, 0.06, 0.1, 0.15, 0.2, 0.35, 0.5, 0.75, 1.0, 1.5, 2.0]
## 이보다 작게 줄이면 맵 그림 대신 지형 색 지도(지형 그림의 점 하나 = 한 칸)로 그린다 (칸이 너무 많아 맵 그림이 느려서).
const OVERVIEW_BELOW: float = 0.5
## 아주 작게 줄였을 때 맵 물건을 집을 수 있는 거리 (640x360 기준 px).
const PICK_RADIUS: float = 4.0
const BRUSH_SIZES: Array[int] = [1, 3, 5, 9]
const PAN_SPEED: float = 700.0
const PANEL_WIDTH: float = 140.0
const TERRAIN_NAMES: Dictionary = {
	ExploreMapData.Terrain.GROUND: "땅",
	ExploreMapData.Terrain.FOREST: "나무",
	ExploreMapData.Terrain.LAKE: "호수",
	ExploreMapData.Terrain.ROCK: "바위",
	ExploreMapData.Terrain.CAVE: "동굴 입구",
	ExploreMapData.Terrain.ROAD: "흙길",
	ExploreMapData.Terrain.PAVED: "돌길",
	ExploreMapData.Terrain.RUIN: "무너진 건물",
	ExploreMapData.Terrain.WALL_RUIN: "무너진 성벽",
	ExploreMapData.Terrain.SCORCHED: "불탄 땅",
	ExploreMapData.Terrain.DEBRIS: "부서진 무기",
	ExploreMapData.Terrain.SAND: "모래",
	ExploreMapData.Terrain.DUNE: "모래 언덕",
	ExploreMapData.Terrain.RED_RIVER: "붉은 강",
	ExploreMapData.Terrain.BRIDGE: "다리",
	ExploreMapData.Terrain.MAGIC: "마법 건물",
}

enum Mode { PAINT, MOVE }

var map: ExploreMapData
var show_blocked: bool = false
var show_regions: bool = true
var show_grid: bool = false
var show_marks: bool = true

var _view: ExploreMap
var _camera: Camera2D
var _mode: Mode = Mode.PAINT
var _terrain: int = ExploreMapData.Terrain.GROUND
var _brush: int = 1
var _zoom_index: int = 10
## 되돌리기 목록: {"terrain": {칸 번호: 전 지형}} 또는 {"handle": 물건, "old": 전 값}.
var _undo: Array[Dictionary] = []
var _stroke: Dictionary = {}
var _painting: bool = false
var _last_paint_cell: Vector2i = Vector2i(-1, -1)
var _panning: bool = false
var _pan_last: Vector2 = Vector2.ZERO
var _drag: Dictionary = {}
var _drag_old: Variant = null
var _drag_grab: Vector2i = Vector2i.ZERO
var _selected: Dictionary = {}
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _dirty: bool = false

## 지형 색 지도와 막힌 칸 지도 (한 칸 = 1점). 칠하면 그 칸만 고치고 다음 프레임에 그림을 바꾼다.
var _overview: Sprite2D
var _overview_image: Image
var _blocked_image: Image
var _overview_texture: ImageTexture
var _blocked_texture: ImageTexture
var _overview_dirty: bool = false
## 지역 경계선 (지형과 상관없어 처음에 한 번 만든다).
var region_lines: PackedVector2Array = PackedVector2Array()

var _status: Label
var _report_panel: PanelContainer
var _report: Label
var _mode_buttons: Array[Button] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	map = load(MAP_PATH)
	_build_view()
	_build_ui()
	_set_mode(Mode.PAINT)
	_update_status()


func _build_view() -> void:
	var container: SubViewportContainer = SubViewportContainer.new()
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.size = Vector2(640, 360)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	viewport.handle_input_locally = false
	viewport.snap_2d_transforms_to_pixel = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	_view = ExploreMap.new()
	_view.editor_mode = true
	_camera = Camera2D.new()
	_camera.name = "Camera"
	_view.add_child(_camera)
	viewport.add_child(_view)
	_view.setup(map)
	_build_overview(viewport)
	# 에디터는 맵 끝 너머까지 둘러볼 수 있게 카메라 한계를 없앤다 (아주 작게 줄이면 화면이 맵보다 넓다).
	_camera.limit_left = -1000000
	_camera.limit_top = -1000000
	_camera.limit_right = 1000000
	_camera.limit_bottom = 1000000
	_camera.position = map.cell_center(map.first_wall)
	var overlay: MapEditorOverlay = MapEditorOverlay.new()
	overlay.editor = self
	viewport.add_child(overlay)


## 아주 작은 축소 단계에서 쓰는 지형 색 지도, 겹쳐 보기의 막힌 칸 지도, 지역 경계선을 만든다.
func _build_overview(viewport: SubViewport) -> void:
	_overview_image = map.terrain_to_image()
	_blocked_image = Image.create(map.width, map.height, false, Image.FORMAT_RGBA8)
	for y: int in map.height:
		for x: int in map.width:
			if map.is_blocked(Vector2i(x, y)):
				_blocked_image.set_pixel(x, y, Color.WHITE)
	_overview_texture = ImageTexture.create_from_image(_overview_image)
	_blocked_texture = ImageTexture.create_from_image(_blocked_image)
	_overview = Sprite2D.new()
	_overview.centered = false
	_overview.texture = _overview_texture
	_overview.scale = Vector2.ONE * map.cell_size
	_overview.visible = false
	viewport.add_child(_overview)
	var size: float = map.cell_size
	for x: int in map.width:
		for y: int in map.height - 1:
			if map.region_at(Vector2i(x, y)) != map.region_at(Vector2i(x, y + 1)):
				region_lines.append(Vector2(x, y + 1) * size)
				region_lines.append(Vector2(x + 1, y + 1) * size)


## 맵 그림 대신 지형 색 지도로 그리는 중인지.
func overview() -> bool:
	return zoom() < OVERVIEW_BELOW


## 막힌 칸 지도 (흰 점 = 막힌 칸, 겹쳐 보기가 색을 입혀 그린다).
func blocked_texture() -> Texture2D:
	return _blocked_texture


## 칸의 지형이 바뀌었을 때 지도 두 장의 그 점을 고친다.
func _terrain_changed(cell: Vector2i) -> void:
	_overview_image.set_pixelv(cell, ExploreMapData.TERRAIN_COLORS[map.terrain_at(cell)])
	_blocked_image.set_pixelv(cell, Color.WHITE if map.is_blocked(cell) else Color.TRANSPARENT)
	_overview_dirty = true


func _build_ui() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(PANEL_WIDTH, 346)
	add_child(panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	scroll.add_child(box)
	box.add_child(_label("맵 에디터"))
	var modes: HBoxContainer = HBoxContainer.new()
	box.add_child(modes)
	for entry: Array in [[Mode.PAINT, "칠하기 (P)"], [Mode.MOVE, "옮기기 (M)"]]:
		var button: Button = _button(String(entry[1]))
		button.toggle_mode = true
		var mode: Mode = entry[0]
		button.pressed.connect(func() -> void: _set_mode(mode))
		modes.add_child(button)
		_mode_buttons.append(button)
	box.add_child(_label("지형"))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 1)
	box.add_child(grid)
	var terrain_group: ButtonGroup = ButtonGroup.new()
	for terrain: int in TERRAIN_NAMES:
		var button: Button = _button(String(TERRAIN_NAMES[terrain]))
		button.toggle_mode = true
		button.button_group = terrain_group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = _swatch(ExploreMapData.TERRAIN_COLORS[terrain])
		button.button_pressed = terrain == _terrain
		button.pressed.connect(func() -> void:
			_terrain = terrain
			_set_mode(Mode.PAINT))
		grid.add_child(button)
	box.add_child(_label("붓 크기"))
	var brushes: HBoxContainer = HBoxContainer.new()
	box.add_child(brushes)
	var brush_group: ButtonGroup = ButtonGroup.new()
	for size: int in BRUSH_SIZES:
		var button: Button = _button(str(size))
		button.toggle_mode = true
		button.button_group = brush_group
		button.button_pressed = size == _brush
		button.pressed.connect(func() -> void: _brush = size)
		brushes.add_child(button)
	box.add_child(_label("겹쳐 보기"))
	var checks: GridContainer = GridContainer.new()
	checks.columns = 2
	checks.add_theme_constant_override("h_separation", 2)
	checks.add_theme_constant_override("v_separation", 1)
	box.add_child(checks)
	for entry: Array in [["막힌 칸", "show_blocked"], ["지역 경계", "show_regions"], ["칸 격자", "show_grid"], ["물건·길", "show_marks"]]:
		var check: Button = _button(String(entry[0]))
		check.toggle_mode = true
		var prop: String = entry[1]
		check.button_pressed = bool(get(prop))
		check.toggled.connect(func(on: bool) -> void: set(prop, on))
		checks.add_child(check)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 2)
	box.add_child(actions)
	var undo: Button = _button("되돌리기")
	undo.tooltip_text = "Ctrl+Z"
	undo.pressed.connect(_undo_last)
	actions.add_child(undo)
	var save: Button = _button("저장")
	save.tooltip_text = "Ctrl+S"
	save.pressed.connect(_save)
	actions.add_child(save)
	box.add_child(_label("휠: 확대 (50% 아래는 색 지도)\n오른쪽 끌기: 이동
WASD: 이동  Esc: 고르기 취소"))
	# 아래 상태 줄: 가리킨 칸, 지형, 지역, 물건
	var bar: PanelContainer = PanelContainer.new()
	bar.position = Vector2(0, 346)
	bar.size = Vector2(640, 14)
	add_child(bar)
	_status = _label("")
	bar.add_child(_status)
	# 저장 뒤 검사 결과
	_report_panel = PanelContainer.new()
	_report_panel.position = Vector2(PANEL_WIDTH + 8, 8)
	_report_panel.size = Vector2(640 - PANEL_WIDTH - 16, 10)
	_report_panel.visible = false
	add_child(_report_panel)
	var report_box: VBoxContainer = VBoxContainer.new()
	_report_panel.add_child(report_box)
	_report = _label("")
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.custom_minimum_size = Vector2(640 - PANEL_WIDTH - 40, 0)
	report_box.add_child(_report)
	var close: Button = _button("닫기")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(func() -> void: _report_panel.visible = false)
	report_box.add_child(close)


func _label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 9)
	return label


func _button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 9)
	button.add_theme_constant_override("h_separation", 3)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 판에 다 들어가게 안쪽 여백을 줄인다.
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var style: StyleBox = get_theme_stylebox(state, "Button")
		if style != null:
			style = style.duplicate()
			style.content_margin_left = 3.0
			style.content_margin_right = 3.0
			style.content_margin_top = 1.0
			style.content_margin_bottom = 1.0
			button.add_theme_stylebox_override(state, style)
	return button


func _swatch(color: Color) -> Texture2D:
	var image: Image = Image.create(7, 7, false, Image.FORMAT_RGBA8)
	image.fill(Color.BLACK)
	image.fill_rect(Rect2i(1, 1, 5, 5), color)
	return ImageTexture.create_from_image(image)


func _set_mode(mode: Mode) -> void:
	_mode = mode
	for i: int in _mode_buttons.size():
		_mode_buttons[i].set_pressed_no_signal(i == int(mode))
	_selected = {}


# ---------- 보기 ----------

func zoom() -> float:
	return ZOOMS[_zoom_index]


func _world_at(screen: Vector2) -> Vector2:
	return _camera.position + (screen - Vector2(320, 180)) / zoom()


func _cell_at_screen(screen: Vector2) -> Vector2i:
	var world: Vector2 = _world_at(screen)
	return Vector2i(floori(world.x / map.cell_size), floori(world.y / map.cell_size))


## 화면에 보이는 칸 범위 (겹쳐 보기가 이 안만 그린다).
func visible_cells() -> Rect2i:
	var half: Vector2 = Vector2(320, 180) / zoom()
	var center: Vector2 = _camera.position
	var first: Vector2i = Vector2i(floori((center.x - half.x) / map.cell_size), floori((center.y - half.y) / map.cell_size))
	var last: Vector2i = Vector2i(ceili((center.x + half.x) / map.cell_size), ceili((center.y + half.y) / map.cell_size))
	first = first.clamp(Vector2i.ZERO, Vector2i(map.width, map.height))
	last = last.clamp(Vector2i.ZERO, Vector2i(map.width, map.height))
	return Rect2i(first, last - first)


## 붓 자리(칠하기) 또는 가리킨 칸(옮기기).
func hover_rect() -> Rect2i:
	if not map.has_cell(_hover_cell) or get_local_mouse_position().x < PANEL_WIDTH:
		return Rect2i()
	if _mode == Mode.PAINT:
		var half: int = _brush / 2
		return Rect2i(_hover_cell - Vector2i(half, half), Vector2i(_brush, _brush))
	return Rect2i(_hover_cell, Vector2i.ONE)


func _process(delta: float) -> void:
	var move: Vector2 = Vector2.ZERO
	if not Input.is_key_pressed(KEY_CTRL):
		if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
			move.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
			move.x += 1.0
		if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
			move.y -= 1.0
		if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
			move.y += 1.0
	if move != Vector2.ZERO:
		_camera.position += move.normalized() * PAN_SPEED * delta / zoom()
	if _overview_dirty:
		_overview_dirty = false
		_overview_texture.update(_overview_image)
		_blocked_texture.update(_blocked_image)
	var cell: Vector2i = _cell_at_screen(get_local_mouse_position())
	if cell != _hover_cell:
		_hover_cell = cell
		_update_status()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		if key.ctrl_pressed and key.keycode == KEY_Z:
			_undo_last()
		elif key.ctrl_pressed and key.keycode == KEY_S:
			_save()
		elif key.keycode == KEY_P:
			_set_mode(Mode.PAINT)
		elif key.keycode == KEY_M:
			_set_mode(Mode.MOVE)
		elif key.keycode == KEY_ESCAPE:
			_selected = {}
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		var screen: Vector2 = get_local_mouse_position()
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			_set_zoom(_zoom_index + 1, screen)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			_set_zoom(_zoom_index - 1, screen)
		elif button.button_index == MOUSE_BUTTON_RIGHT or button.button_index == MOUSE_BUTTON_MIDDLE:
			_panning = button.pressed
			_pan_last = screen
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and screen.x >= PANEL_WIDTH:
				_press(_cell_at_screen(screen))
			elif not button.pressed:
				_release()
	elif event is InputEventMouseMotion:
		if _panning:
			# 640x360 기준 좌표로 끈 만큼 맵을 옮긴다.
			var now: Vector2 = get_local_mouse_position()
			_camera.position -= (now - _pan_last) / zoom()
			_pan_last = now
		var cell: Vector2i = _cell_at_screen(get_local_mouse_position())
		if _painting:
			_paint_line(_last_paint_cell, cell)
		elif not _drag.is_empty():
			_drag_to(cell)


func _set_zoom(index: int, screen: Vector2) -> void:
	var before: Vector2 = _world_at(screen)
	_zoom_index = clampi(index, 0, ZOOMS.size() - 1)
	_camera.zoom = Vector2.ONE * zoom()
	_overview.visible = overview()
	_view.visible = not overview()
	# 가리킨 곳이 그대로 있게 카메라를 옮긴다.
	_camera.position += before - _world_at(screen)


# ---------- 칠하기 ----------

func _press(cell: Vector2i) -> void:
	if _mode == Mode.PAINT:
		_painting = true
		_stroke = {}
		_last_paint_cell = cell
		_paint_at(cell)
		return
	var handle: Dictionary = _handle_at(cell)
	_selected = handle
	if handle.is_empty():
		return
	_drag = handle
	_drag_old = _handle_get(handle)
	var rect: Rect2i = handle_rect(handle)
	# 한 칸짜리 물건은 가리킨 칸으로 옮긴다 (멀리서 집었을 때 비켜나지 않게).
	_drag_grab = cell - rect.position if rect.size != Vector2i.ONE else Vector2i.ZERO


func _release() -> void:
	if _painting:
		_painting = false
		if not _stroke.is_empty():
			_undo.append({"terrain": _stroke})
			_dirty = true
		_stroke = {}
	if not _drag.is_empty():
		if _handle_get(_drag) != _drag_old:
			_undo.append({"handle": _drag, "old": _drag_old})
			_dirty = true
		_drag = {}
	_update_status()


func _paint_line(from: Vector2i, to: Vector2i) -> void:
	# 빠르게 끌어도 칸이 비지 않게 사이 칸을 모두 칠한다.
	var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	for i: int in range(1, steps + 1):
		_paint_at(Vector2i(Vector2(from).lerp(Vector2(to), float(i) / steps).round()))
	_last_paint_cell = to


func _paint_at(center: Vector2i) -> void:
	var half: int = _brush / 2
	for y: int in range(center.y - half, center.y - half + _brush):
		for x: int in range(center.x - half, center.x - half + _brush):
			var cell: Vector2i = Vector2i(x, y)
			if not map.has_cell(cell) or map.terrain_at(cell) == _terrain:
				continue
			var old: int = map.set_terrain(cell, _terrain)
			_terrain_changed(cell)
			var index: int = map.cell_index(cell)
			if not _stroke.has(index):
				_stroke[index] = old


func _undo_last() -> void:
	if _undo.is_empty():
		return
	var entry: Dictionary = _undo.pop_back()
	if entry.has("terrain"):
		var changes: Dictionary = entry["terrain"]
		for index: int in changes:
			var cell: Vector2i = Vector2i(index % map.width, index / map.width)
			map.set_terrain(cell, int(changes[index]))
			_terrain_changed(cell)
	else:
		_handle_set(entry["handle"], entry["old"])
	_dirty = true
	_update_status()


# ---------- 맵 물건 ----------

## 옮길 수 있는 맵 물건 목록. {"kind", "label", 그리고 물건마다 "ref"(Resource) 또는 "index"/"prop"}.
## 앞에 있는 것이 먼저 잡힌다 (숨은 무리 범위는 맨 뒤).
func handles() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	list.append({"kind": "tutorial_start", "prop": "tutorial_start", "label": "튜토리얼 시작 칸"})
	list.append({"kind": "travel_stop", "prop": "travel_stop", "label": "성벽으로 가는 길에 멈추는 칸 (근원지 발견)"})
	list.append({"kind": "retreat_stop", "prop": "retreat_stop", "label": "후퇴 길에 멈추는 칸 (근원지 발견)"})
	list.append({"kind": "first_wall_back", "prop": "first_wall_back", "label": "첫 성채 뒤쪽 사다리 아래 칸 (안뜰)"})
	for i: int in map.retreat_dropoffs.size():
		list.append({"kind": "dropoff", "index": i, "label": "후퇴 중 영웅이 사라지는 칸 %d" % (i + 1)})
	for i: int in map.placed_item_cells.size():
		var item: ItemData = map.placed_items[i] if i < map.placed_items.size() else null
		list.append({"kind": "item", "index": i, "label": "놓인 아이템: %s" % (item.display_name if item != null else "?")})
	for entity: ExploreEntity in map.entities:
		list.append({"kind": "entity", "ref": entity, "label": _entity_label(entity)})
	for i: int in map.retreat_waypoints.size():
		list.append({"kind": "waypoint", "index": i, "label": "후퇴 길 점 %d / %d" % [i + 1, map.retreat_waypoints.size()]})
	for encounter: ExploreEncounter in map.encounters:
		var battle: String = encounter.battle.resource_path.get_file().get_basename() if encounter.battle != null else "?"
		list.append({"kind": "encounter", "ref": encounter, "label": "숨은 무리: %s (%dx%d칸)" % [battle, encounter.area.size.x, encounter.area.size.y]})
	return list


func _entity_label(entity: ExploreEntity) -> String:
	match entity.kind:
		ExploreEntity.Kind.HERO:
			return "영웅: %s" % (entity.hero.display_name if entity.hero != null else "?")
		ExploreEntity.Kind.SOURCE:
			return "근원지: %s" % entity.npc_name
		ExploreEntity.Kind.SIGN:
			return "팻말: %s" % entity.dialogue.get_file()
	return "NPC: %s" % entity.npc_name


func _handle_at(cell: Vector2i) -> Dictionary:
	for handle: Dictionary in handles():
		if handle_rect(handle).has_point(cell):
			return handle
	# 칸이 작게 보일 때는 PICK_RADIUS 안의 가장 가까운 물건 (숨은 무리 범위 제외)
	var reach: float = PICK_RADIUS / (zoom() * map.cell_size)
	if reach < 1.0:
		return {}
	var best: Dictionary = {}
	var best_distance: float = reach
	for handle: Dictionary in handles():
		if handle["kind"] == "encounter":
			continue
		var distance: float = Vector2(handle_rect(handle).position).distance_to(Vector2(cell))
		if distance <= best_distance:
			best = handle
			best_distance = distance
	return best


func selected_handle() -> Dictionary:
	return _selected


func handle_rect(handle: Dictionary) -> Rect2i:
	var value: Variant = _handle_get(handle)
	if value is Rect2i:
		return value
	return Rect2i(value, Vector2i.ONE)


func _handle_get(handle: Dictionary) -> Variant:
	match String(handle["kind"]):
		"entity":
			return (handle["ref"] as ExploreEntity).cell
		"encounter":
			return (handle["ref"] as ExploreEncounter).area
		"waypoint":
			return map.retreat_waypoints[int(handle["index"])]
		"dropoff":
			return map.retreat_dropoffs[int(handle["index"])]
		"item":
			return map.placed_item_cells[int(handle["index"])]
	return map.get(String(handle["prop"]))


func _handle_set(handle: Dictionary, value: Variant) -> void:
	match String(handle["kind"]):
		"entity":
			(handle["ref"] as ExploreEntity).cell = value
		"encounter":
			(handle["ref"] as ExploreEncounter).area = value
		"waypoint":
			map.retreat_waypoints[int(handle["index"])] = value
		"dropoff":
			map.retreat_dropoffs[int(handle["index"])] = value
		"item":
			map.placed_item_cells[int(handle["index"])] = value
		_:
			map.set(String(handle["prop"]), value)


func _drag_to(cell: Vector2i) -> void:
	var target: Vector2i = cell - _drag_grab
	var old: Variant = _handle_get(_drag)
	if old is Rect2i:
		_handle_set(_drag, Rect2i(target, (old as Rect2i).size))
	else:
		_handle_set(_drag, target)
	_update_status()


# ---------- 상태 줄 ----------

func _update_status() -> void:
	if _status == null:
		return
	var parts: Array[String] = []
	if map.has_cell(_hover_cell):
		parts.append("칸 (%d, %d)" % [_hover_cell.x, _hover_cell.y])
		parts.append(String(TERRAIN_NAMES.get(map.terrain_at(_hover_cell), "?")))
		parts.append(map.region_name_at(_hover_cell))
		if map.is_blocked(_hover_cell):
			parts.append("막힘")
		var handle: Dictionary = _handle_at(_hover_cell)
		if not handle.is_empty():
			parts.append(String(handle["label"]))
	if not _selected.is_empty():
		parts.append("고른 것: " + String(_selected["label"]))
	parts.append("확대 %d%%" % roundi(zoom() * 100.0))
	if _dirty:
		parts.append("* 저장 안 함")
	_status.text = "  ·  ".join(parts)


# ---------- 저장 ----------

func _save() -> void:
	var problems: Array[String] = []
	var image: Image = map.terrain_to_image()
	var png_path: String = map.terrain_image.resource_path
	if image.save_png(ProjectSettings.globalize_path(png_path)) != OK:
		problems.append("지형 그림을 저장하지 못했습니다: " + png_path)
	var err: String = _save_map_text()
	if err != "":
		problems.append(err)
	if problems.is_empty():
		_dirty = false
	var lines: Array[String] = []
	lines.append("저장했습니다: %s, %s" % [png_path.get_file(), MAP_PATH.get_file()] if problems.is_empty() else "저장하지 못한 것이 있습니다")
	lines.append_array(problems)
	lines.append("")
	lines.append_array(MapEditorCheck.run(map))
	_report.text = "\n".join(lines)
	_report_panel.reset_size()
	_report_panel.visible = true
	_update_status()


## 맵 .tres에서 옮긴 물건의 칸 줄만 고쳐 쓴다 (ResourceSaver로 다시 쓰면 파일 전체가 바뀌어서).
## 문제가 있으면 그 내용을 돌려준다.
func _save_map_text() -> String:
	var original: String = FileAccess.get_file_as_string(MAP_PATH)
	var crlf: bool = original.contains("\r\n")  # 원래 줄 끝을 지킨다
	var text: String = original.replace("\r\n", "\n")
	if text.is_empty():
		return "맵 파일을 읽지 못했습니다: " + MAP_PATH
	for entity: ExploreEntity in map.entities:
		text = _set_sub_line(text, entity.resource_scene_unique_id, "cell", _v2i(entity.cell))
	for encounter: ExploreEncounter in map.encounters:
		var area: Rect2i = encounter.area
		text = _set_sub_line(text, encounter.resource_scene_unique_id, "area",
				"Rect2i(%d, %d, %d, %d)" % [area.position.x, area.position.y, area.size.x, area.size.y])
	for prop: String in ["tutorial_start", "travel_stop", "retreat_stop", "first_wall_back"]:
		text = _set_main_line(text, prop, _v2i(map.get(prop)))
	text = _set_main_line(text, "retreat_waypoints", _v2i_array(map.retreat_waypoints))
	text = _set_main_line(text, "retreat_dropoffs", _v2i_array(map.retreat_dropoffs))
	text = _set_main_line(text, "placed_item_cells", _v2i_array(map.placed_item_cells))
	var file: FileAccess = FileAccess.open(MAP_PATH, FileAccess.WRITE)
	if file == null:
		return "맵 파일을 쓰지 못했습니다: " + MAP_PATH
	file.store_string(text.replace("\n", "\r\n") if crlf else text)
	file.close()
	return ""


func _v2i(value: Vector2i) -> String:
	return "Vector2i(%d, %d)" % [value.x, value.y]


func _v2i_array(values: Array[Vector2i]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: Vector2i in values:
		parts.append(_v2i(value))
	return "Array[Vector2i]([%s])" % ", ".join(parts)


## [sub_resource ... id="<id>"] 안의 "<key> = ..." 줄을 바꾼다 (없으면 script 줄 다음에 넣는다).
func _set_sub_line(text: String, id: String, key: String, value: String) -> String:
	if id == "":
		push_warning("맵 에디터: 이름 없는 물건은 저장하지 못합니다")
		return text
	var start: int = text.find('[sub_resource type="Resource" id="%s"]' % id)
	if start < 0:
		return text
	var end: int = text.find("\n[", start + 1)
	if end < 0:
		end = text.length()
	return text.substr(0, start) + _set_line(text.substr(start, end - start), key, value) + text.substr(end)


## [resource] 부분의 "<key> = ..." 줄을 바꾼다 (없으면 끝에 넣는다).
func _set_main_line(text: String, key: String, value: String) -> String:
	var start: int = text.find("\n[resource]\n")
	if start < 0:
		return text
	return text.substr(0, start) + _set_line(text.substr(start), key, value)


func _set_line(block: String, key: String, value: String) -> String:
	var regex: RegEx = RegEx.create_from_string("(?m)^%s = .*$" % key)
	var found: RegExMatch = regex.search(block)
	if found != null:
		return block.substr(0, found.get_start()) + "%s = %s" % [key, value] + block.substr(found.get_end())
	var script_line: RegExMatch = RegEx.create_from_string("(?m)^script = .*$").search(block)
	if script_line != null:
		return block.substr(0, script_line.get_end()) + "\n%s = %s" % [key, value] + block.substr(script_line.get_end())
	return block.rstrip("\n") + "\n%s = %s\n" % [key, value]
