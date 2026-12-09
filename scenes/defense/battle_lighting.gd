class_name BattleLighting
extends Node2D
## 디펜스 2D 조명 시험 (상위 세션 요청, 사용자 승인: 픽셀을 지키며 빛과 깊이를 더해 본다). 값은 모두 [임시].
##  - 어둡게 깔기: CanvasModulate로 전장 전체(땅, 성벽, 숲)를 해 질 녘처럼 조금 어둡게 한다.
##  - 유닛 보정: 몬스터·영웅·투사체·스킬 그림·조준 표시는 바닥보다 먼저 보여야 하므로, 그것들만 받는 고른 빛
##    (화면을 덮는 고른 PointLight2D, 빛 가림 2번 칸)으로 어두워진 만큼 되돌린다. 그래서 유닛은 거의 원래 밝기이고 땅만 어두워진다.
##  - 불빛: 켜진 횃불(따뜻한 빛, 흔들림), 최후의 성채 보루 화로(더 크고 밝다). 꺼진 횃불은 빛이 없다.
##  - 스킬 빛: SkillVfx.light_energy가 있는 스킬 그림(메테오, 익스플로젼, 광휘의 빛, 빛이여!, 진격하라!, 보호막)이 나오는 동안 짧게 비춘다.
##  - 그림자는 넣지 않았다: 횃불이 보루 앞 끝에 꽂혀 있어 보루가 빛 뒤에 있고(들판 쪽은 막을 것이 없다), 위에서 내려다본 2D에서
##    LightOccluder2D는 높이 없이 땅을 따라 끝까지 그림자를 늘여 성벽이 바닥에 긴 띠를 드리운다. 시험에서 보루 사각형으로 막아 봤으나
##    화로 빛이 같은 곳을 비춰 보이지 않았다.
## F10 또는 실행 인자 `-- --lighting=off`로 끄고 켠다 (같은 장면 비교용). 판정과는 상관없다.
## 전장(Battlefield)이 들어올 때 자식으로 붙인다. 탐색 맵은 이 노드가 없어 그대로다.

## 어둡게 깔 색은 스테이지마다 정한다 (DefenseConfig.ambient, 디펜스가 set_ambient로 넣는다). 흰색이면 조명 전 밝기 그대로.
## 시험용 해 질 녘 색 (`-- --ambient=dusk`, 처음 시험한 값).
const DUSK_AMBIENT: Color = Color(0.66, 0.64, 0.72)
## 유닛 보정 비율: 어두워진 만큼의 이 비율을 유닛에 되돌린다 (1이면 원래 밝기).
const UNIT_FILL_RATE: float = 0.92
## 유닛만 받는 빛 가림 칸 (CanvasItem.light_mask 2번 비트).
const UNIT_MASK: int = 2

const TORCH_COLOR: Color = Color("f5a547")
const TORCH_ENERGY: float = 0.75
## 빛이 닿는 반지름(px).
const TORCH_RADIUS: float = 64.0
const BRAZIER_COLOR: Color = Color("e2672a")
const BRAZIER_ENERGY: float = 1.0
const BRAZIER_RADIUS: float = 92.0
## 빛 그림: 가운데에서 밖으로 계단처럼 옅어진다 (픽셀 그림과 맞게 부드러운 번짐 대신 띠). 띠 수.
const LIGHT_BANDS: int = 6
const LIGHT_TEXTURE_SIZE: int = 128

var enabled: bool = true
var ambient: Color = Color.WHITE
var _time: float = 0.0
var _modulate: CanvasModulate
var _fill: PointLight2D
## [PointLight2D, 기본 세기, 흔들림 씨앗]
var _fires: Array = []
## 스킬 그림 빛: [VfxSprite, PointLight2D, 나온 뒤 흐른 시간]
var _skill_lights: Array = []
var _texture: GradientTexture2D
## 마지막으로 불을 켜고 끈 때의 낡은 성채 여부 (디펜스가 전장이 들어온 뒤 정한다).
var _last_ruined: bool = false


func _ready() -> void:
	enabled = not OS.get_cmdline_user_args().has("--lighting=off")
	_texture = _make_light_texture()
	_modulate = CanvasModulate.new()
	add_child(_modulate)
	# DirectionalLight2D는 range_item_cull_mask를 따르지 않아(4.7.2에서 땅까지 밝혔다) 화면을 덮는 고른 PointLight2D를 쓴다.
	_fill = PointLight2D.new()
	var white: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_fill.texture = ImageTexture.create_from_image(white)
	_fill.texture_scale = 400.0
	_fill.position = Vector2(Battlefield.SCREEN_WIDTH * 0.5, 180)
	_fill.energy = 1.0
	_fill.blend_mode = Light2D.BLEND_MODE_ADD
	_fill.range_item_cull_mask = UNIT_MASK
	add_child(_fill)
	_build_fires()
	if OS.get_cmdline_user_args().has("--ambient=dusk"):
		ambient = DUSK_AMBIENT
	var field: Node = get_parent()
	if field != null:
		_mark_units(field)
	get_tree().node_added.connect(_on_node_added)
	_apply()


func _make_light_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets: PackedFloat32Array = PackedFloat32Array()
	var colors: PackedColorArray = PackedColorArray()
	for b: int in LIGHT_BANDS:
		var t: float = float(b) / LIGHT_BANDS
		offsets.append(t)
		# 밖으로 갈수록 빠르게 옅어진다 (제곱).
		var v: float = pow(1.0 - t, 1.6)
		colors.append(Color(1, 1, 1, v))
	offsets.append(1.0)
	colors.append(Color(1, 1, 1, 0))
	gradient.offsets = offsets
	gradient.colors = colors
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = LIGHT_TEXTURE_SIZE
	texture.height = LIGHT_TEXTURE_SIZE
	return texture


func _new_light(point: Vector2, color: Color, energy: float, radius: float) -> PointLight2D:
	var light: PointLight2D = PointLight2D.new()
	light.texture = _texture
	light.position = point
	light.color = color
	light.energy = energy
	light.texture_scale = radius * 2.0 / LIGHT_TEXTURE_SIZE
	light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(light)
	return light


func _ruined() -> bool:
	var field: Battlefield = get_parent() as Battlefield
	return field != null and field.ruined_fortress


## 횃불과 화로 빛. 낡은 성채인지는 전장이 들어온 뒤 정해질 수 있어 _apply에서 켜고 끈다.
func _build_fires() -> void:
	for t: int in FortressArt.TORCH_X.size():
		var flame: Vector2 = Vector2(FortressArt.TORCH_X[t] + 2, FortressArt.torch_top_y(t) + 1)
		_fires.append([_new_light(flame, TORCH_COLOR, TORCH_ENERGY, TORCH_RADIUS), TORCH_ENERGY, t * 1.7, t])
	for p: Vector2 in FortressArt.brazier_points():
		_fires.append([_new_light(p - Vector2(0, 12), BRAZIER_COLOR, BRAZIER_ENERGY, BRAZIER_RADIUS), BRAZIER_ENERGY, p.x * 0.05, -1])



func set_enabled(value: bool) -> void:
	enabled = value
	_apply()


## 스테이지의 어두운 정도를 넣는다 (시험 인자 `--ambient=dusk`가 있으면 그것이 먼저다).
func set_ambient(color: Color) -> void:
	if OS.get_cmdline_user_args().has("--ambient=dusk"):
		return
	ambient = color
	_apply()


func toggle() -> void:
	set_enabled(not enabled)


func _apply() -> void:
	_modulate.color = ambient
	_fill.color = Color(1.0 - ambient.r, 1.0 - ambient.g, 1.0 - ambient.b) * UNIT_FILL_RATE
	var dark: bool = ambient != Color.WHITE
	_modulate.visible = enabled and dark
	_fill.enabled = enabled and dark
	var ruined: bool = _ruined()
	_last_ruined = ruined
	for fire: Array in _fires:
		var light: PointLight2D = fire[0]
		var t: int = fire[3]
		var lit: bool = FortressArt.is_torch_lit(t, ruined) if t >= 0 else not ruined
		light.enabled = enabled and lit
	for entry: Array in _skill_lights:
		(entry[1] as PointLight2D).enabled = enabled


## 유닛(몬스터, 영웅, 투사체, 스킬 그림, 조준·표식)은 바닥보다 먼저 보여야 해서 유닛 보정 빛을 받게 한다.
## 땅·성벽(전장 자체), 장애물 판, 대기(먼지·연기)는 받지 않는다.
func _is_unit(node: CanvasItem) -> bool:
	var field: Node = get_parent()
	if node == field or node == self or is_ancestor_of(node):
		return false
	var top: Node = node
	while top != null and top.get_parent() != field:
		top = top.get_parent()
	if top == null:
		return false
	if top is ObstacleLayer:
		return false
	if top is BattleAtmosphere:
		# 불빛 번짐(더하기 섞기 자식)은 원래 밝기 그대로 둔다.
		return node != top
	return true


func _mark_units(root: Node) -> void:
	var item: CanvasItem = root as CanvasItem
	if item != null and _is_unit(item):
		item.light_mask |= UNIT_MASK
	for child: Node in root.get_children():
		_mark_units(child)


func _on_node_added(node: Node) -> void:
	var field: Node = get_parent()
	if field == null or not field.is_ancestor_of(node):
		return
	var item: CanvasItem = node as CanvasItem
	if item != null and _is_unit(item):
		item.light_mask |= UNIT_MASK
	var sprite: VfxSprite = node as VfxSprite
	if sprite != null and sprite.vfx != null and sprite.vfx.light_energy > 0.0:
		var vfx: SkillVfx = sprite.vfx
		var light: PointLight2D = _new_light(sprite.global_position, vfx.light_color, 0.0, vfx.light_radius)
		light.enabled = enabled
		_skill_lights.append([sprite, light, 0.0])


func _process(delta: float) -> void:
	_time += delta
	if _ruined() != _last_ruined:
		_apply()
	for fire: Array in _fires:
		var light: PointLight2D = fire[0]
		var phase: float = fire[2]
		# 흔들림: 두 사인을 겹쳐 0.8~1.0배로. 화로는 조금 느리게.
		var flicker: float = 0.9 + 0.1 * sin(_time * 9.0 + phase) * sin(_time * 5.3 + phase * 2.0)
		light.energy = float(fire[1]) * flicker
	for i: int in range(_skill_lights.size() - 1, -1, -1):
		var entry: Array = _skill_lights[i]
		var sprite: VfxSprite = entry[0]
		var light: PointLight2D = entry[1]
		if not is_instance_valid(sprite) or sprite.is_queued_for_deletion():
			light.queue_free()
			_skill_lights.remove_at(i)
			continue
		if not sprite.visible:
			light.energy = 0.0
			continue
		var age: float = float(entry[2]) + delta
		entry[2] = age
		light.position = sprite.global_position
		light.energy = _skill_energy(sprite.vfx, age) * sprite.modulate.a


## 스킬 빛 세기: 나온 순간 light_start_rate에서 light_peak_time까지 가장 밝게 오르고, 그 뒤 light_decay초마다 1/e로 줄어든다.
static func _skill_energy(vfx: SkillVfx, age: float) -> float:
	var rate: float = 1.0
	if age < vfx.light_peak_time:
		rate = lerpf(vfx.light_start_rate, 1.0, age / vfx.light_peak_time)
	elif vfx.light_decay > 0.0:
		rate = exp(-(age - vfx.light_peak_time) / vfx.light_decay)
	return vfx.light_energy * rate


## F10: 조명 켜고 끄기 (전후 비교용).
func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F10:
		toggle()
