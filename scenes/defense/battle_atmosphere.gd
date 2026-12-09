class_name BattleAtmosphere
extends Node2D
## 디펜스 대기 연출 (사용자 요청 "실제 전장", docs/art/defense_battlefield.md 4-2의 6번). 값은 모두 [임시].
##  - 바람에 날리는 먼지: 오른쪽 아래로 천천히 흘러가는 1px 점.
##  - 불(횃불, 최후의 성채 보루의 화로): 둘레에 빛 번짐(더하기 섞기, 깜빡임)과 위로 날리는 불씨.
##  - 들판 몇 곳의 옅은 연기 기둥: 위로 오르며 바람에 기울고 옅어지는 덩이. 화로 위에는 작은 연기,
##    낡은 성채의 꺼진 횃불에서는 가는 연기가 오른다.
## 입자 수는 적게 둔다. 전장(Battlefield)이 들어올 때 자식으로 붙인다. 판정과는 상관없다.
## 낡은 성채인지(Battlefield.ruined_fortress)는 그릴 때마다 본다 (전장이 들어온 뒤 정해지므로).

const DUST_COUNT: int = 46
const DUST_COLOR: Color = Color(0.9, 0.84, 0.7, 0.5)
const WIND: Vector2 = Vector2(9.0, 2.0)
const EMBER_PER_FIRE: int = 4
const EMBER_LIFE: float = 1.6
const EMBER_COLORS: Array[Color] = [Color("ffe08a"), Color("f5a547"), Color("e2672a")]
## 연기 기둥 자리 (전장 좌표의 땅) [임시]. 탄 자리처럼 몬스터 길에서 조금 비켜 둔다.
const SMOKE_SOURCES: Array[Vector2] = [Vector2(96, 150), Vector2(402, 122), Vector2(556, 186)]
const SMOKE_PER_SOURCE: int = 9
const SMOKE_LIFE: float = 7.0
const SMOKE_COLOR: Color = Color(0.5, 0.48, 0.52, 0.3)
const GLOW_COLOR: Color = Color(0.96, 0.58, 0.24, 0.16)
const GLOW_RADIUS: float = 18.0
## 연기 종류: 들판 기둥, 화로 위 (최후의 성채), 꺼진 횃불 (낡은 성채). [크기 배율, 알파 배율, 오르는 높이 배율]
enum SmokeKind { FIELD, BRAZIER, TORCH_OUT }
const SMOKE_LOOK: Array = [[1.0, 1.0, 1.0], [0.45, 0.7, 0.55], [0.3, 0.75, 0.4]]

var _time: float = 0.0
var _dust: Array[Vector2] = []
var _dust_phase: Array[float] = []
## 불 자리: 횃불(0 ~ 횃불 수-1), 그다음 화로. 불씨는 불마다 EMBER_PER_FIRE개.
var _fires: Array[Vector2] = []
var _embers: Array[Vector3] = []   # x, y, 나이
var _ember_drift: Array[float] = []
## 연기 자리: [점, SmokeKind]
var _smoke_sources: Array = []
var _smoke: Array[Vector3] = []    # 자리 번호, 나이, 옆 흔들림 씨앗
var _glow: Node2D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 991
	z_index = 5
	for i: int in DUST_COUNT:
		_dust.append(Vector2(_rng.randf_range(0, Battlefield.SCREEN_WIDTH), _rng.randf_range(Battlefield.FOREST_TOP, Battlefield.WALL_BOTTOM)))
		_dust_phase.append(_rng.randf_range(0.0, TAU))
	for t: int in FortressArt.TORCH_X.size():
		_fires.append(torch_point(t))
	for p: Vector2 in FortressArt.brazier_points():
		_fires.append(p - Vector2(0, 13))
	for p: Vector2 in SMOKE_SOURCES:
		_smoke_sources.append([p, SmokeKind.FIELD])
	for p: Vector2 in FortressArt.brazier_points():
		_smoke_sources.append([p - Vector2(0, 16), SmokeKind.BRAZIER])
	for t: int in FortressArt.RUINED_UNLIT_TORCHES:
		_smoke_sources.append([torch_point(t) + Vector2(0, -1), SmokeKind.TORCH_OUT])
	for k: int in _smoke_sources.size():
		var count: int = SMOKE_PER_SOURCE if _smoke_sources[k][1] == SmokeKind.FIELD else 5
		for i: int in count:
			_smoke.append(Vector3(k, SMOKE_LIFE * i / count, _rng.randf()))
	for f: int in _fires.size():
		for i: int in EMBER_PER_FIRE:
			_embers.append(Vector3.ZERO)
			_ember_drift.append(0.0)
			_spawn_ember(f * EMBER_PER_FIRE + i, EMBER_LIFE * i / EMBER_PER_FIRE)
	# 불빛 번짐은 더하기 섞기로 따로 그린다.
	_glow = Node2D.new()
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = material
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


static func torch_point(t: int) -> Vector2:
	return Vector2(FortressArt.TORCH_X[t] + 3, FortressArt.torch_top_y(t) + 2)


func _lighting_on() -> bool:
	for node: Node in get_parent().get_children():
		if node is BattleLighting:
			return (node as BattleLighting).enabled
	return false


func _ruined() -> bool:
	var field: Battlefield = get_parent() as Battlefield
	return field != null and field.ruined_fortress


## 불이 타고 있는지: 횃불은 낡은 성채의 꺼진 것만 빼고, 화로는 최후의 성채(낡지 않은 성채)에만 있다.
func _fire_lit(f: int, ruined: bool) -> bool:
	if f < FortressArt.TORCH_X.size():
		return FortressArt.is_torch_lit(f, ruined)
	return not ruined


func _spawn_ember(i: int, age: float = 0.0) -> void:
	@warning_ignore("integer_division")
	var p: Vector2 = _fires[i / EMBER_PER_FIRE] + Vector2(_rng.randf_range(-1.5, 1.5), 0)
	_embers[i] = Vector3(p.x, p.y, age)
	_ember_drift[i] = _rng.randf_range(-6.0, 10.0)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _dust.size():
		var p: Vector2 = _dust[i] + (WIND + Vector2(0, sin(_time * 0.9 + _dust_phase[i]) * 3.0)) * delta
		if p.x > Battlefield.SCREEN_WIDTH + 2:
			p = Vector2(-2, _rng.randf_range(Battlefield.FOREST_TOP, Battlefield.WALL_BOTTOM))
		if p.y > Battlefield.WALL_BOTTOM:
			p.y = Battlefield.FOREST_TOP
		_dust[i] = p
	for i: int in _embers.size():
		var e: Vector3 = _embers[i]
		e.z += delta
		e.y -= (14.0 - e.z * 4.0) * delta
		e.x += (_ember_drift[i] + sin(_time * 3.0 + i) * 4.0) * delta
		_embers[i] = e
		if e.z >= EMBER_LIFE:
			_spawn_ember(i)
	for i: int in _smoke.size():
		var s: Vector3 = _smoke[i]
		s.y += delta
		if s.y >= SMOKE_LIFE:
			s.y -= SMOKE_LIFE
			s.z = _rng.randf()
		_smoke[i] = s
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	var ruined: bool = _ruined()
	# 연기: 나이에 따라 오르고(18px/초), 바람에 기울고, 커지며 옅어진다.
	for s: Vector3 in _smoke:
		var source: Array = _smoke_sources[int(s.x)]
		var kind: int = source[1]
		if kind == SmokeKind.BRAZIER and ruined:
			continue
		if kind == SmokeKind.TORCH_OUT and not ruined:
			continue
		var look: Array = SMOKE_LOOK[kind]
		var base: Vector2 = source[0]
		var life: float = s.y / SMOKE_LIFE
		var rise: float = look[2]
		var p: Vector2 = base + Vector2(life * 26.0 * rise + sin(_time * 0.6 + s.z * 6.0) * 2.0, -s.y * 9.0 * rise)
		var radius: float = (2.0 + life * 6.0) * float(look[0])
		var alpha: float = SMOKE_COLOR.a * sin(life * PI) * float(look[1])
		draw_circle(p.round(), radius, Color(SMOKE_COLOR, alpha))
		draw_circle(p.round() + Vector2(-1, -1), radius * 0.6, Color(SMOKE_COLOR.lightened(0.15), alpha * 0.8))
	for i: int in _dust.size():
		var twinkle: float = 0.6 + 0.4 * sin(_time * 1.7 + _dust_phase[i])
		draw_rect(Rect2(_dust[i].round(), Vector2.ONE), Color(DUST_COLOR, DUST_COLOR.a * twinkle))
	for i: int in _embers.size():
		@warning_ignore("integer_division")
		if not _fire_lit(i / EMBER_PER_FIRE, ruined):
			continue
		var e: Vector3 = _embers[i]
		var life: float = clampf(e.z / EMBER_LIFE, 0.0, 1.0)
		var color: Color = EMBER_COLORS[mini(int(life * EMBER_COLORS.size()), EMBER_COLORS.size() - 1)]
		draw_rect(Rect2(Vector2(e.x, e.y).round(), Vector2.ONE), Color(color, 1.0 - life * 0.8))


## 횃불 빛 번짐 그림 (도트 작업 세션, 성채 sheet (100, 0) 32x24): 불꽃 가운데(횃불 칸의 (2, 1))가 그림의 (16, 9)에 오게 둔다.
## 화로도 같은 빛 번짐 그림을 쓴다 [임시].
const GLOW_RECT: Rect2 = Rect2(100, 0, 32, 24)
const GLOW_ANCHOR: Vector2 = Vector2(16, 9)


func _draw_glow() -> void:
	var ruined: bool = _ruined()
	for f: int in _fires.size():
		if not _fire_lit(f, ruined):
			continue
		# 깜빡임 [임시]: 알파를 0.7~1.0 사이로 흔든다.
		var flicker: float = 0.85 + 0.15 * sin(_time * 9.0 + f * 1.7) * sin(_time * 5.3 + f)
		var flame: Vector2 = _fires[f] + Vector2(0, 2)
		if f < FortressArt.TORCH_X.size():
			flame = Vector2(FortressArt.TORCH_X[f] + 2, FortressArt.torch_top_y(f) + 1)
		_glow.draw_texture_rect_region(FortressArt.SHEET, Rect2(flame - GLOW_ANCHOR, GLOW_RECT.size), GLOW_RECT, Color(1, 1, 1, flicker))
		# 그림 바깥으로 아주 옅게 번지는 둥근 빛 (더하기 섞기). 2D 조명을 켜면 그 빛(BattleLighting)이 대신한다.
		if _lighting_on():
			continue
		_glow.draw_circle(flame, GLOW_RADIUS * flicker, Color(GLOW_COLOR, GLOW_COLOR.a * 0.4))
