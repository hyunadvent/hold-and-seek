class_name MapEditorTerrainLook
extends PanelContainer
## 맵 에디터 지형 모습 보기 (4차, 사용자 요청: 색 점만으로는 나무·숲·바위가 실제로 어떻게 보이는지 알 수 없다).
## 실제 맵에서 지형마다, 지역마다 그 지형이 가장 많이 모인 3x3칸을 찾아 게임과 같은 그림(ExploreMap)으로 찍어 둔다.
## 지형 단추의 그림(icon)이 되고, 단추에 마우스를 올리면 지역별 모습을 크게 보여 준다.
## 지형 모습은 지역마다 다르다 (땅·바위·돌길 색, 메르카나의 숲 타일 그림).

const LOOK_CELLS: int = 3
const ICON_SIZE: int = 14
## 성채 둘레는 성채 그림이 덮으므로 고르지 않는다.
const FORTRESS_MARGIN: int = 2
const ENTITY_MARGIN: int = 2

signal ready_looks

var editor: MapEditor
## 지형 → {지역 번호: Texture2D (LOOK_CELLS칸 그림)}
var looks: Dictionary = {}
var _title: Label
var _row: HBoxContainer
var _note: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	editor.make_opaque(self)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 4)
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)
	_title = editor.make_label("")
	box.add_child(_title)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 4)
	box.add_child(_row)
	_note = editor.make_label("")
	box.add_child(_note)
	visible = false


## 지형 하나의 모습 창을 at(왼쪽 위) 근처에 띄운다.
func show_terrain(terrain: int, at: Vector2) -> void:
	var map: ExploreMapData = editor.map
	_title.text = "%s  (%s)" % [String(MapEditor.TERRAIN_NAMES.get(terrain, "?")),
		"지나갈 수 없음" if ExploreMapData.BLOCKED_NOTICES.has(terrain) else "지나갈 수 있음"]
	for child: Node in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	var by_region: Dictionary = looks.get(terrain, {})
	for region: int in map.region_names.size():
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 1)
		_row.add_child(column)
		column.add_child(editor.make_label(map.region_names[region]))
		if by_region.has(region):
			var picture: TextureRect = TextureRect.new()
			picture.texture = by_region[region]
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.stretch_mode = TextureRect.STRETCH_KEEP
			column.add_child(picture)
		else:
			var empty: Label = editor.make_label("이 지역에는\n아직 없음")
			empty.custom_minimum_size = Vector2(LOOK_CELLS * map.cell_size, LOOK_CELLS * map.cell_size)
			empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			column.add_child(empty)
	_note.text = "지금 맵에서 찾은 모습 (게임과 같은 크기)" if not looks.is_empty() else "그림을 만드는 중…"
	reset_size()
	visible = true
	await get_tree().process_frame
	position = Vector2(at.x, clampf(at.y, 2.0, 344.0 - size.y))


## 지형마다, 지역마다 고를 칸: 둘레 3x3칸에 같은 지역·같은 지형이 가장 많은 칸 (성채·물건 근처는 뺀다).
func _sample_cells() -> Dictionary:
	var map: ExploreMapData = editor.map
	var avoid: Array[Rect2i] = []
	for wall: Vector2i in [map.first_wall, map.last_wall]:
		avoid.append(map.get_wall_cells(wall).grow(FORTRESS_MARGIN))
	for entity: ExploreEntity in map.entities:
		avoid.append(Rect2i(entity.cell, Vector2i.ONE).grow(ENTITY_MARGIN))
	var best: Dictionary = {}  # Vector2i(지형, 지역) → [점수, 칸]
	var half: int = LOOK_CELLS / 2
	for y: int in range(half, map.height - half):
		for x: int in range(half, map.width - half):
			var cell: Vector2i = Vector2i(x, y)
			var terrain: int = map.terrain_at(cell)
			var key: Vector2i = Vector2i(terrain, map.region_at(cell))
			var score: int = 0
			for dy: int in range(-half, half + 1):
				for dx: int in range(-half, half + 1):
					var near: Vector2i = cell + Vector2i(dx, dy)
					if map.terrain_at(near) == terrain and map.region_at(near) == key.y:
						score += 1
			if best.has(key) and int(best[key][0]) >= score:
				continue
			var blocked: bool = false
			for rect: Rect2i in avoid:
				if rect.has_point(cell):
					blocked = true
					break
			if not blocked:
				best[key] = [score, cell]
	return best


## 숨은 화면에 게임 맵 그림을 하나 더 두고 고른 칸마다 찍는다. 다 찍으면 ready_looks.
func build() -> void:
	var map: ExploreMapData = editor.map
	var picture_size: int = LOOK_CELLS * map.cell_size
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(picture_size, picture_size)
	viewport.transparent_bg = false
	viewport.snap_2d_transforms_to_pixel = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var view: ExploreMap = ExploreMap.new()
	view.editor_mode = true
	var camera: Camera2D = Camera2D.new()
	camera.name = "Camera"
	view.add_child(camera)
	viewport.add_child(view)
	view.setup(map)
	var samples: Dictionary = _sample_cells()
	for key: Vector2i in samples:
		var cell: Vector2i = samples[key][1]
		camera.position = map.cell_center(cell)
		camera.reset_smoothing()
		# 맵 그림은 카메라 자리를 한 프레임 늦게 읽으므로 두 번 그린 뒤 찍는다.
		for i: int in 3:
			await RenderingServer.frame_post_draw
		var image: Image = viewport.get_texture().get_image()
		if not looks.has(key.x):
			looks[key.x] = {}
		looks[key.x][key.y] = ImageTexture.create_from_image(image)
	viewport.queue_free()
	ready_looks.emit()


## 단추에 넣을 작은 그림: 그 지형이 가장 넓은 지역 모습의 가운데 칸을 줄인 것.
func icon_for(terrain: int) -> Texture2D:
	var by_region: Dictionary = looks.get(terrain, {})
	if by_region.is_empty():
		return null
	# 지역 번호가 큰 쪽(메르카나의 숲)이 먼저 만나는 곳이라 그쪽을 먼저 쓴다.
	var regions: Array = by_region.keys()
	regions.sort()
	var texture: Texture2D = by_region[regions[-1]]
	var image: Image = texture.get_image()
	var size: int = editor.map.cell_size
	var center: Image = image.get_region(Rect2i(Vector2i(size, size) * (LOOK_CELLS / 2), Vector2i(size, size)))
	center.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(center)
