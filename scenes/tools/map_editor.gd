class_name MapEditor
extends Control
## 맵 에디터 (사용자 요청): 탐색 맵(data/explore/prologue_map.tres)을 게임과 같은 그림으로 보면서 고쳐 저장한다.
## 1차: 지형 칠하기, 맵 물건 옮기기, 겹쳐 보기, 저장 뒤 길 검사.
## 2차: 칠하기 도구(붓, 채우기, 사각형, 지형 집기), 다시 하기, 물건 놓기·지우기, 물건 속성 바꾸기(오른쪽 판).
## 3차: 물건 목록과 찾기(L), 대화 파일 편집, 성채 자리 옮기기, 여기서 시험 실행(T: 저장하고 가리킨 칸에서 게임을 띄운다).
## 실행: godot --path . res://scenes/tools/map_editor.tscn
## 조작: 왼쪽 클릭 = 칠하기 / 옮기기 / 놓기, 오른쪽·가운데 끌기 또는 방향키·WASD = 둘러보기, 휠 = 확대·축소,
## Ctrl+Z = 되돌리기, Ctrl+Y·Ctrl+Shift+Z = 다시 하기, Ctrl+S = 저장, P·M·N = 모드, B·F·R·I = 칠하기 도구,
## Alt+클릭 = 그 칸의 지형 집기, Del = 고른 물건 지우기, Esc = 고르기 취소.
## 저장하면 지형 그림(PNG)을 다시 쓰고, 맵 .tres는 바뀐 곳만 고쳐 쓴다 (MapEditorSaver). 저장한 뒤 길을 검사해 알려 준다.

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
	ExploreMapData.Terrain.TRAIL: "샛길",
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
## 놓기 모드에서 놓을 수 있는 것: [이름, 보이는 글].
const ADD_KINDS: Array = [
	["sign", "팻말"], ["npc", "NPC"], ["source", "근원지"], ["hero", "영웅"],
	["encounter", "숨은 무리"], ["item", "놓인 아이템"], ["waypoint", "후퇴 길 점"],
]
## 새 숨은 무리의 크기와 전투 ([임시] 기본값. 오른쪽 판에서 바꾼다).
const NEW_ENCOUNTER_SIZE: Vector2i = Vector2i(6, 4)
const NEW_ENCOUNTER_BATTLE: String = "res://data/battle/explore_slime_pack.tres"
## 오른쪽 판이 고를 데이터 파일이 있는 곳.
const RESOURCE_DIRS: Dictionary = {
	"hero": "res://data/heroes", "quest": "res://data/quests", "battle": "res://data/battle",
	"monster": "res://data/monsters", "item": "res://data/items", "dialogue": "res://data/dialogue",
}

enum Mode { PAINT, MOVE, ADD }
enum Tool { BRUSH, FILL, RECT, PICK }

var map: ExploreMapData
var show_blocked: bool = false
var show_regions: bool = true
var show_grid: bool = false
var show_marks: bool = true
var add_kind: String = "sign"

var _view: ExploreMap
var _camera: Camera2D
var _mode: Mode = Mode.PAINT
var _tool: Tool = Tool.BRUSH
var _terrain: int = ExploreMapData.Terrain.GROUND
var _brush: int = 1
var _zoom_index: int = 10
## 되돌리기·다시 하기 목록. 한 줄은 셋 중 하나:
## {"terrain": {칸 번호: [전 지형, 새 지형]}}, {"handle": 물건, "old": 전 값, "new": 새 값},
## {"state": [전 상태, 새 상태]} (물건 놓기·지우기·속성 바꾸기. _object_state).
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
## 같은 칸에 글자를 이어 치는 것 같은 바꾸기는 되돌리기 한 줄로 합친다.
var _change_key: String = ""
var _stroke: Dictionary = {}
var _painting: bool = false
var _rect_start: Vector2i = Vector2i(-1, -1)
var _last_paint_cell: Vector2i = Vector2i(-1, -1)
var _panning: bool = false
var _pan_last: Vector2 = Vector2.ZERO
var _drag: Dictionary = {}
var _drag_old: Variant = null
var _drag_grab: Vector2i = Vector2i.ZERO
var _selected: Dictionary = {}
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _dirty: bool = false
var _notice: String = ""
var _lists: Dictionary = {}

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
var _props: MapEditorProps
var _list_panel: MapEditorList
var _dialogue_panel: MapEditorDialogue
## 성채를 옮겨 막힌 칸 지도를 다시 만들어야 하는지 (끄는 동안은 미룬다).
var _blocks_dirty: bool = false
var _mode_buttons: Array[Button] = []
var _tool_buttons: Array[Button] = []
var _terrain_buttons: Dictionary = {}
## 지형 모습 보기 (4차): 지형 단추 그림과 마우스를 올렸을 때의 지역별 모습.
var _terrain_look: MapEditorTerrainLook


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
	# 맵 그림의 땅 타일 목록도 다시 계산하게 한다.
	_view.invalidate_cell(cell)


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
	var modes: HBoxContainer = HBoxContainer.new()
	modes.add_theme_constant_override("separation", 2)
	box.add_child(modes)
	for entry: Array in [[Mode.PAINT, "칠하기 P"], [Mode.MOVE, "옮기기 M"], [Mode.ADD, "놓기 N"]]:
		var button: Button = make_button(String(entry[1]))
		button.toggle_mode = true
		var mode: Mode = entry[0]
		button.pressed.connect(func() -> void: _set_mode(mode))
		modes.add_child(button)
		_mode_buttons.append(button)
	var tools: HBoxContainer = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 2)
	box.add_child(tools)
	for entry: Array in [[Tool.BRUSH, "붓", "붓 (B)"], [Tool.FILL, "채우기", "같은 지형이 이어진 곳 채우기 (F)"], [Tool.RECT, "사각", "끌어서 사각형으로 칠하기 (R)"], [Tool.PICK, "집기", "누른 칸의 지형 집기 (I, Alt+클릭)"]]:
		var button: Button = make_button(String(entry[1]))
		button.toggle_mode = true
		button.tooltip_text = String(entry[2])
		var tool: Tool = entry[0]
		button.pressed.connect(func() -> void: _set_tool(tool))
		tools.add_child(button)
		_tool_buttons.append(button)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 1)
	box.add_child(grid)
	var terrain_group: ButtonGroup = ButtonGroup.new()
	for terrain: int in TERRAIN_NAMES:
		var button: Button = make_button(String(TERRAIN_NAMES[terrain]))
		button.toggle_mode = true
		button.button_group = terrain_group
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = _swatch(ExploreMapData.TERRAIN_COLORS[terrain])
		button.button_pressed = terrain == _terrain
		button.pressed.connect(func() -> void: _pick_terrain(terrain))
		button.mouse_entered.connect(func() -> void: _terrain_look.show_terrain(terrain, Vector2(PANEL_WIDTH + 2, button.global_position.y - 20)))
		button.mouse_exited.connect(func() -> void: _terrain_look.visible = false)
		grid.add_child(button)
		_terrain_buttons[terrain] = button
	var brushes: HBoxContainer = HBoxContainer.new()
	brushes.add_theme_constant_override("separation", 2)
	box.add_child(brushes)
	brushes.add_child(make_label("붓"))
	var brush_group: ButtonGroup = ButtonGroup.new()
	for size: int in BRUSH_SIZES:
		var button: Button = make_button(str(size))
		button.toggle_mode = true
		button.button_group = brush_group
		button.button_pressed = size == _brush
		button.pressed.connect(func() -> void:
			_brush = size
			_set_tool(Tool.BRUSH))
		brushes.add_child(button)
	box.add_child(make_label("겹쳐 보기"))
	var checks: GridContainer = GridContainer.new()
	checks.columns = 2
	checks.add_theme_constant_override("h_separation", 2)
	checks.add_theme_constant_override("v_separation", 1)
	box.add_child(checks)
	for entry: Array in [["막힌 칸", "show_blocked"], ["지역 경계", "show_regions"], ["칸 격자", "show_grid"], ["물건·길", "show_marks"]]:
		var check: Button = make_button(String(entry[0]))
		check.toggle_mode = true
		var prop: String = entry[1]
		check.button_pressed = bool(get(prop))
		check.toggled.connect(func(on: bool) -> void: set(prop, on))
		checks.add_child(check)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 2)
	box.add_child(actions)
	for entry: Array in [["되돌리기", "Ctrl+Z", _undo_last], ["다시", "Ctrl+Y", _redo_last], ["저장", "Ctrl+S", _save]]:
		var button: Button = make_button(String(entry[0]))
		button.tooltip_text = String(entry[1])
		button.pressed.connect(entry[2])
		actions.add_child(button)
	var actions2: HBoxContainer = HBoxContainer.new()
	actions2.add_theme_constant_override("separation", 2)
	box.add_child(actions2)
	var list_button: Button = make_button("목록 L")
	list_button.tooltip_text = "맵 물건 목록, 칸 좌표로 가기"
	list_button.pressed.connect(func() -> void: _list_panel.open())
	actions2.add_child(list_button)
	var test_button: Button = make_button("시험 T")
	test_button.tooltip_text = "저장하고 화면 가운데 칸에서 게임을 띄운다 (T는 가리킨 칸)"
	test_button.pressed.connect(func() -> void: _test_run(_cell_at_screen(Vector2(320, 180))))
	actions2.add_child(test_button)
	box.add_child(make_label("휠: 확대 (50% 아래는 색 지도)\n오른쪽 끌기·WASD: 이동\nAlt+클릭: 지형 집기  Del: 지우기"))
	# 아래 상태 줄: 가리킨 칸, 지형, 지역, 물건
	var bar: PanelContainer = PanelContainer.new()
	bar.position = Vector2(0, 346)
	bar.size = Vector2(640, 14)
	add_child(bar)
	_status = make_label("")
	bar.add_child(_status)
	# 오른쪽 판: 놓을 것 / 고른 물건의 속성
	_props = MapEditorProps.new()
	_props.editor = self
	add_child(_props)
	# 저장 뒤 검사 결과
	_report_panel = PanelContainer.new()
	_report_panel.position = Vector2(PANEL_WIDTH + 8, 8)
	_report_panel.size = Vector2(640 - PANEL_WIDTH - 16, 10)
	_report_panel.visible = false
	add_child(_report_panel)
	var report_box: VBoxContainer = VBoxContainer.new()
	_report_panel.add_child(report_box)
	_report = make_label("")
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.custom_minimum_size = Vector2(640 - PANEL_WIDTH - 40, 0)
	report_box.add_child(_report)
	var close: Button = make_button("닫기")
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.pressed.connect(func() -> void: _report_panel.visible = false)
	report_box.add_child(close)
	# 물건 목록과 대화 편집 창 (3차)
	_list_panel = MapEditorList.new()
	_list_panel.editor = self
	add_child(_list_panel)
	_dialogue_panel = MapEditorDialogue.new()
	_dialogue_panel.editor = self
	add_child(_dialogue_panel)
	# 지형 모습 (4차): 맵에서 지형마다 찍은 그림을 단추에 넣는다.
	_terrain_look = MapEditorTerrainLook.new()
	_terrain_look.editor = self
	add_child(_terrain_look)
	_terrain_look.ready_looks.connect(func() -> void:
		for terrain: int in _terrain_buttons:
			var icon: Texture2D = _terrain_look.icon_for(terrain)
			if icon != null:
				(_terrain_buttons[terrain] as Button).icon = icon)
	_terrain_look.build.call_deferred()


## 뒤의 맵이 비치지 않는 바탕 (목록·대화 창. 글자를 읽기 쉽게).
func make_opaque(panel: PanelContainer) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12)
	style.border_color = Color(0.45, 0.45, 0.5)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)


func make_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 9)
	return label


func make_button(text: String) -> Button:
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
	_set_tool(_tool, false)
	_selected = {}
	_refresh_props()


func is_add_mode() -> bool:
	return _mode == Mode.ADD


## 칠하기 도구를 고른다. to_paint면 칠하기 모드로 바꾼다 (다른 모드에서 도구 단추·단축키를 눌렀을 때).
func _set_tool(tool: Tool, to_paint: bool = true) -> void:
	_tool = tool
	if to_paint and _mode != Mode.PAINT:
		_set_mode(Mode.PAINT)
		return
	for i: int in _tool_buttons.size():
		_tool_buttons[i].set_pressed_no_signal(_mode == Mode.PAINT and i == int(tool))


## 칠할 지형을 고른다 (지형 단추, 지형 집기).
func _pick_terrain(terrain: int) -> void:
	_terrain = terrain
	var button: Button = _terrain_buttons.get(terrain)
	if button != null and not button.button_pressed:
		button.button_pressed = true
	if _mode != Mode.PAINT:
		_set_mode(Mode.PAINT)
	if _tool == Tool.PICK:
		_set_tool(Tool.BRUSH)


func _refresh_props() -> void:
	if _props != null:
		_props.refresh()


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


## 붓 자리, 끌고 있는 사각형, 또는 가리킨 칸.
func hover_rect() -> Rect2i:
	if _rect_start.x >= 0:
		return _rect_between(_rect_start, _hover_cell)
	if not map.has_cell(_hover_cell) or _over_panel(get_local_mouse_position()):
		return Rect2i()
	if _mode == Mode.PAINT and _tool == Tool.BRUSH:
		var half: int = _brush / 2
		return Rect2i(_hover_cell - Vector2i(half, half), Vector2i(_brush, _brush))
	if _mode == Mode.ADD and add_kind == "encounter":
		return Rect2i(_hover_cell, NEW_ENCOUNTER_SIZE)
	return Rect2i(_hover_cell, Vector2i.ONE)


func _rect_between(a: Vector2i, b: Vector2i) -> Rect2i:
	var low: Vector2i = a.min(b)
	return Rect2i(low, a.max(b) - low + Vector2i.ONE)


func _over_panel(screen: Vector2) -> bool:
	if screen.x < PANEL_WIDTH or screen.y >= 346:
		return true
	for panel: Control in [_props, _list_panel, _dialogue_panel, _report_panel]:
		if panel != null and panel.visible and panel.get_rect().has_point(screen):
			return true
	return false


func _process(delta: float) -> void:
	var move: Vector2 = Vector2.ZERO
	# 글자를 치는 중에는 WASD로 맵을 움직이지 않는다.
	var typing: bool = get_viewport().gui_get_focus_owner() is LineEdit
	if not Input.is_key_pressed(KEY_CTRL) and not typing:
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
	if _blocks_dirty and _drag.is_empty():
		_blocks_dirty = false
		_rebuild_blocked()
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
		if key.ctrl_pressed and (key.keycode == KEY_Y or (key.keycode == KEY_Z and key.shift_pressed)):
			_redo_last()
		elif key.ctrl_pressed and key.keycode == KEY_Z:
			_undo_last()
		elif key.ctrl_pressed and key.keycode == KEY_S:
			_save()
		elif key.ctrl_pressed:
			return
		elif key.keycode == KEY_P:
			_set_mode(Mode.PAINT)
		elif key.keycode == KEY_M:
			_set_mode(Mode.MOVE)
		elif key.keycode == KEY_N:
			_set_mode(Mode.ADD)
		elif key.keycode == KEY_B:
			_set_tool(Tool.BRUSH)
		elif key.keycode == KEY_F:
			_set_tool(Tool.FILL)
		elif key.keycode == KEY_R:
			_set_tool(Tool.RECT)
		elif key.keycode == KEY_I:
			_set_tool(Tool.PICK)
		elif key.keycode == KEY_DELETE or key.keycode == KEY_BACKSPACE:
			delete_selected()
		elif key.keycode == KEY_L:
			_list_panel.open()
		elif key.keycode == KEY_T:
			_test_run(_hover_cell)
		elif key.keycode == KEY_ESCAPE:
			_list_panel.visible = false
			_dialogue_panel.visible = false
			_selected = {}
			_rect_start = Vector2i(-1, -1)
			_refresh_props()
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
			if button.pressed and not _over_panel(screen):
				get_viewport().gui_release_focus()
				_press(_cell_at_screen(screen), button.alt_pressed)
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


# ---------- 누르기 ----------

func _press(cell: Vector2i, alt: bool = false) -> void:
	_notice = ""
	match _mode:
		Mode.PAINT:
			_press_paint(cell, alt)
		Mode.ADD:
			_add_at(cell)
		Mode.MOVE:
			var handle: Dictionary = _handle_at(cell)
			_selected = handle
			_refresh_props()
			if handle.is_empty():
				return
			_drag = handle
			_drag_old = _handle_get(handle)
			var rect: Rect2i = handle_rect(handle)
			# 한 칸짜리 물건은 가리킨 칸으로 옮긴다 (멀리서 집었을 때 비켜나지 않게).
			# 범위(숨은 무리)는 잡은 자리를 지키고, 성채는 사다리 칸 기준으로 잡은 자리를 지킨다.
			if _drag_old is Rect2i:
				_drag_grab = cell - rect.position
			elif rect.size != Vector2i.ONE:
				_drag_grab = cell - (_drag_old as Vector2i)
			else:
				_drag_grab = Vector2i.ZERO
	_update_status()


func _release() -> void:
	if _painting:
		_painting = false
		_commit_stroke()
	if _rect_start.x >= 0:
		var rect: Rect2i = _rect_between(_rect_start, _hover_cell)
		_rect_start = Vector2i(-1, -1)
		_stroke = {}
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				_set_cell(Vector2i(x, y))
		_commit_stroke()
	if not _drag.is_empty():
		var now: Variant = _handle_get(_drag)
		if now != _drag_old:
			_push_undo({"handle": _drag, "old": _drag_old, "new": now})
		_drag = {}
		_refresh_props()
	_update_status()


# ---------- 칠하기 ----------

func _press_paint(cell: Vector2i, alt: bool) -> void:
	if alt or _tool == Tool.PICK:
		if map.has_cell(cell):
			_pick_terrain(map.terrain_at(cell))
		return
	match _tool:
		Tool.FILL:
			_fill(cell)
		Tool.RECT:
			_rect_start = cell
		_:
			_painting = true
			_stroke = {}
			_last_paint_cell = cell
			_paint_at(cell)


## 칸 하나를 고른 지형으로 바꾸고, 바꾸기 전 지형을 이번 칠하기에 적어 둔다.
func _set_cell(cell: Vector2i) -> void:
	if not map.has_cell(cell) or map.terrain_at(cell) == _terrain:
		return
	var old: int = map.set_terrain(cell, _terrain)
	_terrain_changed(cell)
	var index: int = map.cell_index(cell)
	if not _stroke.has(index):
		_stroke[index] = old


## 이번 칠하기를 되돌리기 한 줄로 넣는다.
func _commit_stroke() -> void:
	if _stroke.is_empty():
		return
	var changes: Dictionary = {}
	for index: int in _stroke:
		var cell: Vector2i = Vector2i(index % map.width, index / map.width)
		changes[index] = [int(_stroke[index]), map.terrain_at(cell)]
	_stroke = {}
	_push_undo({"terrain": changes})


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
			_set_cell(Vector2i(x, y))


## 누른 칸과 같은 지형이 상하좌우로 이어진 곳을 모두 칠한다.
func _fill(start: Vector2i) -> void:
	if not map.has_cell(start):
		return
	var target: int = map.terrain_at(start)
	if target == _terrain:
		return
	_stroke = {}
	var queue: Array[Vector2i] = [start]
	var seen: Dictionary = {start: true}
	var head: int = 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		_set_cell(cell)
		for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + direction
			if not seen.has(next) and map.has_cell(next) and map.terrain_at(next) == target:
				seen[next] = true
				queue.append(next)
	_notice = "%d칸을 채웠습니다" % queue.size()
	_commit_stroke()


# ---------- 되돌리기 ----------

func _push_undo(entry: Dictionary) -> void:
	_undo.append(entry)
	_redo.clear()
	_change_key = ""
	_dirty = true


func _undo_last() -> void:
	if _undo.is_empty():
		return
	var entry: Dictionary = _undo.pop_back()
	_apply(entry, false)
	_redo.append(entry)


func _redo_last() -> void:
	if _redo.is_empty():
		return
	var entry: Dictionary = _redo.pop_back()
	_apply(entry, true)
	_undo.append(entry)


func _apply(entry: Dictionary, forward: bool) -> void:
	_change_key = ""
	if entry.has("terrain"):
		var changes: Dictionary = entry["terrain"]
		for index: int in changes:
			var cell: Vector2i = Vector2i(index % map.width, index / map.width)
			map.set_terrain(cell, int(changes[index][1 if forward else 0]))
			_terrain_changed(cell)
	elif entry.has("handle"):
		_handle_set(entry["handle"], entry["new"] if forward else entry["old"])
	else:
		_restore_state(entry["state"][1 if forward else 0])
		_selected = {}
	_dirty = true
	_refresh_props()
	_update_status()


## 놓기·지우기·속성 바꾸기를 되돌리려고 물건 목록과 물건마다의 속성 값을 적어 둔다.
func _object_state() -> Dictionary:
	var props: Dictionary = {}
	for entity: ExploreEntity in map.entities:
		props[entity] = _props_of(entity)
	for encounter: ExploreEncounter in map.encounters:
		props[encounter] = _props_of(encounter)
	return {
		"entities": map.entities.duplicate(), "encounters": map.encounters.duplicate(),
		"placed_items": map.placed_items.duplicate(), "placed_item_cells": map.placed_item_cells.duplicate(),
		"retreat_waypoints": map.retreat_waypoints.duplicate(), "props": props,
	}


func _props_of(resource: Resource) -> Dictionary:
	var values: Dictionary = {}
	for prop: Dictionary in resource.get_property_list():
		var usage: int = prop["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			values[prop["name"]] = resource.get(prop["name"])
	return values


func _restore_state(state: Dictionary) -> void:
	map.entities.assign(state["entities"])
	map.encounters.assign(state["encounters"])
	map.placed_items.assign(state["placed_items"])
	map.placed_item_cells.assign(state["placed_item_cells"])
	map.retreat_waypoints.assign(state["retreat_waypoints"])
	var props: Dictionary = state["props"]
	for resource: Resource in props:
		var values: Dictionary = props[resource]
		for name: String in values:
			resource.set(name, values[name])


## 물건의 속성을 바꾼다 (오른쪽 판). key가 있으면 같은 key로 이어서 바꾼 것은 되돌리기 한 줄로 합친다.
func change_prop(resource: Resource, prop: String, value: Variant, key: String = "") -> void:
	var old: Variant = resource.get(prop)
	if typeof(old) == typeof(value) and old == value:
		return
	var merge_key: String = "%d:%s" % [resource.get_instance_id(), key] if key != "" else ""
	if merge_key != "" and merge_key == _change_key and not _undo.is_empty() and _undo[-1].has("state"):
		resource.set(prop, value)
		_undo[-1]["state"][1] = _object_state()
	else:
		var before: Dictionary = _object_state()
		resource.set(prop, value)
		_push_undo({"state": [before, _object_state()]})
		_change_key = merge_key
	_dirty = true
	_update_status()


## 놓인 아이템 index를 다른 아이템으로 바꾼다.
func change_item(index: int, item: ItemData) -> void:
	if index >= map.placed_items.size() or map.placed_items[index] == item:
		return
	var before: Dictionary = _object_state()
	map.placed_items[index] = item
	_push_undo({"state": [before, _object_state()]})
	_update_status()


# ---------- 놓기·지우기 ----------

func _add_at(cell: Vector2i) -> void:
	if not map.has_cell(cell):
		return
	var before: Dictionary = _object_state()
	var made: Variant = null
	match add_kind:
		"sign", "npc", "source", "hero":
			var entity: ExploreEntity = ExploreEntity.new()
			entity.cell = cell
			match add_kind:
				"sign":
					entity.kind = ExploreEntity.Kind.SIGN
					entity.npc_name = "팻말"
				"npc":
					entity.kind = ExploreEntity.Kind.NPC
					entity.npc_name = "[임시] NPC"
				"source":
					entity.kind = ExploreEntity.Kind.SOURCE
					entity.npc_name = "[임시] 근원지"
				"hero":
					entity.kind = ExploreEntity.Kind.HERO
					var heroes: Array = resource_list("hero")
					entity.hero = heroes[0] if not heroes.is_empty() else null
			entity.resource_scene_unique_id = _new_id("Entity_new")
			map.entities.append(entity)
			made = entity
		"encounter":
			var encounter: ExploreEncounter = ExploreEncounter.new()
			encounter.area = Rect2i(cell, NEW_ENCOUNTER_SIZE)
			encounter.battle = load(NEW_ENCOUNTER_BATTLE) if ResourceLoader.exists(NEW_ENCOUNTER_BATTLE) else null
			encounter.resource_scene_unique_id = _new_id("Encounter_new")
			map.encounters.append(encounter)
			made = encounter
		"item":
			var items: Array = resource_list("item")
			if items.is_empty():
				return
			map.placed_items.append(items[0])
			map.placed_item_cells.append(cell)
			made = map.placed_item_cells.size() - 1
		"waypoint":
			var at: int = _waypoint_insert_index(cell)
			map.retreat_waypoints.insert(at, cell)
			made = at
	_push_undo({"state": [before, _object_state()]})
	# 놓은 것을 고르고 옮기기 모드로 (속성을 바로 바꾸게)
	_mode = Mode.MOVE
	for i: int in _mode_buttons.size():
		_mode_buttons[i].set_pressed_no_signal(i == int(_mode))
	_set_tool(_tool, false)
	_selected = _find_handle(add_kind, made)
	_refresh_props()


## 새 후퇴 길 점이 들어갈 자리: 그 칸에서 가장 가까운 선분의 두 점 사이 (첫 점 앞, 끝 점 뒤에는 넣지 않는다).
func _waypoint_insert_index(cell: Vector2i) -> int:
	var points: Array[Vector2i] = map.retreat_waypoints
	if points.size() < 2:
		return points.size()
	var best: int = 1
	var best_distance: float = INF
	for i: int in points.size() - 1:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(cell), Vector2(points[i]), Vector2(points[i + 1]))
		var distance: float = closest.distance_to(Vector2(cell))
		if distance < best_distance:
			best_distance = distance
			best = i + 1
	return best


func _new_id(prefix: String) -> String:
	var used: Dictionary = {}
	for entity: ExploreEntity in map.entities:
		used[entity.resource_scene_unique_id] = true
	for encounter: ExploreEncounter in map.encounters:
		used[encounter.resource_scene_unique_id] = true
	var n: int = 1
	while used.has("%s_%d" % [prefix, n]):
		n += 1
	return "%s_%d" % [prefix, n]


func _find_handle(kind: String, made: Variant) -> Dictionary:
	for handle: Dictionary in handles():
		if handle.has("ref") and made is Object and handle["ref"] == made:
			return handle
		if kind == "item" and handle["kind"] == "item" and int(handle["index"]) == int(made):
			return handle
		if kind == "waypoint" and handle["kind"] == "waypoint" and int(handle["index"]) == int(made):
			return handle
	return {}


## 지울 수 있는 물건인지: 영웅·NPC·근원지·팻말, 숨은 무리, 놓인 아이템, 첫·끝 점이 아닌 후퇴 길 점.
func can_delete(handle: Dictionary) -> bool:
	match String(handle.get("kind", "")):
		"entity", "encounter", "item":
			return true
		"waypoint":
			var index: int = handle["index"]
			return index > 0 and index < map.retreat_waypoints.size() - 1
	return false


func delete_selected() -> void:
	if _selected.is_empty():
		return
	if not can_delete(_selected):
		_notice = "이 물건은 지울 수 없습니다"
		_update_status()
		return
	var before: Dictionary = _object_state()
	match String(_selected["kind"]):
		"entity":
			map.entities.erase(_selected["ref"])
		"encounter":
			map.encounters.erase(_selected["ref"])
		"item":
			var index: int = _selected["index"]
			map.placed_item_cells.remove_at(index)
			if index < map.placed_items.size():
				map.placed_items.remove_at(index)
		"waypoint":
			map.retreat_waypoints.remove_at(int(_selected["index"]))
	_push_undo({"state": [before, _object_state()]})
	_notice = "지웠습니다: " + String(_selected["label"])
	_selected = {}
	_refresh_props()
	_update_status()


## 오른쪽 판이 고를 데이터 파일 목록 (처음 한 번 읽는다). dialogue는 경로 글, 나머지는 Resource.
func resource_list(kind: String) -> Array:
	if _lists.has(kind):
		return _lists[kind]
	var list: Array = []
	var dir: String = RESOURCE_DIRS[kind]
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	files.sort()
	for file: String in files:
		var path: String = dir.path_join(file)
		if kind == "dialogue":
			if file.ends_with(".json"):
				list.append(path)
			continue
		if not file.ends_with(".tres"):
			continue
		var resource: Resource = load(path)
		var ok: bool = false
		match kind:
			"hero":
				ok = resource is HeroData
			"quest":
				ok = resource is QuestData
			"battle":
				ok = resource is BattleData
			"monster":
				ok = resource is MonsterData
			"item":
				ok = resource is ItemData
		if ok:
			list.append(resource)
	_lists[kind] = list
	return list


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
	# 성채는 맨 뒤 (넓어서, 안의 다른 물건이 먼저 잡히게). 성채 칸 아무 곳이나 잡아 끈다.
	list.append({"kind": "wall", "prop": "first_wall", "label": "첫 성채 (잃어버린 수도)"})
	list.append({"kind": "wall", "prop": "last_wall", "label": "최후의 성채"})
	return list


func _entity_label(entity: ExploreEntity) -> String:
	match entity.kind:
		ExploreEntity.Kind.HERO:
			return "영웅: %s" % (entity.hero.display_name if entity.hero != null else "?")
		ExploreEntity.Kind.SOURCE:
			return "근원지: %s" % entity.npc_name
		ExploreEntity.Kind.SIGN:
			return "팻말: %s" % (entity.dialogue.get_file() if entity.dialogue != "" else "(대화 없음)")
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
	if handle["kind"] == "wall":
		return map.get_wall_cells(map.get(String(handle["prop"])))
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
		"wall":
			_move_wall(String(handle["prop"]), value)
		_:
			map.set(String(handle["prop"]), value)


## 성채를 옮긴다. 성채에 딸린 칸도 함께 옮긴다: 첫 성채는 안뜰 칸(first_wall_back = 후퇴 길 첫 점)과 후퇴 길 둘째 점(성문 앞),
## 최후의 성채는 후퇴 길 끝 점(= last_wall). 막는 칸(성벽, 성)은 다시 계산한다.
func _move_wall(prop: String, cell: Vector2i) -> void:
	var delta: Vector2i = cell - (map.get(prop) as Vector2i)
	if delta == Vector2i.ZERO:
		return
	map.set(prop, cell)
	var points: Array[Vector2i] = map.retreat_waypoints
	if prop == "first_wall":
		if not points.is_empty() and points[0] == map.first_wall_back:
			points[0] += delta
			if points.size() > 2:
				points[1] += delta
		map.first_wall_back += delta
	elif not points.is_empty():
		points[points.size() - 1] += delta
	map._fortress_blocks_built = false
	_blocks_dirty = true


## 막힌 칸 지도를 처음부터 다시 만든다 (성채를 옮긴 뒤).
func _rebuild_blocked() -> void:
	for y: int in map.height:
		for x: int in map.width:
			_blocked_image.set_pixel(x, y, Color.WHITE if map.is_blocked(Vector2i(x, y)) else Color.TRANSPARENT)
	_overview_dirty = true


# ---------- 찾기, 대화, 시험 실행 (3차) ----------

## 그 칸이 화면 가운데에 오게 한다.
func go_to_cell(cell: Vector2i) -> void:
	_camera.position = map.cell_center(cell)
	_notice = "칸 (%d, %d)로 갔습니다" % [cell.x, cell.y]
	_update_status()


## 그 물건 자리로 가서 고른다 (옮기기 모드).
func go_to_handle(handle: Dictionary) -> void:
	var rect: Rect2i = handle_rect(handle)
	_camera.position = (map.cell_center(rect.position) + map.cell_center(rect.end - Vector2i.ONE)) / 2.0
	if _mode != Mode.MOVE:
		_set_mode(Mode.MOVE)
	_selected = handle
	_refresh_props()
	_update_status()


## 고른 물건의 대화 파일을 연다.
func open_dialogue(entity: ExploreEntity) -> void:
	if entity.dialogue != "":
		_dialogue_panel.open(entity.dialogue)


## 고른 물건에 새 대화 파일을 만들어 붙이고 연다 (파일은 저장할 때 생긴다).
func new_dialogue(entity: ExploreEntity) -> void:
	var base: String = "sign" if entity.kind == ExploreEntity.Kind.SIGN else ("npc" if entity.kind == ExploreEntity.Kind.NPC else "dialogue")
	var path: String = MapEditorDialogue.new_path("%s_%d_%d" % [base, entity.cell.x, entity.cell.y])
	change_prop(entity, "dialogue", path)
	_dialogue_panel.open(path)
	_refresh_props()


## 대화 파일을 저장했다: 새 파일이면 목록에 넣는다.
func dialogue_saved(path: String) -> void:
	var list: Array = resource_list("dialogue")
	if not list.has(path):
		list.append(path)
		list.sort()
	_refresh_props()


## 여기서 시험 실행: 바뀐 것을 저장하고, 그 칸에서 탐색을 시작하는 게임을 새 창으로 띄운다
## (GameState.start_editor_test: 크리스와 멀린, 안개 없이).
func _test_run(cell: Vector2i) -> void:
	if not map.has_cell(cell):
		cell = _cell_at_screen(Vector2(320, 180))
	if not map.has_cell(cell):
		return
	if _dirty:
		_save()
	var args: PackedStringArray = ["--path", ProjectSettings.globalize_path("res://"), "--", "--start=editor-test=%d,%d" % [cell.x, cell.y]]
	var pid: int = OS.create_process(OS.get_executable_path(), args)
	_notice = ("시험 실행: 칸 (%d, %d)에서 시작" % [cell.x, cell.y]) if pid > 0 else "시험 실행을 띄우지 못했습니다"
	if map.is_blocked(cell):
		_notice += " (막힌 칸입니다)"
	_update_status()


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
	if _notice != "":
		parts.append(_notice)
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
	var err: String = MapEditorSaver.save(map, MAP_PATH)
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
