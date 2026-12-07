class_name MapEditorOverlay
extends Node2D
## 맵 에디터의 겹쳐 보기 (탐색 맵 위에 그린다): 막힌 칸, 지역 경계, 칸 격자, 후퇴 길과 맵 물건 표시, 붓 자리.

const COLOR_BLOCKED: Color = Color(1.0, 0.05, 0.05, 0.45)
const COLOR_REGION: Color = Color(1.0, 0.3, 1.0, 0.9)
const COLOR_GRID: Color = Color(0.0, 0.0, 0.0, 0.3)
const COLOR_GRID_MAJOR: Color = Color(0.0, 0.0, 0.0, 0.6)
const COLOR_PATH: Color = Color(1.0, 0.85, 0.1, 0.9)
const COLOR_WAYPOINT: Color = Color(1.0, 0.85, 0.1)
const COLOR_DROPOFF: Color = Color(1.0, 0.5, 0.1)
const COLOR_STOP: Color = Color(0.2, 0.9, 1.0)
const COLOR_START: Color = Color(0.3, 1.0, 0.3)
const COLOR_ENCOUNTER: Color = Color(0.9, 0.2, 0.9)
const COLOR_ITEM: Color = Color(1.0, 0.9, 0.3)
const COLOR_ENTITY: Color = Color(1.0, 1.0, 1.0)
const COLOR_HOVER: Color = Color(1.0, 1.0, 1.0, 0.9)
const COLOR_SELECTED: Color = Color(0.2, 1.0, 1.0)

var editor: MapEditor


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if editor == null or editor.map == null:
		return
	var map: ExploreMapData = editor.map
	var size: float = map.cell_size
	var view: Rect2i = editor.visible_cells()
	if editor.show_blocked:
		# 막힌 칸 지도(한 칸 = 1점)를 맵 크기로 늘려 붉게 그린다.
		draw_texture_rect(editor.blocked_texture(), Rect2(Vector2.ZERO, Vector2(map.width, map.height) * size), false, COLOR_BLOCKED)
	if editor.show_grid:
		# 칸이 작게 보이면 10칸마다의 굵은 줄만 그린다.
		var step: int = 10 if size * editor.zoom() < 6.0 else 1
		var width: float = 1.0 / editor.zoom()
		for x: int in range(view.position.x, view.end.x + 1):
			if x % step == 0:
				draw_line(Vector2(x, view.position.y) * size, Vector2(x, view.end.y) * size, COLOR_GRID_MAJOR if x % 10 == 0 else COLOR_GRID, width)
		for y: int in range(view.position.y, view.end.y + 1):
			if y % step == 0:
				draw_line(Vector2(view.position.x, y) * size, Vector2(view.end.x, y) * size, COLOR_GRID_MAJOR if y % 10 == 0 else COLOR_GRID, width)
	if editor.show_regions and not editor.region_lines.is_empty():
		# 지역이 바뀌는 칸 경계 (위아래 칸의 지역이 다를 때)
		draw_multiline(editor.region_lines, COLOR_REGION, 3.0 / editor.zoom())
	if editor.show_marks:
		_draw_marks(map, size)
	# 붓 자리 또는 가리킨 칸
	var hover: Rect2i = editor.hover_rect()
	if hover.size != Vector2i.ZERO:
		draw_rect(Rect2(Vector2(hover.position) * size, Vector2(hover.size) * size), COLOR_HOVER, false, 2.0 / editor.zoom())
	var selected: Dictionary = editor.selected_handle()
	if not selected.is_empty():
		var rect: Rect2i = editor.handle_rect(selected)
		draw_rect(_at_least(Rect2(Vector2(rect.position) * size, Vector2(rect.size) * size), 9.0).grow(2.0 / editor.zoom()), COLOR_SELECTED, false, 2.0 / editor.zoom())


## 후퇴 길(점을 잇는 선), 숨은 무리 범위, 맵 물건 칸 표시.
func _draw_marks(map: ExploreMapData, size: float) -> void:
	var line_width: float = 2.0 / editor.zoom()
	var points: PackedVector2Array = PackedVector2Array()
	for cell: Vector2i in map.retreat_waypoints:
		points.append(map.cell_center(cell))
	if points.size() >= 2:
		draw_polyline(points, COLOR_PATH, line_width)
	for handle: Dictionary in editor.handles():
		var rect: Rect2i = editor.handle_rect(handle)
		var box: Rect2 = Rect2(Vector2(rect.position) * size, Vector2(rect.size) * size)
		var color: Color = _handle_color(String(handle["kind"]))
		if handle["kind"] == "wall":
			continue  # 성채는 그림으로 보인다 (고르면 선택 테두리만)
		if handle["kind"] == "encounter":
			draw_rect(box, Color(color, 0.15))
			draw_rect(box, color, false, line_width)
		elif handle["kind"] == "waypoint":
			draw_rect(_at_least(box.grow(-10.0), 3.0), color)
		elif size * editor.zoom() < 8.0:
			# 칸이 작게 보이면 물건 자리를 화면에서 5px 점으로 칠한다.
			draw_rect(_at_least(box, 5.0), color)
		else:
			draw_rect(box.grow(-3.0), color, false, line_width)


## 화면에서 최소 pixels 크기가 되게 가운데를 기준으로 키운다.
func _at_least(box: Rect2, pixels: float) -> Rect2:
	var least: float = pixels / editor.zoom()
	if box.size.x >= least:
		return box
	return Rect2(box.get_center() - Vector2(least, least) / 2.0, Vector2(least, least))


func _handle_color(kind: String) -> Color:
	match kind:
		"waypoint":
			return COLOR_WAYPOINT
		"dropoff":
			return COLOR_DROPOFF
		"tutorial_start":
			return COLOR_START
		"travel_stop", "retreat_stop", "first_wall_back":
			return COLOR_STOP
		"encounter":
			return COLOR_ENCOUNTER
		"item":
			return COLOR_ITEM
	return COLOR_ENTITY
