extends SceneTree
## 메르카나의 숲 타일 그림(사용자 제공, tools/explore_map/source/mercana_forest.webp)을 게임에서 쓸 도트 그림으로 바꾼다.
##
##   Godot --headless --path . -s res://tools/explore_map/import_forest_tiles.gd
##
## 받은 그림은 도트 한 점이 약 12.5px로 커져 있고(가로 2000px = 도트 160점), 압축으로 색이 번져 있으며,
## 투명한 곳이 회색 바둑판 그림으로 칠해져 있다. 그래서:
## 1. 도트 한 점 자리의 가운데 6x6px 중앙값 색으로 줄인다 (도트 160x119점).
## 2. 바깥에서부터 이어진 바둑판 회색을 투명으로 바꾼다 (물체의 검은 테두리에서 멈춘다).
## 3. 결과를 assets/tiles/mercana_forest/sheet.png로 쓴다. 물체마다 자리는 data/explore/mercana_tiles.tres에 적는다.
## 미리보기(물체마다 번호 상자)를 4배로 scratch 폴더 인자에 쓸 수 있다: -- --preview=<경로>

const SOURCE: String = "res://tools/explore_map/source/mercana_forest.webp"
const OUT: String = "res://assets/tiles/mercana_forest/sheet.png"
const SCALE: float = 12.5
const SAMPLE: int = 6
## 바둑판 회색 두 가지 (받은 그림에서 잰 값)
const CHECKER: Array[Color] = [Color(0.749, 0.757, 0.753), Color(0.867, 0.867, 0.867)]
## 위쪽 지형 그림 부분 (바둑판이 없다)의 아래 끝 줄 (도트 단위)
const TERRAIN_ROWS: int = 40


func _initialize() -> void:
	var preview: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--preview="):
			preview = arg.substr(10)
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	src.convert(Image.FORMAT_RGBA8)
	var w: int = floori(src.get_width() / SCALE)
	var h: int = floori(src.get_height() / SCALE)
	var art: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			art.set_pixel(x, y, _median(src, roundi((x + 0.5) * SCALE), roundi((y + 0.5) * SCALE)))
	_clear_checker(art)
	art.save_png(ProjectSettings.globalize_path(OUT))
	print("sheet ", w, "x", h, " -> ", OUT)
	# 물체 찾기: 아래쪽(바둑판 부분)의 이어진 불투명 덩어리
	var boxes: Array[Rect2i] = _components(art)
	for i: int in boxes.size():
		print("%d: %s" % [i, boxes[i]])
	if preview != "":
		var big: Image = art.duplicate()
		big.resize(w * 4, h * 4, Image.INTERPOLATE_NEAREST)
		var bg: Image = Image.create(w * 4, h * 4, false, Image.FORMAT_RGBA8)
		bg.fill(Color(1, 0, 1))
		bg.blend_rect(big, Rect2i(0, 0, w * 4, h * 4), Vector2i.ZERO)
		for i: int in boxes.size():
			var r: Rect2i = Rect2i(boxes[i].position * 4, boxes[i].size * 4)
			for x: int in range(r.position.x, r.end.x):
				bg.set_pixel(x, r.position.y, Color.WHITE)
				bg.set_pixel(x, r.end.y - 1, Color.WHITE)
			for y: int in range(r.position.y, r.end.y):
				bg.set_pixel(r.position.x, y, Color.WHITE)
				bg.set_pixel(r.end.x - 1, y, Color.WHITE)
		bg.save_png(preview)
	quit()


## 도트 한 점 자리의 가운데 SAMPLE x SAMPLE px의 중앙값 색 (밝기 순 가운데).
func _median(src: Image, cx: int, cy: int) -> Color:
	var colors: Array[Color] = []
	for dy: int in range(-SAMPLE / 2, SAMPLE / 2):
		for dx: int in range(-SAMPLE / 2, SAMPLE / 2):
			colors.append(src.get_pixel(clampi(cx + dx, 0, src.get_width() - 1), clampi(cy + dy, 0, src.get_height() - 1)))
	colors.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return colors[colors.size() / 2]


func _is_checker(c: Color) -> bool:
	for k: Color in CHECKER:
		if absf(c.r - k.r) + absf(c.g - k.g) + absf(c.b - k.b) < 0.09:
			return true
	return false


## 바둑판 부분의 바깥(맨 아래 줄과 양옆)에서부터 이어진 바둑판 회색을 투명으로.
func _clear_checker(art: Image) -> void:
	var w: int = art.get_width()
	var h: int = art.get_height()
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for y: int in range(TERRAIN_ROWS, h):
		for x: int in w:
			if _is_checker(art.get_pixelv(Vector2i(x, y))):
				stack.append(Vector2i(x, y))
	# 바둑판 회색은 모두 씨앗이 된다. 다만 물체 안쪽 회색(바위 등)은 테두리로 막혀 바깥과 이어지지 않으므로,
	# 씨앗은 바깥과 이어진 것만 남긴다: 먼저 바깥 줄에서 채운 뒤, 남은 회색 덩어리 중 크기가 큰 것(바둑판 한 칸 4x4 이상)만 지운다.
	var region: PackedInt32Array = PackedInt32Array()
	region.resize(w * h)
	region.fill(-1)
	var sizes: Array[int] = []
	for seed: Vector2i in stack:
		if region[seed.y * w + seed.x] != -1:
			continue
		var id: int = sizes.size()
		var count: int = 0
		var todo: Array[Vector2i] = [seed]
		region[seed.y * w + seed.x] = id
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			count += 1
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = p + d
				if q.x < 0 or q.y < TERRAIN_ROWS or q.x >= w or q.y >= h or region[q.y * w + q.x] != -1:
					continue
				if not _is_checker(art.get_pixelv(q)):
					continue
				region[q.y * w + q.x] = id
				todo.append(q)
		sizes.append(count)
	for y: int in range(TERRAIN_ROWS, h):
		for x: int in w:
			var id: int = region[y * w + x]
			if id >= 0 and sizes[id] >= 12:
				art.set_pixel(x, y, Color(0, 0, 0, 0))


func _components(art: Image) -> Array[Rect2i]:
	var w: int = art.get_width()
	var h: int = art.get_height()
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(w * h)
	var boxes: Array[Rect2i] = []
	for y: int in range(TERRAIN_ROWS, h):
		for x: int in w:
			if seen[y * w + x] or art.get_pixel(x, y).a < 0.5:
				continue
			var box: Rect2i = Rect2i(x, y, 1, 1)
			var todo: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				box = box.expand(p)
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						var q: Vector2i = p + Vector2i(dx, dy)
						if q.x < 0 or q.y < TERRAIN_ROWS or q.x >= w or q.y >= h or seen[q.y * w + q.x]:
							continue
						if art.get_pixelv(q).a < 0.5:
							continue
						seen[q.y * w + q.x] = 1
						todo.append(q)
			box.size += Vector2i.ONE
			if box.size.x * box.size.y >= 4:
				boxes.append(box)
	return boxes
