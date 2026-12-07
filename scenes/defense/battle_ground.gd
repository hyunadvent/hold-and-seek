class_name BattleGround
## 디펜스 들판 바닥 (docs/art/defense_battlefield.md 4-2의 1번). 처음 한 번 그림(Image)으로 구워 두고 그대로 그린다.
##  - 노이즈로 짓밟힌 풀과 흙 덩어리를 크게 나눈다. 몬스터가 숲 길(FortressArt.FOREST_PATHS)에서 내려오는 곳은 흙과 진흙이 많다.
##  - 색은 문서 3장의 풀·흙 경사 5색에 맞춰 4x4 디더로 찍는다 (도트처럼 보이게).
##  - 성벽 바로 앞(SHADE_HEIGHT)은 성벽 쪽으로 갈수록 어두워진다.
##  - 작은 돌, 풀 포기, 진흙 웅덩이, 바퀴 자국을 씨앗값으로 고정해 흩뿌린다 (대비를 낮게).
## 도트 작업 세션의 바닥 타일·데칼이 오면 그 그림으로 바꾼다. 값은 모두 [임시].

const TOP: int = 0
const SEED: int = 7319

const GRASS: Array[Color] = [Color("232a1c"), Color("323d24"), Color("45512c"), Color("5a6535"), Color("727a45")]
const DIRT: Array[Color] = [Color("211a16"), Color("33271f"), Color("4a3a2b"), Color("64503a"), Color("7e6a4e")]
const MUD: Color = Color("2a211c")
## 성벽 앞 그늘: 높이(px)와 가장 어두울 때 비율.
const SHADE_HEIGHT: float = 80.0
const SHADE_MAX: float = 0.3
## 바닥 밝기 기본값 (경사 안의 자리, 0~1). 낮을수록 어둡다.
const BASE_LIGHT: float = 0.72

const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _texture: ImageTexture = null


static func get_texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(_bake())
	return _texture


## 몬스터 길(흙)이 얼마나 가까운지 (0~1). 숲 길이 숲 가장자리에서 그대로 아래로 이어지고 아래로 갈수록 넓어진다.
static func _path_weight(x: float, y: float) -> float:
	var best: float = 0.0
	for path: Vector2 in FortressArt.FOREST_PATHS:
		var edge_y: float = FortressArt.forest_edge_y(path.x)
		var px: float = FortressArt.forest_path_x(path, minf(y, edge_y))
		if y > edge_y:
			# 가장자리 아래로는 기울기를 줄이며 성벽 쪽으로 내려온다.
			px += path.y * 0.35 * (edge_y - y) + 6.0 * sin(y * 0.045 + path.x)
		var down: float = maxf(y - edge_y, 0.0)
		var half: float = 7.0 + down * 0.09
		var d: float = absf(x - px) / half
		best = maxf(best, clampf(1.0 - d, 0.0, 1.0))
	return best


static func _bake() -> Image:
	var width: int = Battlefield.SCREEN_WIDTH
	var height: int = Battlefield.WALL_TOP - TOP
	var image: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	var big: FastNoiseLite = FastNoiseLite.new()
	big.seed = SEED
	big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	big.frequency = 0.012
	big.fractal_octaves = 3
	var fine: FastNoiseLite = FastNoiseLite.new()
	fine.seed = SEED + 1
	fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fine.frequency = 0.09
	fine.fractal_octaves = 2
	var light_noise: FastNoiseLite = FastNoiseLite.new()
	light_noise.seed = SEED + 2
	light_noise.frequency = 0.02
	for y: int in height:
		var wy: float = y + TOP
		var shade: float = clampf((wy - (Battlefield.WALL_TOP - SHADE_HEIGHT)) / SHADE_HEIGHT, 0.0, 1.0)
		shade = shade * shade * SHADE_MAX
		for x: int in width:
			var n: float = big.get_noise_2d(x, wy)
			var f: float = fine.get_noise_2d(x, wy)
			# 흙 비율: 큰 덩어리 + 몬스터 길. 0.5를 넘으면 흙.
			var dirt: float = 0.3 + n * 0.5 + _path_weight(x, wy) * 0.5 + f * 0.12
			var is_dirt: bool = dirt > 0.5
			var mud: bool = is_dirt and dirt > 1.02 and f > 0.05
			# 경사 안의 밝기: 기본 + 큰 빛 얼룩 + 고운 결 - 성벽 앞 그늘.
			var light: float = BASE_LIGHT + light_noise.get_noise_2d(x, wy) * 0.16 + f * 0.14 - shade
			if is_dirt and dirt < 0.56:
				# 풀과 흙의 경계는 조금 어둡다 (짓밟힌 가장자리).
				light -= 0.12
			var threshold: float = (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0 - 0.5
			var ramp: Array[Color] = DIRT if is_dirt else GRASS
			var level: float = clampf(light * (ramp.size() - 1) + threshold * 0.6, 0.0, ramp.size() - 1)
			var color: Color = ramp[int(level)]
			if mud:
				color = MUD if threshold > -0.2 else DIRT[1]
			image.set_pixel(x, y, color)
	_scatter(image, height)
	return image


## 흩뿌리는 장식: 씨앗값으로 고정한다. 모두 바탕과 대비가 낮다.
static func _scatter(image: Image, height: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED + 10
	var width: int = image.get_width()
	# 바퀴 자국: 몬스터 길 몇 곳에 평행한 두 줄 (어두운 흙).
	for k: int in [1, 3, 5]:
		var path: Vector2 = FortressArt.FOREST_PATHS[k]
		var offset: float = rng.randf_range(-6.0, 6.0)
		for y: int in range(int(FortressArt.forest_edge_y(path.x)) + 8 - TOP, height - 6):
			var wy: float = y + TOP
			var base_x: float = FortressArt.forest_path_x(path, FortressArt.forest_edge_y(path.x))
			base_x += path.y * 0.35 * (FortressArt.forest_edge_y(path.x) - wy) + 6.0 * sin(wy * 0.045 + path.x) + offset
			for side: float in [-3.0, 3.0]:
				var x: int = int(roundf(base_x + side))
				if x >= 0 and x < width and (y * 7 + k) % 9 != 0:
					image.set_pixel(x, y, image.get_pixel(x, y).darkened(0.22))
	# 탄 자리: 연기 기둥(BattleAtmosphere.SMOKE_SOURCES)이 오르는 곳의 그을린 땅 (그을음 #141216).
	for source: Vector2 in BattleAtmosphere.SMOKE_SOURCES:
		for dy: int in range(-6, 7):
			for dx: int in range(-12, 13):
				var x: int = int(source.x) + dx
				var y: int = int(source.y) + dy - TOP
				if x < 0 or x >= width or y < 0 or y >= height:
					continue
				var r: float = Vector2(dx / 12.0, dy / 6.0).length() + rng.randf_range(-0.15, 0.15)
				if r < 1.0:
					image.set_pixel(x, y, image.get_pixel(x, y).lerp(Color("141216"), 0.55 * (1.0 - r * 0.6)))
	# 작은 돌과 자갈.
	for i: int in 260:
		var x: int = rng.randi_range(1, width - 3)
		var y: int = rng.randi_range(2, height - 3)
		var base: Color = image.get_pixel(x, y)
		image.set_pixel(x, y, base.lightened(0.16))
		image.set_pixel(x + 1, y, base.lightened(0.08))
		image.set_pixel(x, y + 1, base.darkened(0.25))
		if i % 3 == 0:
			image.set_pixel(x + 1, y + 1, base.darkened(0.25))
	# 풀 포기: 풀 위에 세로 2~3px 밝은 줄 두세 개.
	for i: int in 700:
		var x: int = rng.randi_range(1, width - 6)
		var y: int = rng.randi_range(4, height - 2)
		var base: Color = image.get_pixel(x, y)
		if base.g <= base.r:
			continue
		var tip: Color = GRASS[3] if rng.randf() < 0.7 else GRASS[4]
		for j: int in rng.randi_range(2, 3):
			var h: int = rng.randi_range(2, 3)
			for k: int in h:
				image.set_pixel(x + j * 2 - 1 + (1 if k == h - 1 and j == 0 else 0), y - k, tip if k == h - 1 else GRASS[2])
