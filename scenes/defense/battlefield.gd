class_name Battlefield
extends Node2D
## 디펜스 전장 그림(성채 타일, FortressArt)과 영웅의 위치.
## 좌표는 모두 640x360 기준이다.
##
## 영웅은 성벽 위 자기 자리에 서 있고, 양쪽 끝 사다리로 성벽 앞(전장)에 내려갈 수 있다.
## 내려가거나 올라가는 동안 크기가 점점 바뀌고, 전장에서는 작게(기본 1/2) 보인다.

const TILE: int = 16
const SCREEN_WIDTH: int = 640

# 세로 배치 (위에서 아래로). HUD(0~24)와 스킬바(304~360)는 UI가 덮는다.
const FOREST_TOP: int = 24
const FIELD_TOP: int = 88
const WALL_TOP: int = 248
const WALL_BOTTOM: int = 304

# 성벽 위 영웅 자리: 영웅 수(1~5)에 상관없이 화면 정가운데(320)를 기준으로 좌우 대칭으로 선다.
# 간격은 스킬바 묶음 너비(104)와 같아서, 각 영웅이 자기 스킬바 묶음 바로 위에 온다.
const HERO_CENTER_X: int = 320
const HERO_SPACING: int = 104
## 성벽 위 영웅 자리 칸 수.
const SLOT_COUNT: int = 5
## 영웅이 걸어갈 수 있는 성벽 좌우 끝 여유(px).
const HERO_EDGE_MARGIN: float = 10.0
## 바닥의 원이 화면에서 보이는 세로 비율 [임시]: 비스듬히 내려다보는 화면이라 바닥 그림(그을음 26x15, 발밑 그림자)처럼 세로가 납작하다.
## 원형 스킬(범위 피해, 도발, 사거리)의 판정과 그림이 이 타원이다 (SkillCaster.ground_squash).
const GROUND_SQUASH: float = 0.55
## 영웅 발 위치의 높이: 성벽 위 통로 / 성벽 바로 앞 전장.
const WALL_FEET_Y: float = WALL_BOTTOM - 12
const FIELD_FEET_Y: float = WALL_TOP - 2
## 전장에서 영웅이 걸어갈 수 있는 가장 위쪽 발 높이.
const FIELD_FEET_MIN_Y: float = FIELD_TOP + 16
## 전장 영웅이 보루 앞을 지날 때 재는 몸 반 너비 (보루 돌 위에 서지 않게). [임시]
const FIELD_HERO_HALF_WIDTH: float = 8.0
## 사다리: 성벽 양쪽 끝(모서리 탑 바로 안쪽). 성벽 앞 전장에서 성벽 위 통로까지 걸쳐 있다.
## (처음 14, 626이었는데 사각형 성채의 모서리 탑 자리를 비우려고 안쪽으로 옮겼다. 탐색 맵에서 사다리 칸은 그대로다.)
const LADDER_X: Array[float] = [52.0, 588.0]
const LADDER_HALF_WIDTH: float = 6.0
const LADDER_TOP_Y: float = WALL_TOP - 14
const LADDER_BOTTOM_Y: float = WALL_BOTTOM - 8

const COLOR_HERO_SLOT: Color = Color("3d4a7a")
const COLOR_HERO_SLOT_HEAD: Color = Color("e0c9a6")
const COLOR_HERO_DOWN: Color = Color("55555f")
const COLOR_MOVE_SELECT: Color = Color(0.45, 0.9, 1.0)

# 영웅이 살아 있는 듯 보이게 하는 제자리 움직임 (연출 값).
const HERO_WANDER_RANGE: float = 6.0      # 자리에서 좌우로 벗어나는 최대 거리(px)
const HERO_WANDER_SPEED: float = 10.0     # 좌우로 걷는 속도(px/초)
const HERO_AIM_HOLD: float = 0.5          # 공격·스킬 때 겨눈 쪽을 보는 시간(초) [임시]
const HERO_WAIT_MIN: float = 0.6          # 다음 움직임까지 쉬는 시간(초)
const HERO_WAIT_MAX: float = 3.0
const HERO_BREATH_PERIOD: float = 1.4     # 숨쉬기 한 번 주기(초)
## 영웅 스프라이트 1픽셀을 성벽 위에서 화면 몇 픽셀로 그리는지 (몸 약 18px → 36px로, 영웅 높이 32px에 맞춘다).
## 성벽 앞(전장)에서는 크기 배율(기본 1/2)을 곱해 1배가 된다.
const HERO_SPRITE_SCALE: float = 2.0
## 영웅 발밑 그림자 가로 반지름 (크기 배율 1일 때, [임시]).
const HERO_SHADOW_HALF_WIDTH: float = 10.0

## 영웅이 어디에 있는지.
## WALL: 성벽 위 (자기 자리, 근접 쫓기, 돌아오기) / TO_LADDER: 성벽 위를 뛰어 사다리로 가는 중
## DESCEND: 사다리로 내려가는 중 / FIELD: 성벽 앞 전장 / FIELD_TO_LADDER: 전장에서 사다리로 가는 중
## ASCEND: 사다리로 올라가는 중
enum HeroMode { WALL, TO_LADDER, DESCEND, FIELD, FIELD_TO_LADDER, ASCEND }


var _hero_count: int = 0
## 영웅이 살아 있는지. 쓰러진 영웅은 회색으로 누워 있다.
var _hero_alive: Array[bool] = []
## 영웅마다 옷 색 (영웅 데이터의 color). 없으면 기본 색.
var _hero_colors: Array[Color] = []
## 영웅마다 성벽 위 자기 자리(가로 중심). 비어 있으면 영웅 수에 맞춰 가운데 기준 좌우 대칭으로 선다.
var _hero_home_x: Array[float] = []
var _hero_mode: Array[HeroMode] = []
## 영웅 발 위치(아래쪽 가운데)와 크기 배율.
var _hero_pos: Array[Vector2] = []
var _hero_scale: Array[float] = []
## 오르내리기 진행도(0~1)와 쓰는 사다리 번호.
var _hero_climb: Array[float] = []
var _hero_ladder: Array[int] = []
## 전장에서 걸어갈 곳 (없으면 NAN).
var _hero_field_goal: Array[Vector2] = []
## 성벽 위: 자기 자리에서 벗어난 거리, 쫓아가는 x (쫓지 않으면 NAN), 돌아오는 중인지, 걷는 속도(px/초).
var _hero_offset: Array[float] = []
var _hero_chase_x: Array[float] = []
var _hero_returning: Array[bool] = []
var _hero_move_speed: Array[float] = []
var _hero_target: Array[float] = []
var _hero_wait: Array[float] = []
var _hero_breath: Array[float] = []
## 영웅 스프라이트 (없으면 null, 임시 그림). 걷는 중인지, 바라보는 방향(HeroSprite 방향 이름), 지난 화면의 발 위치.
var _hero_frames: Array[SpriteFrames] = []
var _hero_walking: Array[bool] = []
var _hero_dir: Array[String] = []
var _hero_prev_pos: Array[Vector2] = []
## 공격·스킬 때 바라볼 방향(겨눈 쪽)과 그 방향을 지키는 남은 시간(초). 걷기·제자리 움직임보다 먼저다.
var _hero_aim: Array[Vector2] = []
var _hero_aim_left: Array[float] = []
## 속박 (보스 스킬): 남은 시간(초)과 걸린 뒤 흐른 시간. 남은 시간이 있으면 전장에서 걷지 못한다 (공격·스킬은 한다).
var _hero_root_left: Array[float] = []
var _hero_root_age: Array[float] = []
## 2D 조명 시험 (BattleLighting).
var lighting: BattleLighting
## 영웅을 그리는 층 (전장 첫 자식).
var _hero_layer: Node2D
var _root_layer: Node2D
## 영웅 상태(공격·스킬·쓰러짐 동작)를 읽어 오는 곳. 디펜스 화면이 정해 준다.
var squad: HeroSquad

## 사다리 이동 규칙 (HeroRules에서 받는다).
var _run_speed: float = 100.0
## 성벽 아래(전장)에서 걷는 속도 = 달리기 속도 x 이 값 (사용자 요청: 30% 느리게). 성벽 위와 사다리는 그대로. [임시]
const FIELD_SPEED_RATE: float = 0.7
var _climb_time: float = 2.0
var _field_scale: float = 0.5
## 옮기려고 고른 영웅 (없으면 -1). 테두리와 사다리를 강조해서 그린다.
var _move_selected: int = -1
var _time: float = 0.0
## 낡은 성채(튜토리얼 성채)에서 하는 디펜스면 성벽을 낡고 부서진 그림으로 그린다 (탐색 맵과 같게).
var ruined_fortress: bool = false:
	set(value):
		ruined_fortress = value
		BattleGrade.set_fortress(self, value)
		queue_redraw()


## 전투 흔적 (사용자 요청 "실제 전장", docs/art/defense_battlefield.md 4-2의 5번, 값은 [임시]).
## 핏자국: 쓰러진 자리에 남는다. 60초에 걸쳐 0.55까지 옅어지고, BLOOD_MAX를 넘으면 가장 오래된 것부터 3초에 걸쳐 사라진다.
## 박힌 화살: 목표가 먼저 쓰러진 화살이 땅에 박혀 6초 남고 2초에 걸쳐 사라진다.
const BLOOD_MAX: int = 120
const BLOOD_DIM_TIME: float = 60.0
const BLOOD_DIM_TO: float = 0.55
const BLOOD_REMOVE_TIME: float = 3.0
const ARROW_MAX: int = 40
const ARROW_STAY: float = 6.0
const ARROW_FADE: float = 2.0
var _blood_pos: Array[Vector2] = []
var _blood_variant: Array[int] = []
var _blood_age: Array[float] = []
## 사라지는 중인 핏자국의 남은 시간 (사라지지 않는 중이면 -1).
var _blood_removing: Array[float] = []
var _arrow_pos: Array[Vector2] = []
var _arrow_dir: Array[Vector2] = []
var _arrow_age: Array[float] = []


## 화면 흔들림 (사용자 요청 "실제 전장", 4-2의 7번, [임시]): 게임 화면(SubViewport)의 그리기 위치를 정수 px로 흔든다.
## 성벽이 맞으면 1px 0.2초 (2초에 한 번까지: 맞는 동안 살짝 흔들리는 느낌만, 사용자 요청), 보스 내려치기는 3px 0.25초.
const SHAKE_WALL_PX: int = 1
const SHAKE_WALL_TIME: float = 0.2
const SHAKE_WALL_COOLDOWN: float = 2.0
const SHAKE_SLAM_PX: int = 3
const SHAKE_SLAM_TIME: float = 0.25
var _shake_px: int = 0
var _shake_left: float = 0.0
var _shake_cooldown: float = 0.0


func _ready() -> void:
	BattleGrade.attach(self)
	BattleGrade.set_fortress(self, ruined_fortress)
	add_child(BattleAtmosphere.new())
	# 2D 조명 시험 (F10, `-- --lighting=off`). [임시]
	lighting = BattleLighting.new()
	add_child(lighting)
	_hero_layer = Node2D.new()
	_hero_layer.name = "HeroLayer"
	_hero_layer.draw.connect(func() -> void: _draw_heroes(_hero_layer))
	add_child(_hero_layer)
	move_child(_hero_layer, 0)
	# 속박 사슬 고리는 몬스터에 가려지지 않게 몬스터 층 위에 그린다.
	_root_layer = Node2D.new()
	_root_layer.z_index = 1
	_root_layer.draw.connect(func() -> void: _draw_root_marks(_root_layer))
	add_child(_root_layer)


## 성벽이 맞았다 (몬스터 기본 공격). 자주 오므로 잠깐 쉬었다가만 흔든다.
func shake_wall_hit() -> void:
	if _shake_cooldown > 0.0:
		return
	_shake_cooldown = SHAKE_WALL_COOLDOWN
	shake(SHAKE_WALL_PX, SHAKE_WALL_TIME)


func shake(px: int, time: float) -> void:
	if px >= _shake_px or _shake_left <= 0.0:
		_shake_px = px
		_shake_left = maxf(_shake_left, time)


func _update_shake(delta: float) -> void:
	_shake_cooldown = maxf(_shake_cooldown - delta, 0.0)
	var viewport: Viewport = get_viewport()
	if viewport == null or not (viewport is SubViewport):
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var offset: Vector2 = Vector2(randi_range(-_shake_px, _shake_px), randi_range(-_shake_px, _shake_px))
		if _shake_left <= 0.0:
			offset = Vector2.ZERO
			_shake_px = 0
		viewport.canvas_transform = Transform2D(0.0, offset)


func add_blood(feet: Vector2, count: int = 1) -> void:
	if feet.y >= FortressArt.wall_front_y(feet.x) - 2 or FortressArt.is_in_forest(feet):
		return
	for k: int in count:
		var offset: Vector2 = Vector2.ZERO if k == 0 else Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 4.0))
		_blood_pos.append((feet + offset + Vector2(0, -1)).round())
		_blood_variant.append(randi() % BattleFx.BLOOD_VARIANTS)
		_blood_age.append(0.0)
		_blood_removing.append(-1.0)
	# 너무 많으면 가장 오래된 것부터 사라지게 한다.
	var alive: int = 0
	for t: float in _blood_removing:
		if t < 0.0:
			alive += 1
	var i: int = 0
	while alive > BLOOD_MAX and i < _blood_removing.size():
		if _blood_removing[i] < 0.0:
			_blood_removing[i] = BLOOD_REMOVE_TIME
			alive -= 1
		i += 1


func add_stuck_arrow(point: Vector2, direction: Vector2) -> void:
	if point.y < FIELD_TOP or point.y >= FortressArt.wall_front_y(point.x) - 2 or FortressArt.is_in_forest(point):
		return
	if _arrow_pos.size() >= ARROW_MAX:
		_arrow_pos.pop_front()
		_arrow_dir.pop_front()
		_arrow_age.pop_front()
	_arrow_pos.append(point.round())
	_arrow_dir.append(direction.normalized())
	_arrow_age.append(0.0)


## 그을린 자국 (메테오 스크롤이 떨어진 자리, 사용자 요청) [임시]: 범위만큼 땅이 검게 탄다 (가장자리는 들쭉날쭉, 진하기 4단계).
## 처음 SCORCH_GLOW_TIME초는 가운데 불씨가 붉게 빛나다 식고, SCORCH_DIM_TIME초에 걸쳐 SCORCH_DIM_TO까지 옅어진다.
## SCORCH_MAX를 넘으면 가장 오래된 것부터 지운다. 숲과 성벽 쪽 픽셀은 그리지 않는다.
const SCORCH_MAX: int = 6
const SCORCH_GLOW_TIME: float = 3.0
const SCORCH_DIM_TIME: float = 45.0
const SCORCH_DIM_TO: float = 0.5
const SCORCH_DARK: Color = Color("1a120c")
const SCORCH_BROWN: Color = Color("2e2014")
const SCORCH_EMBER: Color = Color("e2672a")
const SCORCH_EMBER_HOT: Color = Color("f5a547")
const SCORCH_EMBER_DIM: Color = Color("80221f")
## {char: 탄 자국 그림, glow: 불씨 그림, pos: 그림 왼쪽 위, age: 지난 시간}
var _scorches: Array[Dictionary] = []


## squash: 바닥의 원이 화면에서 보이는 세로 비율 (스킬 범위와 같은 타원).
func add_scorch(center: Vector2, radius: float, squash: float = 1.0) -> void:
	var r: int = ceili(radius)
	var side: int = r * 2 + 1
	var char_image: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var glow_image: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = randi()
	noise.frequency = 0.09
	var origin: Vector2 = center.round() - Vector2(r, r)
	for y: int in side:
		for x: int in side:
			var offset: Vector2 = Vector2(x - r, (y - r) / maxf(squash, 0.01))
			var d: float = offset.length() / maxf(radius, 1.0)
			if d >= 1.25:
				continue
			var edge: float = d + noise.get_noise_2d(x, y) * 0.22
			if edge >= 1.0:
				continue
			var world: Vector2 = origin + Vector2(x, y)
			if world.y >= FortressArt.wall_front_y(world.x) - 1.0 or FortressArt.is_in_forest(world):
				continue
			var alpha: float = 0.8 if edge < 0.45 else (0.62 if edge < 0.7 else (0.42 if edge < 0.88 else 0.22))
			char_image.set_pixel(x, y, Color(SCORCH_DARK if edge < 0.7 else SCORCH_BROWN, alpha))
			# 불씨: 가운데 쪽에 듬성듬성 (픽셀마다 정해진 값으로 골라 깜빡이지 않게).
			var h: int = absi(hash(Vector2i(x, y) + Vector2i(noise.seed, 0))) % 100
			if edge < 0.3 and h < 22:
				glow_image.set_pixel(x, y, SCORCH_EMBER_HOT)
			elif edge < 0.55 and h < 12:
				glow_image.set_pixel(x, y, SCORCH_EMBER)
			elif edge < 0.4:
				glow_image.set_pixel(x, y, Color(SCORCH_EMBER_DIM, 0.4))
	_scorches.append({"char": ImageTexture.create_from_image(char_image),
			"glow": ImageTexture.create_from_image(glow_image), "pos": origin, "age": 0.0})
	while _scorches.size() > SCORCH_MAX:
		_scorches.pop_front()


func _draw_scorches() -> void:
	for scorch: Dictionary in _scorches:
		var age: float = scorch["age"]
		var alpha: float = lerpf(1.0, SCORCH_DIM_TO, clampf(age / SCORCH_DIM_TIME, 0.0, 1.0))
		draw_texture(scorch["char"], scorch["pos"], Color(1, 1, 1, alpha))
		if age < SCORCH_GLOW_TIME:
			# 식어 가는 불씨: 점점 옅어지며 조금 일렁인다.
			var glow: float = (1.0 - age / SCORCH_GLOW_TIME) * (0.8 + 0.2 * sin(age * 18.0))
			draw_texture(scorch["glow"], scorch["pos"], Color(1, 1, 1, glow))


func _update_scars(delta: float) -> void:
	for scorch: Dictionary in _scorches:
		scorch["age"] = float(scorch["age"]) + delta
	var i: int = _blood_pos.size() - 1
	while i >= 0:
		_blood_age[i] += delta
		if _blood_removing[i] >= 0.0:
			_blood_removing[i] -= delta
			if _blood_removing[i] <= 0.0:
				_blood_pos.remove_at(i)
				_blood_variant.remove_at(i)
				_blood_age.remove_at(i)
				_blood_removing.remove_at(i)
		i -= 1
	i = _arrow_pos.size() - 1
	while i >= 0:
		_arrow_age[i] += delta
		if _arrow_age[i] >= ARROW_STAY + ARROW_FADE:
			_arrow_pos.remove_at(i)
			_arrow_dir.remove_at(i)
			_arrow_age.remove_at(i)
		i -= 1


func _draw_scars() -> void:
	_draw_scorches()
	for i: int in _blood_pos.size():
		var alpha: float = lerpf(1.0, BLOOD_DIM_TO, clampf(_blood_age[i] / BLOOD_DIM_TIME, 0.0, 1.0))
		if _blood_removing[i] >= 0.0:
			alpha *= _blood_removing[i] / BLOOD_REMOVE_TIME
		# 도트 작업 세션의 피 장식 세 가지(변형 번호의 홀짝으로 좌우 뒤집기).
		var variant: int = _blood_variant[i]
		_draw_decal(BLOOD_DECALS[variant % BLOOD_DECALS.size()], _blood_pos[i], variant % 2 == 1, alpha)
	# 박힌 화살 (장식 arrow_stuck, 기준점이 땅에 꽂힌 끝): 날아온 쪽으로 기울게 좌우를 정한다.
	for i: int in _arrow_pos.size():
		var alpha: float = clampf((ARROW_STAY + ARROW_FADE - _arrow_age[i]) / ARROW_FADE, 0.0, 1.0)
		_draw_decal("arrow_stuck", _arrow_pos[i], _arrow_dir[i].x < 0.0, alpha)


const BLOOD_DECALS: Array[String] = ["blood_splat", "blood_drops", "blood_smear"]


## 바닥 장식 그림 하나 (BattleGround.DECALS, 기준점을 point에). flip이면 좌우를 뒤집는다 (돌리지는 않는다).
func _draw_decal(name: String, point: Vector2, flip: bool, alpha: float) -> void:
	var info: Dictionary = BattleGround.get_decals().get(name, {})
	if info.is_empty():
		return
	var rect: Rect2i = info["rect"]
	var origin: Vector2 = info["origin"]
	var size: Vector2 = Vector2(rect.size)
	if flip:
		draw_texture_rect_region(BattleGround.DECALS, Rect2((point - Vector2(size.x - origin.x, origin.y)).round() + Vector2(size.x, 0), Vector2(-size.x, size.y)),
				Rect2(rect), Color(1, 1, 1, alpha))
	else:
		draw_texture_rect_region(BattleGround.DECALS, Rect2((point - origin).round(), size), Rect2(rect), Color(1, 1, 1, alpha))


## F9: 색 보정 켜고 끄기 (전후 비교용).
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
		BattleGrade.toggle(self)


## 성벽 위에 세울 영웅 수를 정한다 (1~5명).
func set_hero_count(count: int) -> void:
	_hero_count = count
	for list: Array in [_hero_alive, _hero_mode, _hero_pos, _hero_scale, _hero_climb, _hero_ladder,
			_hero_field_goal, _hero_offset, _hero_chase_x, _hero_returning, _hero_move_speed,
			_hero_target, _hero_wait, _hero_breath, _hero_walking, _hero_dir, _hero_prev_pos, _hero_aim, _hero_aim_left,
			_hero_root_left, _hero_root_age]:
		list.clear()
	for i: int in count:
		_hero_alive.append(true)
		_hero_mode.append(HeroMode.WALL)
		_hero_pos.append(Vector2(get_hero_x(i), WALL_FEET_Y))
		_hero_scale.append(1.0)
		_hero_climb.append(0.0)
		_hero_ladder.append(0)
		_hero_field_goal.append(Vector2(NAN, NAN))
		_hero_offset.append(0.0)
		_hero_chase_x.append(NAN)
		_hero_returning.append(false)
		_hero_move_speed.append(0.0)
		_hero_target.append(0.0)
		_hero_wait.append(randf_range(0.0, HERO_WAIT_MAX))
		_hero_breath.append(randf_range(0.0, HERO_BREATH_PERIOD))
		_hero_walking.append(false)
		_hero_dir.append("back")
		_hero_prev_pos.append(_hero_pos[i])
		_hero_aim.append(Vector2.ZERO)
		_hero_aim_left.append(0.0)
		_hero_root_left.append(0.0)
		_hero_root_age.append(0.0)
	queue_redraw()


## 사다리로 오르내리는 규칙. run_speed는 px/초.
func set_movement_rules(run_speed: float, climb_time: float, field_scale: float) -> void:
	_run_speed = run_speed
	_climb_time = maxf(climb_time, 0.01)
	_field_scale = field_scale


func set_hero_colors(colors: Array[Color]) -> void:
	_hero_colors = colors
	queue_redraw()


func set_hero_frames(frames: Array[SpriteFrames]) -> void:
	_hero_frames = frames
	queue_redraw()


func set_hero_alive(i: int, alive: bool) -> void:
	_hero_alive[i] = alive
	queue_redraw()


func set_move_selected(i: int) -> void:
	_move_selected = i
	queue_redraw()


## 성벽 위 자리 칸(0~4)의 가로 중심. 5칸이 가운데 기준 좌우 대칭으로 있다.
static func slot_x(slot: int) -> float:
	return HERO_CENTER_X + (slot - (SLOT_COUNT - 1) * 0.5) * HERO_SPACING


## 영웅마다 자리를 정한다 (배치 단계에서 고른 자리의 가로 중심).
func set_hero_homes(xs: Array[float]) -> void:
	_hero_home_x = xs
	for i: int in mini(_hero_count, xs.size()):
		_hero_pos[i] = Vector2(xs[i], WALL_FEET_Y)
	queue_redraw()


## i번째 영웅의 성벽 위 자기 자리(가로 중심).
func get_hero_x(i: int) -> float:
	if i < _hero_home_x.size():
		return _hero_home_x[i]
	return HERO_CENTER_X + (i - (_hero_count - 1) * 0.5) * HERO_SPACING


func get_hero_mode(i: int) -> HeroMode:
	return _hero_mode[i]


## 성벽 위에 있는지 (자기 자리, 근접 쫓기, 돌아오기 포함. 사다리로 뛰어가는 중은 아니다).
func is_hero_on_wall(i: int) -> bool:
	return _hero_mode[i] == HeroMode.WALL


## 성벽 앞 전장에 내려가 있는지 (사다리를 오르내리는 중은 아니다).
func is_hero_in_field(i: int) -> bool:
	return _hero_mode[i] == HeroMode.FIELD or _hero_mode[i] == HeroMode.FIELD_TO_LADDER


## 사다리를 오르내리는 중인지.
func is_hero_climbing(i: int) -> bool:
	return _hero_mode[i] == HeroMode.DESCEND or _hero_mode[i] == HeroMode.ASCEND


## i번째 영웅의 몸이 지금 차지하는 사각형 (크기 배율 포함, 640x360 좌표).
func get_hero_body_rect(i: int) -> Rect2:
	var s: float = _hero_scale[i]
	var feet: Vector2 = _hero_pos[i].round()
	return Rect2(feet.x - 10.0 * s, feet.y - 32.0 * s, 20.0 * s, 32.0 * s)


## i번째 영웅 그림을 그리는 발 위치(feet), 바라보는 방향(dir), 그림 배율(scale). 그림 위의 한 점을 화면 좌표로 바꿀 때 쓴다.
func get_hero_sprite_point(i: int) -> Dictionary:
	return { "feet": _hero_pos[i].round(), "dir": _hero_dir[i], "scale": HERO_SPRITE_SCALE * _hero_scale[i] }


## 사다리 k의 영역 (누를 수 있는 곳).
func get_ladder_rect(k: int) -> Rect2:
	return Rect2(LADDER_X[k] - LADDER_HALF_WIDTH - 2.0, LADDER_TOP_Y,
			(LADDER_HALF_WIDTH + 2.0) * 2.0, LADDER_BOTTOM_Y - LADDER_TOP_Y)


## 그 위치의 사다리 번호. 없으면 -1.
func ladder_at_point(point: Vector2) -> int:
	for k: int in LADDER_X.size():
		if get_ladder_rect(k).has_point(point):
			return k
	return -1


## 영웅을 사다리 k로 보낸다. 성벽 위면 뛰어가서 내려가고, 전장이면 걸어가서 올라간다.
## 오르내리는 중이거나 쓰러진 영웅은 받지 않는다. 받았으면 true.
func order_hero_ladder(i: int, k: int) -> bool:
	if not _hero_alive[i] or is_hero_climbing(i) or (is_hero_in_field(i) and is_hero_rooted(i)):
		return false
	_hero_ladder[i] = k
	if is_hero_in_field(i):
		_hero_mode[i] = HeroMode.FIELD_TO_LADDER
	else:
		_hero_mode[i] = HeroMode.TO_LADDER
		_hero_chase_x[i] = NAN
		_hero_returning[i] = false
	return true


## x에 선 전장 영웅의 가장 아래 발 높이: 성벽 바로 앞, 보루 앞이면 보루 앞면 바로 앞 (FortressArt.wall_front_y_span).
static func field_feet_max_y(x: float) -> float:
	return FortressArt.wall_front_y_span(x - FIELD_HERO_HALF_WIDTH, x + FIELD_HERO_HALF_WIDTH) - 2.0


## 전장 영웅이 next로 걸어갈 때 보루 속으로 들어가지 않게 맞춘다 (보루 옆에서 보루 쪽으로 가면 먼저 위로 비켜 간다).
func _clamp_field_feet(i: int, next: Vector2) -> Vector2:
	var max_y: float = field_feet_max_y(next.x)
	if next.y <= max_y:
		return next
	var prev: Vector2 = _hero_pos[i]
	if prev.y > max_y + 0.5:
		return Vector2(prev.x, maxf(max_y, prev.y - absf(next.x - prev.x) - absf(next.y - prev.y)))
	return Vector2(next.x, max_y)


## 전장에 내려가 있는 영웅을 그 위치로 걸어가게 한다. 받았으면 true.
func order_hero_walk(i: int, point: Vector2) -> bool:
	if not _hero_alive[i] or not is_hero_in_field(i):
		return false
	_hero_mode[i] = HeroMode.FIELD
	_hero_field_goal[i] = Vector2(
		clampf(point.x, HERO_EDGE_MARGIN, SCREEN_WIDTH - HERO_EDGE_MARGIN),
		clampf(point.y, FIELD_FEET_MIN_Y, field_feet_max_y(point.x)))
	return true


## 전장에 내려가 있는 영웅을 dir 쪽으로 이번 프레임만큼 걸린다 (방향키). 가던 곳(클릭, 사다리로)은 취소한다. 받았으면 true.
func step_hero_field(i: int, dir: Vector2, delta: float) -> bool:
	if not _hero_alive[i] or not is_hero_in_field(i) or dir == Vector2.ZERO or is_hero_rooted(i):
		return false
	_hero_mode[i] = HeroMode.FIELD
	_hero_field_goal[i] = Vector2(NAN, NAN)
	var next: Vector2 = _hero_pos[i] + dir.normalized() * _run_speed * FIELD_SPEED_RATE * delta
	next.x = clampf(next.x, HERO_EDGE_MARGIN, SCREEN_WIDTH - HERO_EDGE_MARGIN)
	next.y = maxf(next.y, FIELD_FEET_MIN_Y)
	_hero_pos[i] = _clamp_field_feet(i, next)
	return true


## 속박 (보스 스킬): 전장의 영웅을 sec초 동안 걷지 못하게 한다 (클릭·방향키·사다리로 가기 모두). 공격과 스킬은 그대로 쓴다.
## 이미 걸려 있으면 남은 시간을 더 긴 쪽으로 맞춘다.
func root_hero(i: int, sec: float) -> void:
	if i < 0 or i >= _hero_count or not _hero_alive[i] or not is_hero_in_field(i):
		return
	var fresh: bool = _hero_root_left[i] <= 0.0
	if _hero_root_left[i] <= 0.0:
		_hero_root_age[i] = 0.0
	_hero_root_left[i] = maxf(_hero_root_left[i], sec)
	if fresh:
		_light_root(i, sec)


## 속박 사슬 빛 [임시]: 걸리는 순간 보랏빛 번쩍임, 묶인 동안 발밑에 약한 보랏빛 (끝나기 전 0.5초에 옅어진다).
func _light_root(i: int, sec: float) -> void:
	var lights: BattleLighting = BattleLighting.of(self)
	if lights == null:
		return
	var feet: Callable = func() -> Vector2: return to_global(_hero_pos[i])
	lights.flash(feet.call(), ROOT_COLOR, 0.9, 34.0, 0.12)
	lights.add_light(feet.call(), ROOT_COLOR, 0.35, 22.0, sec, 0.0, 1.0, 0.0, self, feet,
		func() -> float: return clampf(_hero_root_left[i] / 0.5, 0.0, 1.0) if _hero_alive[i] else 0.0)


func is_hero_rooted(i: int) -> bool:
	return i >= 0 and i < _hero_count and _hero_root_left[i] > 0.0


## i번째 영웅에게 가장 가까운 사다리 번호 (Tab).
func nearest_ladder(i: int) -> int:
	var best: int = 0
	for k: int in LADDER_X.size():
		if absf(LADDER_X[k] - _hero_pos[i].x) < absf(LADDER_X[best] - _hero_pos[i].x):
			best = k
	return best


## 성벽 위에서 영웅을 x 위치로 걸어가게 한다 (근접 영웅이 성벽에 붙은 몬스터에게 갈 때).
## speed는 px/초. 성벽 위(WALL)에 있을 때만 받는다.
func set_hero_chase(i: int, x: float, speed: float) -> void:
	if _hero_mode[i] != HeroMode.WALL:
		return
	_hero_chase_x[i] = clampf(x, HERO_EDGE_MARGIN, SCREEN_WIDTH - HERO_EDGE_MARGIN)
	_hero_move_speed[i] = speed


## 쫓기를 멈추고 자기 자리로 걸어 돌아가게 한다.
func clear_hero_chase(i: int) -> void:
	if not is_nan(_hero_chase_x[i]):
		_hero_chase_x[i] = NAN
		_hero_returning[i] = true


## 영웅이 성벽 위 자기 자리를 떠나 있는지.
func is_hero_away(i: int) -> bool:
	return _hero_mode[i] != HeroMode.WALL or not is_nan(_hero_chase_x[i]) or _hero_returning[i]


func _process(delta: float) -> void:
	_time += delta
	_update_scars(delta)
	_update_shake(delta)
	for i: int in _hero_count:
		if not _hero_alive[i]:
			continue
		_hero_breath[i] = fmod(_hero_breath[i] + delta, HERO_BREATH_PERIOD)
		match _hero_mode[i]:
			HeroMode.WALL:
				_update_on_wall(i, delta)
			HeroMode.TO_LADDER:
				var goal: Vector2 = Vector2(LADDER_X[_hero_ladder[i]], WALL_FEET_Y)
				_hero_pos[i] = _hero_pos[i].move_toward(goal, _run_speed * delta)
				if _hero_pos[i].is_equal_approx(goal):
					_hero_mode[i] = HeroMode.DESCEND
					_hero_climb[i] = 0.0
			HeroMode.DESCEND:
				_update_climb(i, delta, true)
			HeroMode.FIELD:
				if not is_nan(_hero_field_goal[i].x) and not is_hero_rooted(i):
					_hero_pos[i] = _clamp_field_feet(i, _hero_pos[i].move_toward(_hero_field_goal[i], _run_speed * FIELD_SPEED_RATE * delta))
					if _hero_pos[i].is_equal_approx(_hero_field_goal[i]):
						_hero_field_goal[i] = Vector2(NAN, NAN)
			HeroMode.FIELD_TO_LADDER:
				var goal: Vector2 = Vector2(LADDER_X[_hero_ladder[i]], FIELD_FEET_Y)
				if not is_hero_rooted(i):
					_hero_pos[i] = _hero_pos[i].move_toward(goal, _run_speed * FIELD_SPEED_RATE * delta)
				if _hero_pos[i].is_equal_approx(goal):
					_hero_mode[i] = HeroMode.ASCEND
					_hero_climb[i] = 0.0
			HeroMode.ASCEND:
				_update_climb(i, delta, false)
		_hero_aim_left[i] = maxf(_hero_aim_left[i] - delta, 0.0)
		_hero_root_left[i] = maxf(_hero_root_left[i] - delta, 0.0)
		_hero_root_age[i] += delta
		_update_facing(i)
	queue_redraw()


## 공격·스킬을 쓸 때 aim 쪽(겨눈 쪽)을 HERO_AIM_HOLD초 동안 본다 (HeroSquad.play_action이 부른다).
func set_hero_aim(i: int, aim: Vector2) -> void:
	if i < 0 or i >= _hero_count or aim == Vector2.ZERO:
		return
	_hero_aim[i] = aim
	_hero_aim_left[i] = HERO_AIM_HOLD
	_hero_dir[i] = HeroSprite.dir_name(aim)


## 바라보는 방향. 사다리는 뒷모습, 공격·스킬 중에는 겨눈 쪽, 쫓거나 옮겨 갈 때는 걷는 쪽,
## 그 밖(제자리 움직임 포함)에는 몬스터 쪽(위)을 본다. 제자리에서 좌우로 조금씩 움직일 때 옆으로 돌아서면
## 몬스터를 등지고 두리번거리는 것처럼 보여서, 그때는 위를 본 채 옆걸음한다.
func _update_facing(i: int) -> void:
	var step: Vector2 = _hero_pos[i] - _hero_prev_pos[i]
	_hero_prev_pos[i] = _hero_pos[i]
	_hero_walking[i] = step.length_squared() > 0.0001
	if is_hero_climbing(i):
		_hero_dir[i] = "back"
	elif _hero_aim_left[i] > 0.0:
		_hero_dir[i] = HeroSprite.dir_name(_hero_aim[i])
	elif _hero_walking[i] and _is_purposeful_walk(i):
		_hero_dir[i] = HeroSprite.dir_name(step)
	else:
		_hero_dir[i] = "back"


## 제자리 움직임이 아니라 어딘가로 가는 걸음인지 (쫓기, 돌아오기, 사다리로, 전장에서 옮겨 가기).
func _is_purposeful_walk(i: int) -> bool:
	if _hero_mode[i] != HeroMode.WALL:
		return true
	return not is_nan(_hero_chase_x[i]) or _hero_returning[i]


## 사다리 오르내리기: _climb_time초 동안 위치와 크기가 바뀐다.
func _update_climb(i: int, delta: float, down: bool) -> void:
	_hero_climb[i] = minf(_hero_climb[i] + delta / _climb_time, 1.0)
	var t: float = _hero_climb[i] if down else 1.0 - _hero_climb[i]
	var x: float = LADDER_X[_hero_ladder[i]]
	_hero_pos[i] = Vector2(x, lerpf(WALL_FEET_Y, FIELD_FEET_Y, t))
	_hero_scale[i] = lerpf(1.0, _field_scale, t)
	if _hero_climb[i] < 1.0:
		return
	if down:
		_hero_mode[i] = HeroMode.FIELD
		_hero_field_goal[i] = Vector2(NAN, NAN)
	else:
		# 성벽 위에 올라오면 자기 자리로 걸어 돌아간다.
		_hero_mode[i] = HeroMode.WALL
		_hero_offset[i] = x - get_hero_x(i)
		_hero_target[i] = _hero_offset[i]
		_hero_chase_x[i] = NAN
		_hero_returning[i] = true
		_hero_move_speed[i] = _run_speed


func _update_on_wall(i: int, delta: float) -> void:
	if not is_nan(_hero_chase_x[i]):
		# 쫓기: 목표 x까지 걷는다.
		var goal: float = _hero_chase_x[i] - get_hero_x(i)
		_hero_offset[i] = move_toward(_hero_offset[i], goal, _hero_move_speed[i] * delta)
		_hero_target[i] = _hero_offset[i]
	elif _hero_returning[i]:
		# 돌아오기: 자기 자리(가운데)로 걷고, 도착하면 다시 제자리 움직임을 한다.
		_hero_offset[i] = move_toward(_hero_offset[i], 0.0, _hero_move_speed[i] * delta)
		_hero_target[i] = _hero_offset[i]
		if is_zero_approx(_hero_offset[i]):
			_hero_returning[i] = false
	elif is_equal_approx(_hero_offset[i], _hero_target[i]):
		# 잠깐 서 있다가 새 위치를 고른다.
		_hero_wait[i] -= delta
		if _hero_wait[i] <= 0.0:
			_hero_target[i] = round(randf_range(-HERO_WANDER_RANGE, HERO_WANDER_RANGE))
			_hero_wait[i] = randf_range(HERO_WAIT_MIN, HERO_WAIT_MAX)
	else:
		_hero_offset[i] = move_toward(_hero_offset[i], _hero_target[i], HERO_WANDER_SPEED * delta)
	_hero_pos[i] = Vector2(get_hero_x(i) + _hero_offset[i], WALL_FEET_Y)
	_hero_scale[i] = 1.0


func _draw() -> void:
	FortressArt.draw_field(self)
	FortressArt.draw_forest(self)
	_draw_scars()
	FortressArt.draw_wall(self, _time, ruined_fortress)
	_draw_ladders()
	# 영웅은 자식 층(_hero_layer)이 그린다 (2D 조명 시험: 땅과 따로 밝기를 맞추려고 빛 가림 칸을 따로 둔다). 그리는 순서는 전과 같다 (전장 바로 위, 다른 자식 아래).
	if _hero_layer != null:
		_hero_layer.queue_redraw()


func _draw_ladders() -> void:
	# 영웅을 골랐을 때는 사다리가 밝게 깜빡여 누를 곳을 알려 준다.
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * 2.0)
	for x: float in LADDER_X:
		FortressArt.draw_ladder_tips(self, x, WALL_TOP + 2, pulse if _move_selected >= 0 else 0.0, COLOR_MOVE_SELECT)


func _draw_heroes(canvas: CanvasItem) -> void:
	# 영웅 임시 그림: 높이 32px (타일 2칸). 머리 12x12 + 몸 20x20. 크기 배율만큼 줄여 그린다.
	# 발밑 그림자 (사용자 요청 "실제 전장"): 사다리를 오르내리는 영웅은 그리지 않는다.
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in _hero_count:
		if not is_hero_climbing(i):
			BattleFx.draw_shadow(canvas, _hero_pos[i].round(), HERO_SHADOW_HALF_WIDTH * _hero_scale[i], 1.0 if _hero_alive[i] else 0.6)
	for i: int in _hero_count:
		var feet: Vector2 = _hero_pos[i].round()
		var s: float = _hero_scale[i]
		if i < _hero_frames.size() and _hero_frames[i] != null:
			# 앞 영웅의 임시 그림이 바꾼 그리기 위치·배율을 되돌리고 그린다.
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_draw_hero_sprite(canvas, i, _hero_frames[i], feet, s)
			continue
		canvas.draw_set_transform(feet, 0.0, Vector2(s, s))
		if not _hero_alive[i]:
			# 쓰러진 영웅: 회색으로 옆으로 누운 모습.
			canvas.draw_rect(Rect2(-16, -12, 12, 10), COLOR_HERO_DOWN)
			canvas.draw_rect(Rect2(-4, -14, 20, 12), COLOR_HERO_DOWN.darkened(0.2))
			continue
		# 숨쉬기: 주기의 절반 동안 머리와 어깨가 1px 내려간다 (성벽 위에서만).
		var breath: int = 0
		if _hero_mode[i] == HeroMode.WALL and _hero_breath[i] > HERO_BREATH_PERIOD * 0.5:
			breath = 1
		canvas.draw_rect(Rect2(-6, -32 + breath, 12, 12), COLOR_HERO_SLOT_HEAD)
		var body: Color = _hero_colors[i] if i < _hero_colors.size() else COLOR_HERO_SLOT
		canvas.draw_rect(Rect2(-10, -20 + breath, 20, 20 - breath), body)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _root_layer != null:
		_root_layer.queue_redraw()
	if _move_selected >= 0 and _move_selected < _hero_count and _hero_alive[_move_selected]:
		var body: Rect2 = get_hero_body_rect(_move_selected)
		var pulse: float = 0.55 + 0.45 * sin(_time * TAU * 2.0)
		canvas.draw_rect(body.grow(2.0), Color(COLOR_MOVE_SELECT, pulse), false, 1.0)
		canvas.draw_rect(body.grow(3.0), Color(COLOR_MOVE_SELECT, pulse * 0.4), false, 1.0)


## 속박된 영웅 발밑의 사슬 고리 [임시] 모양·색: 바닥 타원을 따라 사슬 고리 12개. 걸리는 순간 흰빛, 끝나기 전 0.5초에 옅어진다.
const ROOT_LINKS: int = 12
const ROOT_COLOR: Color = Color("b07cff")
const ROOT_DARK: Color = Color("2a1240")
const ROOT_FLASH_TIME: float = 0.15


func _draw_root_marks(canvas: CanvasItem) -> void:
	for i: int in _hero_count:
		if not is_hero_rooted(i) or not _hero_alive[i]:
			continue
		var feet: Vector2 = _hero_pos[i].round()
		var alpha: float = clampf(_hero_root_left[i] / 0.5, 0.0, 1.0) * (0.75 + 0.25 * sin(_hero_root_age[i] * 8.0))
		var color: Color = Color.WHITE if _hero_root_age[i] < ROOT_FLASH_TIME else ROOT_COLOR
		var rx: float = 10.0 * _hero_scale[i] / _field_scale
		var ry: float = rx * GROUND_SQUASH
		for k: int in ROOT_LINKS:
			var a: float = TAU * float(k) / float(ROOT_LINKS) + _hero_root_age[i] * 0.6
			var p: Vector2 = (feet + Vector2(cos(a) * rx, sin(a) * ry - 1.0)).round()
			# 고리 하나: 가로로 긴 것과 세로로 긴 것을 번갈아 (사슬처럼).
			var size: Vector2 = Vector2(3, 2) if k % 2 == 0 else Vector2(2, 3)
			var rect: Rect2 = Rect2(p - (size * 0.5).floor(), size)
			canvas.draw_rect(rect.grow(1.0), Color(ROOT_DARK, alpha * 0.8))
			canvas.draw_rect(rect, Color(color, alpha))


## 영웅 스프라이트: 공격·스킬·쓰러짐 동작 중이면 그 동작, 아니면 오르기 / 걷기 / 서 있기.
func _draw_hero_sprite(canvas: CanvasItem, i: int, frames: SpriteFrames, feet: Vector2, s: float) -> void:
	var dir: String = _hero_dir[i]
	var action: StringName = &""
	var time: float = _time
	if squad != null and i < squad.count():
		var state: HeroSquad.HeroState = squad.get_state(i)
		if state.action != &"" and (not _hero_alive[i] or not HeroSprite.is_finished(frames, state.action, dir, state.action_time)):
			action = state.action
			time = state.action_time
	if not _hero_alive[i]:
		action = HeroSprite.DEATH
	if action == &"":
		if is_hero_climbing(i):
			action = HeroSprite.CLIMB
		elif _hero_walking[i]:
			action = HeroSprite.WALK
		else:
			action = HeroSprite.IDLE
	HeroSprite.draw(canvas, frames, action, dir, time, feet, HERO_SPRITE_SCALE * s)
