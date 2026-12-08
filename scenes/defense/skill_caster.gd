class_name SkillCaster
extends Node2D
## 영웅 액티브 스킬의 쿨타임과 사용, 스킬 연출을 맡는다.
## 자동 사용은 영웅마다 켜고 끈다. 켠 영웅은 쿨타임마다 알아서 쓰고,
## 끈 영웅은 스킬바 버튼(숫자키)을 누른 뒤 스킬 종류에 맞게 대상을 정한다.
##  - POINT: 전장을 눌러 위치 / HERO: 성벽 위 영웅을 눌러 대상 / DIRECTION: 전장을 눌러 방향
##  - INSTANT: 누르는 즉시

## 영웅의 자동 사용이 바뀌거나 조준을 시작·취소할 때 보낸다.
signal state_changed
## 액티브 스킬이 몬스터에게 피해를 주었다 (point: 맞은 몬스터 머리 위, 전장 좌표).
signal damage_dealt(point: Vector2, amount: float)

const AIM_COLOR: Color = Color(1.0, 0.95, 0.6, 0.9)
const AIM_FILL: Color = Color(1.0, 0.95, 0.6, 0.18)
const RANGE_COLOR: Color = Color(1.0, 1.0, 1.0, 0.25)
const HERO_TARGET_COLOR: Color = Color(0.5, 1.0, 0.55)
## 연출 시간(초).
const FLASH_TIME: float = 0.35
const SCREEN_FLASH_TIME: float = 0.5
## 선택된 영웅 이펙트: 색, 테두리가 깜빡이는 빠르기(초당 횟수), 머리 위 표식이 흔들리는 빠르기.
const SELECT_COLOR: Color = Color(1.0, 0.9, 0.35)
const SELECT_PULSE_HZ: float = 2.0
const SELECT_BOB_HZ: float = 1.5
## 방향 스킬 조준선 길이(px).
const DIRECTION_PREVIEW_LENGTH: float = 1000.0
## 영웅에게 붙이는 이펙트 그림(pixelfx)이 기준으로 삼는 사람 키(px). 영웅 키에 맞춰 늘이거나 줄인다.
const HERO_VFX_HEIGHT: float = 38.0


## 스킬바 한 칸 (영웅 하나의 액티브 스킬).
class Slot:
	var hero_index: int
	var skill: SkillData
	var stage: HeroRules.Stage
	var cooldown_left: float = 0.0
	## 이 영웅이 스킬을 자동으로 쓰는지. 처음에는 꺼져 있다(수동).
	var auto: bool = false
	## 연속 사용 스킬: 남은 사용 횟수와, 다음 사용까지 남은 제한 시간.
	var charges_left: int = 1
	var window_left: float = 0.0
	## 장비 아이템이 준 스킬인지 (영웅 스킬과 따로, 스킬바의 영웅 칸 아래 작은 버튼).
	var from_item: bool = false
	## 룰렛으로 얻은 스크롤(한 번 쓰는 인스턴트 아이템)인지. 쓰면 칸이 사라진다.
	var from_scroll: bool = false

	func _init(hero: int, data: SkillData, skill_stage: HeroRules.Stage) -> void:
		hero_index = hero
		skill = data
		stage = skill_stage
		charges_left = maxi(data.charges, 1)


## 전투 중일 때만 쿨타임이 돌고 스킬을 쓸 수 있다.
var active: bool = false
## 전투 화면 (디펜스가 넣는다). 스킬 효과에 SkillContext.field로 넘긴다. 탐색 전투는 null.
var field: Object = null
## 몬스터가 다가오는 방향 (사각 범위 스킬의 길이 방향). 디펜스는 아래, 탐색 전투는 왼쪽.
var monster_direction: Vector2 = Vector2.DOWN
## 바닥의 원이 화면에서 보이는 세로 비율 (비스듬히 내려다보는 화면). 원형 스킬의 범위·사거리 판정, 조준 원, 원 연출, 바닥 이펙트 그림이
## 모두 이 비율의 타원이다. 디펜스가 정한다 (Battlefield.GROUND_SQUASH). 탐색 전투는 1 (정원).
var ground_squash: float = 1.0
## 바닥 이펙트 그림(폭발 그림, 원 연출, 흩어지는 작은 폭발, 그을음)만의 세로 비율. 0보다 작으면 ground_squash를 따른다.
## 탐색 전투는 판정·조준 원은 정원으로 두고 이펙트 그림만 디펜스와 같은 타원으로 그린다 (사용자 요청).
var effect_squash: float = -1.0


## 바닥 이펙트 그림의 세로 비율 (effect_squash, 없으면 ground_squash).
func get_effect_squash() -> float:
	return ground_squash if effect_squash < 0.0 else effect_squash

var _slots: Array[Slot] = []
var _monsters: Array[Monster] = []
var _squad: HeroSquad
var _aiming: Slot = null
var _aim_point: Vector2 = Vector2.ZERO
## 연출: {kind, 남은 시간, ...}
var _flashes: Array[Dictionary] = []
## 선택 이펙트의 깜빡임·흔들림에 쓰는 시간.
var _effect_time: float = 0.0
## 장비 스킬이 있는 영웅의 숫자키를 한 번 눌러, 어느 스킬을 쓸지 고르는 중인 영웅 (없으면 -1).
## 숫자키를 한 번 더 누르면 영웅 스킬, 스페이스를 누르면 장비 스킬을 조준한다.
var _choosing: int = -1


## 영웅마다 지금 레벨의 액티브 스킬(기본/부여효과/진화) 하나가 칸이 된다.
func setup(heroes: Array[HeroData], monsters: Array[Monster], rules: HeroRules, squad: HeroSquad) -> void:
	_monsters = monsters
	_squad = squad
	# 다시 부르면(영웅 배치 변경) 전의 스킬 칸을 지우고 새로 만든다.
	_slots.clear()
	_aiming = null
	for hero_index: int in heroes.size():
		var hero: HeroData = heroes[hero_index]
		if hero.skill == null:
			continue
		_slots.append(Slot.new(hero_index, hero.get_active_skill(rules), rules.get_stage(hero.level)))
	# 장비 아이템이 준 액티브 스킬 (영웅마다 하나까지, 먼저 낀 칸의 것).
	for hero_index: int in heroes.size():
		var item_skill: SkillData = _item_skill(heroes[hero_index])
		if item_skill != null:
			var slot: Slot = Slot.new(hero_index, item_skill, HeroRules.Stage.BASE)
			slot.from_item = true
			_slots.append(slot)


func get_slot(hero_index: int) -> Slot:
	for slot: Slot in _slots:
		if slot.hero_index == hero_index and not slot.from_item and not slot.from_scroll:
			return slot
	return null


## 장비 아이템이 준 스킬 칸. 없으면 null.
func get_item_slot(hero_index: int) -> Slot:
	for slot: Slot in _slots:
		if slot.hero_index == hero_index and slot.from_item:
			return slot
	return null


## 장비에 달린 액티브 스킬 (GameState). GameState 스크립트가 이 스크립트를 거쳐 불러와지므로 노드로 찾는다.
func _item_skill(hero: HeroData) -> SkillData:
	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state == null:
		return null
	for item: Variant in game_state.call("get_equipment", hero):
		if item != null and (item as ItemData).skill != null:
			return (item as ItemData).skill
	return null


func is_hero_alive(hero_index: int) -> bool:
	return _squad.is_alive(hero_index)


## 영웅 상태 (스킬바의 체력 표시용). 영웅이 없으면 null.
func get_hero_state(hero_index: int) -> HeroSquad.HeroState:
	if _squad == null or hero_index < 0 or hero_index >= _squad.count():
		return null
	return _squad.get_state(hero_index)


func is_aiming_slot(slot: Slot) -> bool:
	return _aiming == slot


func is_aiming() -> bool:
	return _aiming != null


## 영웅 한 명의 자동 사용을 켜고 끈다. 그 영웅을 조준하던 중이면 조준을 취소한다.
func set_auto(hero_index: int, value: bool) -> void:
	# 장비 아이템 스킬도 그 영웅의 자동 사용을 따른다.
	for slot: Slot in _slots:
		if slot.hero_index != hero_index:
			continue
		slot.auto = value
		if _aiming == slot:
			_aiming = null
			queue_redraw()
	state_changed.emit()


func _is_ready(slot: Slot) -> bool:
	return active and slot.cooldown_left <= 0.0 and _squad.is_alive(slot.hero_index)


## 자동을 끈 영웅의 스킬바 버튼(숫자키)을 누르면 조준을 시작한다. 같은 버튼을 다시 누르면 취소한다.
## 즉시 시전 스킬은 조준 없이 바로 쓴다.
## from_item이 true면 그 영웅의 장비 아이템 스킬을 쓴다 (단축키 Shift+숫자).
func request_aim(hero_index: int, from_item: bool = false) -> void:
	_choosing = -1
	var slot: Slot = get_item_slot(hero_index) if from_item else get_slot(hero_index)
	if slot == null or slot.auto or not _is_ready(slot):
		return
	if slot.skill.targeting == SkillData.Targeting.INSTANT:
		_aiming = null
		_cast(slot, _squad.get_front_point(hero_index), Vector2.UP, -1)
		state_changed.emit()
		return
	_aiming = null if _aiming == slot else slot
	queue_redraw()
	state_changed.emit()


func update_aim(point: Vector2) -> void:
	_aim_point = point
	queue_redraw()


## 조준 중에 전장(또는 영웅)을 누르면 스킬을 쓴다. 대상이 맞지 않으면 조준을 그대로 둔다.
func confirm_aim(point: Vector2) -> void:
	if _aiming == null:
		return
	var slot: Slot = _aiming
	var origin: Vector2 = _squad.get_front_point(slot.hero_index)
	match slot.skill.targeting:
		SkillData.Targeting.POINT:
			_cast(slot, _clamp_to_range(slot, point), Vector2.UP, -1)
		SkillData.Targeting.HERO:
			var target: int = _squad.hero_at_point(point)
			if target < 0:
				return
			_cast(slot, _squad.get_front_point(target), Vector2.UP, target)
		SkillData.Targeting.DIRECTION:
			if origin.distance_to(point) < 1.0:
				return
			_cast(slot, origin, origin.direction_to(point), -1)
	_aiming = null
	queue_redraw()
	state_changed.emit()


## 영웅을 고르는 스킬(치유 등)을 조준 중인지. 스킬바의 영웅 얼굴을 눌러 대상을 고를 수 있다.
func is_aiming_hero_target() -> bool:
	return _aiming != null and _aiming.skill.targeting == SkillData.Targeting.HERO


## 스킬바에서 영웅을 눌렀을 때: 영웅을 고르는 스킬을 조준 중이면 그 영웅에게 쓴다 (전장에서 그 영웅을 누른 것과 같다).
## 썼으면 true. 쓰러진 영웅은 고를 수 없다.
func confirm_aim_hero(target: int) -> bool:
	if not is_aiming_hero_target() or not _squad.is_alive(target):
		return false
	var slot: Slot = _aiming
	_cast(slot, _squad.get_front_point(target), Vector2.UP, target)
	_aiming = null
	queue_redraw()
	state_changed.emit()
	return true


func cancel_aim() -> void:
	if _choosing >= 0:
		_choosing = -1
		queue_redraw()
		state_changed.emit()
	if _aiming == null:
		return
	_aiming = null
	queue_redraw()
	state_changed.emit()


## 연출 (효과 부품이 부른다).
func add_circle_flash(point: Vector2, radius: float, color: Color) -> void:
	_flashes.append({"kind": "circle", "point": point, "radius": radius, "color": color,
			"time": FLASH_TIME, "duration": FLASH_TIME})


## 이펙트 그림 (SkillVfx): point에 놓고, 폭발 반지름이 radius(px)가 되게 크기를 맞춘다.
## 바닥에 깔리는 그림이라 세로를 ground_squash배로 눌러 범위 타원과 맞춘다.
func add_vfx(point: Vector2, radius: float, vfx: SkillVfx) -> void:
	add_ground_vfx_at(point, radius / vfx.blast_radius, vfx)


## 바닥에 깔리는 이펙트 그림 (폭발, 함성 고리): 세로를 ground_squash배로 누른다.
func add_ground_vfx_at(point: Vector2, size: float, vfx: SkillVfx, delay: float = 0.0) -> VfxSprite:
	var sprite: VfxSprite = add_vfx_at(point, size, vfx, 0.0, delay)
	sprite.scale.y *= get_effect_squash()
	return sprite


## 이펙트 그림을 point에 크기 배율 size로 놓는다. delay초 뒤에 시작한다.
func add_vfx_at(point: Vector2, size: float, vfx: SkillVfx, angle: float = 0.0, delay: float = 0.0) -> VfxSprite:
	var sprite: VfxSprite = VfxSprite.new()
	sprite.setup(vfx, point, size, angle, delay)
	add_child(sprite)
	return sprite


## 영웅 발밑에 붙는 이펙트 그림 (버프, 치유, 보호막, 도발). 영웅이 움직이면 따라간다.
func add_vfx_on_hero(hero_index: int, vfx: SkillVfx) -> void:
	# 영웅 그림의 발밑과 키에 맞춘다 (그림이 없으면 몸 사각형).
	var feet: Callable = func() -> Vector2:
		return _squad.get_vfx_anchor(hero_index)["feet"]
	var height: float = float(_squad.get_vfx_anchor(hero_index)["height"])
	var sprite: VfxSprite = add_vfx_at(feet.call(), vfx.hero_scale * height / HERO_VFX_HEIGHT, vfx)
	sprite.follow = feet


## 날아가는 이펙트 그림 (직선 스킬): from에서 to까지 vfx.travel_speed로 간다. 그림은 오른쪽을 보고 있다.
func add_vfx_travel(from: Vector2, to: Vector2, vfx: SkillVfx) -> void:
	# 그림의 꼬리(pivot 뒤쪽)가 쏘는 영웅 몸 뒤로 삐져나오지 않게, 꼬리 끝이 쏘는 점에 오도록 그만큼 앞에서 시작한다.
	var start: Vector2 = from + from.direction_to(to) * minf(travel_tail_px(vfx), from.distance_to(to))
	var sprite: VfxSprite = add_vfx_at(start, vfx.hero_scale, vfx, from.angle_to_point(to))
	var speed: float = maxf(vfx.travel_speed, 1.0)
	sprite.velocity = from.direction_to(to) * speed
	sprite.set_end_time(start.distance_to(to) / speed)


## 날아가는 그림의 앞끝(pivot)에서 꼬리 끝까지의 길이(화면 px). 그림은 오른쪽을 보고, 꼬리는 pivot 왼쪽이다.
static func travel_tail_px(vfx: SkillVfx) -> float:
	return vfx.pivot.x * vfx.hero_scale


## 직선 스킬이 지나간 자리에 남는 띠 (SkillTrail): from에서 direction 쪽으로 length(px), 너비 width(px), 앞끝 속도 speed(px/초).
func add_trail(from: Vector2, direction: Vector2, length: float, width: float, speed: float, color: Color) -> void:
	var trail: SkillTrail = SkillTrail.new()
	trail.setup(from, direction, length, width, speed, color)
	add_child(trail)


## ground: 바닥 타원(ground_squash)으로 그린다. false면 정원.
func add_ring_flash(point: Vector2, radius: float, color: Color, ground: bool = true) -> void:
	_flashes.append({"kind": "ring", "point": point, "radius": radius, "color": color, "squash": get_effect_squash() if ground else 1.0,
			"time": FLASH_TIME, "duration": FLASH_TIME})


## 사각 범위 연출: 가운데 point, 크기 size(화면 기준 가로·세로).
func add_rect_flash(point: Vector2, size: Vector2, color: Color) -> void:
	_flashes.append({"kind": "rect", "point": point, "size": size, "color": color,
			"time": FLASH_TIME, "duration": FLASH_TIME})


func add_line_flash(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	_flashes.append({"kind": "line", "from": from, "to": to, "width": width, "color": color,
			"time": FLASH_TIME, "duration": FLASH_TIME})


## 액티브 스킬 피해 숫자: 맞은 몬스터 위(point)에 띄운다. 글자는 게임 화면 밖(DamageNumbers)에서 그린다.
func add_damage_number(point: Vector2, amount: float) -> void:
	damage_dealt.emit(point, amount)


func add_screen_flash(color: Color) -> void:
	_flashes.append({"kind": "screen", "color": color,
			"time": SCREEN_FLASH_TIME, "duration": SCREEN_FLASH_TIME})


func _clamp_to_range(slot: Slot, point: Vector2) -> Vector2:
	var reach: float = slot.skill.get_cast_range_px()
	if reach <= 0.0:
		return point
	var origin: Vector2 = _squad.get_front_point(slot.hero_index)
	if Units.ground_distance(origin, point, ground_squash) <= reach:
		return point
	# 사거리 타원 위의 점: 바닥 좌표로 펴서 줄인 뒤 다시 누른다.
	var d: Vector2 = point - origin
	var flat: Vector2 = Vector2(d.x, d.y / ground_squash).normalized() * reach
	return origin + Vector2(flat.x, flat.y * ground_squash)


func _cast(slot: Slot, point: Vector2, direction: Vector2, target_hero: int) -> void:
	var context: SkillContext = SkillContext.new()
	context.caster_index = slot.hero_index
	context.origin = _squad.get_front_point(slot.hero_index)
	context.point = point
	context.direction = direction
	context.target_hero = target_hero
	context.monsters = _monsters
	context.squad = _squad
	context.fx = self
	context.damage_multiplier = _squad.get_skill_multiplier(slot.hero_index)
	context.damage_bonus = _squad.get_skill_damage_bonus(slot.hero_index)
	context.monster_direction = monster_direction
	context.field = field
	slot.skill.cast(context)
	# 스킬 동작 동안 조준한 쪽을 본다 (방향 스킬은 쏜 쪽, 위치·영웅 스킬은 그곳, 즉시 스킬은 몬스터가 오는 쪽).
	var aim: Vector2 = direction if slot.skill.targeting == SkillData.Targeting.DIRECTION else point - context.origin
	if slot.skill.targeting == SkillData.Targeting.INSTANT or aim.length() < 4.0:
		aim = -monster_direction
	_squad.play_action(slot.hero_index, HeroSprite.SKILL, aim)
	if slot.from_scroll:
		_slots.erase(slot)
		queue_redraw()
		state_changed.emit()
		return

	if slot.skill.charges > 1:
		slot.charges_left -= 1
		if slot.charges_left > 0:
			# 연속 사용: 제한 시간 안에 한 번 더 쓸 수 있다. 쿨타임은 아직 돌지 않는다.
			slot.window_left = slot.skill.charge_window
			queue_redraw()
			return
	_start_cooldown(slot)
	queue_redraw()


func _start_cooldown(slot: Slot) -> void:
	slot.cooldown_left = _squad.get_skill_cooldown(slot.hero_index, slot.skill)
	slot.charges_left = maxi(slot.skill.charges, 1)
	slot.window_left = 0.0


func _process(delta: float) -> void:
	_update_flashes(delta)
	if _aiming != null or _choosing >= 0:
		# 선택 이펙트가 깜빡이고 영웅을 따라 움직이도록 계속 다시 그린다.
		_effect_time += delta
		queue_redraw()
		if _aiming != null and not _squad.is_alive(_aiming.hero_index):
			cancel_aim()
	if not active:
		return
	for slot: Slot in _slots:
		slot.cooldown_left = maxf(slot.cooldown_left - delta, 0.0)
		if slot.window_left > 0.0:
			slot.window_left -= delta
			if slot.window_left <= 0.0:
				# 제한 시간 안에 다시 쓰지 않으면 쿨타임이 돈다.
				_start_cooldown(slot)
		if slot.auto and _is_ready(slot):
			_auto_cast(slot)


## 자동 사용 (임시 규칙). 쓸 대상이 없으면 기다린다.
##  - POINT, DIRECTION: 성벽에 가장 가까운 몬스터 (POINT는 사거리 안)
##  - INSTANT: 전장에 몬스터가 있으면
##  - HERO: 체력 비율이 가장 낮은 다친 영웅
func _auto_cast(slot: Slot) -> void:
	var origin: Vector2 = _squad.get_front_point(slot.hero_index)
	match slot.skill.targeting:
		SkillData.Targeting.INSTANT:
			if not _monsters.is_empty():
				_cast(slot, origin, Vector2.UP, -1)
		SkillData.Targeting.HERO:
			var target: int = _squad.most_injured()
			if target >= 0:
				_cast(slot, _squad.get_front_point(target), Vector2.UP, target)
		SkillData.Targeting.POINT:
			var monster: Monster = _closest_to_wall(origin, slot.skill.get_cast_range_px())
			if monster != null:
				_cast(slot, monster.position, Vector2.UP, -1)
		SkillData.Targeting.DIRECTION:
			var monster: Monster = _closest_to_wall(origin, 0.0)
			if monster != null:
				_cast(slot, origin, origin.direction_to(monster.get_center()), -1)


func _closest_to_wall(origin: Vector2, reach: float) -> Monster:
	var best: Monster = null
	for monster: Monster in _monsters:
		# 숲에 가려진 몬스터는 자동 사용이 노리지 않는다.
		if monster.is_in_forest():
			continue
		if reach > 0.0 and Units.ground_distance(origin, monster.position, ground_squash) > reach:
			continue
		if best == null or monster.position.y > best.position.y:
			best = monster
	return best


func _update_flashes(delta: float) -> void:
	if _flashes.is_empty():
		return
	for flash: Dictionary in _flashes:
		flash["time"] = float(flash["time"]) - delta
	_flashes = _flashes.filter(func(flash: Dictionary) -> bool: return float(flash["time"]) > 0.0)
	queue_redraw()


func _draw() -> void:
	for flash: Dictionary in _flashes:
		_draw_flash(flash)
	if _aiming != null:
		_draw_aim(_aiming)
	elif _choosing >= 0:
		_draw_choosing(_choosing)


func _draw_flash(flash: Dictionary) -> void:
	var t: float = 1.0 - float(flash["time"]) / float(flash["duration"])
	var color: Color = flash["color"]
	var alpha: float = 1.0 - t
	match String(flash["kind"]):
		"circle":
			var radius: float = flash["radius"]
			_draw_ground_disc(flash["point"], radius * (0.6 + 0.4 * t), Color(color, alpha * 0.35))
			_draw_ground_ring(flash["point"], radius, 0.0, TAU, Color(color, alpha))
		"ring":
			_draw_ground_ring(flash["point"], float(flash["radius"]) * (0.3 + 0.7 * t), 0.0, TAU, Color(color, alpha), float(flash["squash"]))
		"line":
			draw_line(flash["from"], flash["to"], Color(color, alpha), float(flash["width"]))
		"rect":
			var size: Vector2 = flash["size"]
			var rect: Rect2 = Rect2(Vector2(flash["point"]) - size * 0.5, size)
			draw_rect(rect, Color(color, alpha * 0.35))
			draw_rect(rect, Color(color, alpha), false, 1.0)
		"screen":
			draw_rect(Rect2(0, Battlefield.FOREST_TOP, Battlefield.SCREEN_WIDTH,
					Battlefield.WALL_BOTTOM - Battlefield.FOREST_TOP), Color(color, alpha * 0.18))


func _draw_aim(slot: Slot) -> void:
	_draw_selected_hero(slot.hero_index)
	var origin: Vector2 = _squad.get_front_point(slot.hero_index)
	var mouse: Vector2 = _aim_point.round()
	match slot.skill.targeting:
		SkillData.Targeting.POINT:
			var reach: float = slot.skill.get_cast_range_px()
			if reach > 0.0:
				_draw_ground_ring(origin, reach, PI, TAU, RANGE_COLOR)
			var point: Vector2 = _clamp_to_range(slot, mouse).round()
			draw_dashed_line(origin, point, Color(SELECT_COLOR, 0.6), 1.0, 3.0)
			_draw_point_area(slot, point)
		SkillData.Targeting.HERO:
			var target: int = _squad.hero_at_point(mouse)
			if target >= 0:
				var body: Rect2 = _squad.get_body_rect(target)
				draw_rect(body.grow(2.0), HERO_TARGET_COLOR, false, 1.0)
				draw_dashed_line(origin, Vector2(body.get_center().x, body.position.y),
						Color(HERO_TARGET_COLOR, 0.7), 1.0, 3.0)
		SkillData.Targeting.DIRECTION:
			if origin.distance_to(mouse) >= 1.0:
				var to: Vector2 = origin + origin.direction_to(mouse) * DIRECTION_PREVIEW_LENGTH
				draw_line(origin, to, AIM_FILL, maxf(slot.skill.get_line_width_px(), 1.0))
				draw_dashed_line(origin, to, AIM_COLOR, 1.0, 4.0)


## 조준 중인(선택된) 영웅 표시: 깜빡이는 테두리 + 머리 위에서 흔들리는 표식.
func _draw_selected_hero(hero_index: int) -> void:
	var body: Rect2 = _squad.get_body_rect(hero_index)
	var pulse: float = 0.55 + 0.45 * sin(_effect_time * TAU * SELECT_PULSE_HZ)
	draw_rect(body.grow(2.0), Color(SELECT_COLOR, pulse), false, 1.0)
	draw_rect(body.grow(3.0), Color(SELECT_COLOR, pulse * 0.4), false, 1.0)
	var bob: float = roundf(sin(_effect_time * TAU * SELECT_BOB_HZ) * 1.5)
	var tip: Vector2 = Vector2(body.get_center().x, body.position.y - 4.0 + bob)
	draw_colored_polygon(PackedVector2Array([
		tip, tip + Vector2(-4.0, -5.0), tip + Vector2(4.0, -5.0)
	]), SELECT_COLOR)


## 위치 지정 스킬의 조준 범위: 원(범위 피해) 또는 사각형(사각 범위 피해).
func _draw_point_area(slot: Slot, point: Vector2) -> void:
	var rect_size: Vector2 = slot.skill.get_aim_rect_px(monster_direction)
	if rect_size != Vector2.ZERO:
		var rect: Rect2 = Rect2(point - rect_size * 0.5, rect_size)
		draw_rect(rect, AIM_FILL)
		draw_rect(rect, AIM_COLOR, false, 1.0)
		return
	var radius: float = slot.skill.get_aim_radius_px()
	_draw_ground_disc(point, radius, AIM_FILL)
	_draw_ground_ring(point, radius, 0.0, TAU, AIM_COLOR)


## 바닥의 원(반지름 radius)을 세로 ground_squash배 타원으로 칠한다.
func _draw_ground_disc(center: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = _ground_ellipse(center, radius, 0.0, TAU, 40)
	points.remove_at(points.size() - 1)
	draw_colored_polygon(points, color)


## 바닥의 원 테두리(from~to 각도)를 세로 ground_squash배 타원으로 그린다.
func _draw_ground_ring(center: Vector2, radius: float, from: float, to: float, color: Color, squash: float = -1.0) -> void:
	draw_polyline(_ground_ellipse(center, radius, from, to, 48, squash), color, 1.0)


## squash가 0보다 작으면 ground_squash.
func _ground_ellipse(center: Vector2, radius: float, from: float, to: float, steps: int, squash: float = -1.0) -> PackedVector2Array:
	var s: float = ground_squash if squash < 0.0 else squash
	var points: PackedVector2Array = []
	for i: int in steps + 1:
		var a: float = lerpf(from, to, float(i) / float(steps))
		points.append(center + Vector2(cos(a) * radius, sin(a) * radius * s))
	return points


# --- 스크롤 (룰렛으로 얻는 인스턴트 아이템) ----------------------------

## 스크롤을 얻는다: 그 디펜스에서 한 번 쓸 수 있다. 주인공(첫 영웅) 자리에서 쓴다.
func add_scroll(skill: SkillData) -> void:
	var slot: Slot = Slot.new(0, skill, HeroRules.Stage.BASE)
	slot.from_scroll = true
	_slots.append(slot)
	state_changed.emit()


## 가진 스크롤 (먼저 얻은 순서).
func get_scrolls() -> Array[Slot]:
	var list: Array[Slot] = []
	for slot: Slot in _slots:
		if slot.from_scroll:
			list.append(slot)
	return list


## index번째 스크롤의 조준을 시작한다 (오른쪽 인스턴트 아이템 칸, 단축키 Q는 첫 칸). 다시 누르면 취소.
func request_scroll(index: int = 0) -> void:
	var scrolls: Array[Slot] = get_scrolls()
	if index < 0 or index >= scrolls.size() or not active:
		return
	var slot: Slot = scrolls[index]
	if slot.skill.targeting == SkillData.Targeting.INSTANT:
		_aiming = null
		_cast(slot, _squad.get_front_point(slot.hero_index), Vector2.UP, -1)
		state_changed.emit()
		return
	_aiming = null if _aiming == slot else slot
	queue_redraw()
	state_changed.emit()


# --- 숫자키로 스킬 고르기 ------------------------------------------------

## 숫자키(영웅 번호): 장비 스킬이 없는 영웅은 바로 영웅 스킬을 조준한다.
## 장비 스킬이 있는 영웅은 한 번 누르면 고르는 중이 되고, 한 번 더 누르면 영웅 스킬, 스페이스를 누르면 장비 스킬을 조준한다.
func key_hero(hero_index: int) -> void:
	var item_slot: Slot = get_item_slot(hero_index)
	if item_slot == null or _choosing == hero_index:
		_choosing = -1
		request_aim(hero_index)
		return
	if not _squad.is_alive(hero_index):
		return
	_aiming = null
	_choosing = hero_index
	_effect_time = 0.0
	queue_redraw()
	state_changed.emit()


## 스페이스: 고르는 중인 영웅이 있으면 그 영웅의 장비 스킬을 조준하고 true. 없으면 false.
func key_space() -> bool:
	if _choosing < 0:
		return false
	var hero_index: int = _choosing
	_choosing = -1
	request_aim(hero_index, true)
	return true


func is_choosing() -> bool:
	return _choosing >= 0


## 고르는 중인 영웅: 선택 표시와, 머리 위에 두 가지 스킬의 단축키 안내.
func _draw_choosing(hero_index: int) -> void:
	if not _squad.is_alive(hero_index):
		_choosing = -1
		return
	_draw_selected_hero(hero_index)
	var hero_slot: Slot = get_slot(hero_index)
	var item_slot: Slot = get_item_slot(hero_index)
	var body: Rect2 = _squad.get_body_rect(hero_index)
	var font: Font = ThemeDB.fallback_font
	var lines: PackedStringArray = [
		"%d: %s" % [hero_index + 1, hero_slot.skill.display_name if hero_slot != null else "-"],
		"스페이스: %s" % (item_slot.skill.display_name if item_slot != null else "-"),
	]
	for i: int in lines.size():
		var text: String = lines[i]
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var pos: Vector2 = Vector2(body.get_center().x - width * 0.5, body.position.y - 22.0 + i * 9.0).round()
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color(0, 0, 0, 0.9))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, SELECT_COLOR)
