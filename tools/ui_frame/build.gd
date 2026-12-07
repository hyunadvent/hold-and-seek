extends SceneTree
## 디펜스 UI 틀 그림(9분할 쇠판·청동 테두리, 홈, 빛나는 칸, 모래시계 아이콘)을 만든다.
## 색은 docs/art/defense_battlefield.md 3절의 UI 쇠·청동·양피지 경사다. [임시]
## 실행: godot --headless --path . -s res://tools/ui_frame/build.gd
## 결과: assets/ui/*.png, assets/icons/hud/time.png

const OUT: String = "res://assets/ui/"

# UI 쇠
const IRON_0: Color = Color("121016")
const IRON_1: Color = Color("1e1b22")
const IRON_2: Color = Color("2e2a33")
const IRON_3: Color = Color("3a3540")
const IRON_DEEP: Color = Color("0c0a10")
# UI 청동
const BRONZE_0: Color = Color("4a3620")
const BRONZE_1: Color = Color("7a5a32")
const BRONZE_2: Color = Color("b08a52")
const BRONZE_3: Color = Color("d8b878")
# 불빛 (빛나는 칸)
const GLOW_0: Color = Color("e2672a")
const GLOW_1: Color = Color("f5a547")
const GLOW_2: Color = Color("ffe08a")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/hud/"))
	_save(_panel(), "panel.png")
	_save(_button(BRONZE_2, BRONZE_1, IRON_2, IRON_3), "button_normal.png")
	_save(_button(BRONZE_3, BRONZE_2, IRON_3, Color("47414d")), "button_hover.png")
	_save(_button_pressed(), "button_pressed.png")
	_save(_button(IRON_3, IRON_2, IRON_1, IRON_1), "button_disabled.png")
	_save(_groove(), "groove.png")
	_save(_glow_slot(), "slot_glow.png")
	_save(_hourglass(), "../icons/hud/time.png")
	print("UI 틀 그림을 만들었다")
	quit()


func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + file))


## 쇠판 16x16 (9분할 여백 4): 청동 테두리 두 겹, 네 귀퉁이에 징, 위쪽이 조금 밝은 쇠 바탕.
func _panel() -> Image:
	var s: int = 16
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(IRON_1)
	for i: int in s:
		# 바깥 선: 청동 가장 어두운 색
		_px(img, i, 0, BRONZE_0); _px(img, i, s - 1, BRONZE_0)
		_px(img, 0, i, BRONZE_0); _px(img, s - 1, i, BRONZE_0)
	for i: int in range(1, s - 1):
		# 빛은 왼쪽 위: 위·왼쪽은 밝은 청동, 아래·오른쪽은 어두운 청동
		_px(img, i, 1, BRONZE_2); _px(img, 1, i, BRONZE_2)
		_px(img, i, s - 2, BRONZE_1); _px(img, s - 2, i, BRONZE_1)
	for i: int in range(2, s - 2):
		_px(img, i, 2, BRONZE_0); _px(img, i, s - 3, BRONZE_0)
		_px(img, 2, i, BRONZE_0); _px(img, s - 3, i, BRONZE_0)
	for i: int in range(3, s - 3):
		_px(img, i, 3, IRON_2)
	# 귀퉁이 징
	for c: Vector2i in [Vector2i(1, 1), Vector2i(s - 2, 1), Vector2i(1, s - 2), Vector2i(s - 2, s - 2)]:
		_px(img, c.x, c.y, BRONZE_3)
	return img


## 단추 12x12 (여백 3): 쇠 바깥 선, 청동 돋을 테두리, 쇠 바탕(위 한 줄 밝음).
func _button(light: Color, dark: Color, fill: Color, top: Color) -> Image:
	var s: int = 12
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	for i: int in s:
		_px(img, i, 0, IRON_DEEP); _px(img, i, s - 1, IRON_DEEP)
		_px(img, 0, i, IRON_DEEP); _px(img, s - 1, i, IRON_DEEP)
	for i: int in range(1, s - 1):
		_px(img, i, 1, light); _px(img, 1, i, light)
		_px(img, i, s - 2, dark); _px(img, s - 2, i, dark)
	for i: int in range(2, s - 2):
		_px(img, i, 2, top)
	# 바깥 귀퉁이는 비워 둥글게
	for c: Vector2i in [Vector2i(0, 0), Vector2i(s - 1, 0), Vector2i(0, s - 1), Vector2i(s - 1, s - 1)]:
		_px(img, c.x, c.y, Color(0, 0, 0, 0))
	return img


## 눌린 단추(자동 켜짐 포함): 안으로 꺼지고 테두리가 밝은 청동으로 빛난다.
func _button_pressed() -> Image:
	var s: int = 12
	var img: Image = _button(BRONZE_1, BRONZE_3, Color("3a2a1a"), Color("2a1e14"))
	for i: int in range(2, s - 2):
		_px(img, i, 2, IRON_DEEP)
		_px(img, 2, i, Color("2a1e14"))
	return img


## 홈 8x8 (여백 2): 안으로 파인 어두운 자리. 위·왼쪽이 그늘, 아래·오른쪽 가장자리에 옅은 빛.
func _groove() -> Image:
	var s: int = 8
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(IRON_0)
	for i: int in s:
		_px(img, i, 0, IRON_DEEP); _px(img, 0, i, IRON_DEEP)
		_px(img, i, s - 1, IRON_2); _px(img, s - 1, i, IRON_2)
	for i: int in range(1, s - 1):
		_px(img, i, 1, Color("08070b"))
	_px(img, s - 1, 0, IRON_1); _px(img, 0, s - 1, IRON_1)
	return img


## 아이템이 든 칸 12x12 (여백 4): 바깥에 불빛 번짐, 밝은 청동 테두리, 쇠 바탕.
func _glow_slot() -> Image:
	var s: int = 12
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(IRON_2)
	var halo: Color = GLOW_1
	halo.a = 0.45
	for i: int in range(1, s - 1):
		_px(img, i, 0, halo); _px(img, i, s - 1, halo)
		_px(img, 0, i, halo); _px(img, s - 1, i, halo)
	for i: int in range(1, s - 1):
		_px(img, i, 1, GLOW_2); _px(img, 1, i, GLOW_2)
		_px(img, i, s - 2, GLOW_1); _px(img, s - 2, i, GLOW_1)
	for i: int in range(2, s - 2):
		_px(img, i, 2, BRONZE_1); _px(img, 2, i, BRONZE_1)
		_px(img, i, s - 3, BRONZE_0); _px(img, s - 3, i, BRONZE_0)
	for i: int in range(3, s - 3):
		_px(img, i, 3, IRON_3)
	for c: Vector2i in [Vector2i(0, 0), Vector2i(s - 1, 0), Vector2i(0, s - 1), Vector2i(s - 1, s - 1)]:
		_px(img, c.x, c.y, Color(0, 0, 0, 0))
	return img


## 시간 아이콘 16x16: 청동 틀의 모래시계 (묶음에 모래시계가 없어 직접 그렸다).
func _hourglass() -> Image:
	var rows: PackedStringArray = [
		"................",
		"...0000000000...",
		"...0332222210...",
		"....0......0....",
		"....0ssssss0....",
		".....0ssss0.....",
		"......0ss0......",
		".......00.......",
		"......0.s0......",
		".....0..s.0.....",
		"....0...s..0....",
		"....0.sssss0....",
		"....0ssssss0....",
		"...0332222210...",
		"...0000000000...",
		"................",
	]
	var colors: Dictionary = {
		"0": BRONZE_0, "1": BRONZE_1, "2": BRONZE_2, "3": BRONZE_3,
		"s": Color("e6c47a"), ".": Color(0, 0, 0, 0),
	}
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in 16:
		for x: int in 16:
			img.set_pixel(x, y, colors[rows[y][x]])
	# 유리 안쪽은 옅은 쇠빛
	for y: int in range(3, 13):
		for x: int in range(4, 12):
			if rows[y][x] == ".":
				var inside: bool = rows[y].substr(0, x).contains("0") and rows[y].substr(x).contains("0")
				if inside:
					img.set_pixel(x, y, Color(0.75, 0.8, 0.85, 0.22))
	return img


func _px(img: Image, x: int, y: int, c: Color) -> void:
	img.set_pixel(x, y, c)
