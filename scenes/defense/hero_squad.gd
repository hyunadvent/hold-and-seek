class_name HeroSquad
extends Node2D
## 성벽 위 영웅들의 전투 상태: 체력과 보호막, 기본 공격, 주인공 버프.
## 영웅의 몸은 Battlefield가 그리고, 여기서는 체력 막대와 공격·치유 연출을 그린다.

## 영웅의 체력이 0이 되어 쓰러질 때 보낸다.
signal hero_died(hero_index: int)
## 영웅 머리 위에 숫자를 띄운다: 보스 액티브 스킬 피해(is_heal = false), 치유(is_heal = true).
signal hero_number(point: Vector2, amount: float, is_heal: bool)

## 체력 막대 (연출 값).
## 원거리 영웅이 성벽에 붙은 몬스터를 쫓을 때 사거리의 몇 배 거리에서 멈추는지 (끝에 걸리지 않게 조금 안쪽).
const RANGED_CHASE_MARGIN: float = 0.85
const HP_BAR_HEIGHT: float = 2.0
const COLOR_HP_BACK: Color = Color(0.1, 0.1, 0.12, 0.9)
const COLOR_HP: Color = Color("5fd35f")
const COLOR_HP_LOW: Color = Color("e05050")
const COLOR_SHIELD: Color = Color("d8f0ff")
## 버프 그림(BuffEffect.hero_vfx) 속 견본 캐릭터의 키(px). 영웅 몸 높이에 맞춰 키운다.
const BUFF_VFX_HEIGHT: float = 38.0
## 영웅 그림 1배의 키(px, 머리 위 ~ 발밑. 크리스 그림에서 잰 값).
const HERO_SPRITE_HEIGHT: float = 21.0
## 근접 공격 연출 시간(초).
const MELEE_FLASH_TIME: float = 0.15
## [임시] 장비로 줄일 수 있는 쿨타임의 최대 비율 (80%).
const MAX_COOLDOWN_CUT: float = 0.8


class HeroState:
	var data: HeroData
	var hp: float = 0.0
	## 장비까지 더한 최대 체력과, 장비가 더하는 기본 공격·스킬 피해.
	var max_hp: float = 0.0
	var item_attack: float = 0.0
	var item_skill_damage: float = 0.0
	var defense: float = 0.0
	## 장비의 쿨타임 감소 비율 (0.1 = 10% 짧아짐).
	var basic_cooldown_cut: float = 0.0
	var skill_cooldown_cut: float = 0.0
	var shield: float = 0.0
	var shield_left: float = 0.0
	var attack_timer: float = 0.0
	var alive: bool = true
	## 스프라이트로 보일 한 번만 하는 동작 (HeroSprite.ATTACK 등, 없으면 &"")과 시작하고 지난 시간(초).
	var action: StringName = &""
	var action_time: float = 0.0


## 영웅이 있는 곳 (버프 대상 판단용).
enum Zone { WALL, FIELD, CLIMBING }


class BuffState:
	var attack_bonus: float = 0.0
	var skill_bonus: float = 0.0
	var time_left: float = 0.0
	## 버프를 건 영웅. 이 영웅이 있는 곳(성벽 위 / 성벽 아래)에 따라 받는 대상이 달라진다.
	var caster: int = -1
	## 버프가 닿는 동안 받는 영웅마다 붙어 있는 되풀이 그림 (없으면 금색 테두리만).
	var hero_vfx: SkillVfx


## 전투 중일 때만 기본 공격을 한다.
var active: bool = false

var _heroes: Array[HeroState] = []
var _buffs: Array[BuffState] = []
var _monsters: Array[Monster] = []
## 근접 공격 연출: [중심, 반지름, 남은 시간]
var _melee_flashes: Array[Array] = []
## 직사각형 근접 공격 연출: [범위 Rect2, 남은 시간]
var _rect_flashes: Array[Array] = []
var _time: float = 0.0
## 버프 그림: 영웅 번호 → 그 영웅 발밑에 붙은 VfxSprite.
var _buff_auras: Dictionary = {}


## 영웅들을 세운다. 다시 부르면(영웅 배치 변경) 전에 세운 영웅과 버프를 지우고 새로 세운다.
func setup(heroes: Array[HeroData], monsters: Array[Monster]) -> void:
	_monsters = monsters
	_heroes.clear()
	_buffs.clear()
	_update_buff_auras()
	for data: HeroData in heroes:
		var state: HeroState = HeroState.new()
		state.data = data
		var stats: Dictionary = _item_stats(data)
		state.max_hp = data.max_hp + float(stats["max_hp"])
		state.item_attack = float(stats["attack"])
		state.item_skill_damage = float(stats["skill_damage"])
		state.defense = data.defense + float(stats["defense"])
		state.basic_cooldown_cut = float(stats["basic_cooldown_cut"])
		state.skill_cooldown_cut = float(stats["skill_cooldown_cut"])
		state.hp = state.max_hp
		_heroes.append(state)


## 스프라이트 동작을 처음부터 보여 준다 (공격, 스킬, 쓰러짐).
## aim: 그 동작 동안 바라볼 쪽 (겨눈 몬스터·조준한 곳. 없으면 그대로).
func play_action(hero_index: int, action: StringName, aim: Vector2 = Vector2.ZERO) -> void:
	if hero_index < 0 or hero_index >= _heroes.size():
		return
	_heroes[hero_index].action = action
	_heroes[hero_index].action_time = 0.0
	if aim != Vector2.ZERO:
		_face(hero_index, aim)


## 그 영웅이 aim 쪽을 보게 한다. 탐색 전투(BattleSquad)는 늘 오른쪽을 보므로 하지 않는다.
func _face(hero_index: int, aim: Vector2) -> void:
	var field: Battlefield = _battlefield()
	if field != null:
		field.set_hero_aim(hero_index, aim)


func count() -> int:
	return _heroes.size()


func get_state(hero_index: int) -> HeroState:
	return _heroes[hero_index]


func is_alive(hero_index: int) -> bool:
	return hero_index >= 0 and hero_index < _heroes.size() and _heroes[hero_index].alive


## 영웅 몸이 지금 차지하는 사각형.
func get_body_rect(hero_index: int) -> Rect2:
	return _battlefield().get_hero_body_rect(hero_index)


## 영웅의 앞쪽 가운데 (전장 쪽). 기본 공격과 스킬이 여기서 나간다.
func get_front_point(hero_index: int) -> Vector2:
	var body: Rect2 = get_body_rect(hero_index)
	return Vector2(body.get_center().x, body.position.y)


## 성벽 위에 서 있는지 (사다리로 뛰어가거나 오르내리는 중은 아니다).
func is_on_wall(hero_index: int) -> bool:
	return _battlefield().is_hero_on_wall(hero_index)


## 사다리를 오르내리는 중인지.
func is_climbing(hero_index: int) -> bool:
	return _battlefield().is_hero_climbing(hero_index)


## 성벽 앞(전장)에 내려가 있는지.
func is_in_field(hero_index: int) -> bool:
	return _battlefield().is_hero_in_field(hero_index)


## 속박되어 있는지.
func is_rooted(hero_index: int) -> bool:
	return _battlefield().is_hero_rooted(hero_index)


## 속박 (보스 스킬): 전장의 영웅을 sec초 동안 걷지 못하게 한다.
func root_hero(hero_index: int, sec: float) -> void:
	_battlefield().root_hero(hero_index, sec)


## 몬스터 시야 안에 들어온, 전장에 내려가 있는 살아 있는 영웅 중 가장 가까운 영웅. 없으면 -1.
func find_field_hero_in_sight(point: Vector2, sight_px: float) -> int:
	var best: int = -1
	var best_distance: float = INF
	for i: int in _heroes.size():
		if not _heroes[i].alive or not is_in_field(i):
			continue
		var distance: float = point.distance_to(get_body_rect(i).get_center())
		if distance <= sight_px and distance < best_distance:
			best = i
			best_distance = distance
	return best


## 그 위치에 서 있는 살아 있는 영웅 번호. 없으면 -1.
func hero_at_point(point: Vector2) -> int:
	for i: int in _heroes.size():
		if _heroes[i].alive and get_body_rect(i).grow(4.0).has_point(point):
			return i
	return -1


## 체력 비율이 가장 낮은 다친 영웅. 다친 영웅이 없으면 -1.
func most_injured() -> int:
	var best: int = -1
	var best_ratio: float = 1.0
	for i: int in _heroes.size():
		var state: HeroState = _heroes[i]
		if not state.alive:
			continue
		var ratio: float = state.hp / state.max_hp
		if ratio < best_ratio:
			best = i
			best_ratio = ratio
	return best


## 병사(화살)의 공격력 배율. 병사는 화면 밖 양옆 성벽에 있어서, 버프를 건 영웅이 성벽 위에 있을 때만 받는다.
func get_troop_multiplier() -> float:
	var bonus: float = 0.0
	for buff: BuffState in _buffs:
		if is_alive(buff.caster) and _zone(buff.caster) == Zone.WALL:
			bonus += buff.attack_bonus
	return 1.0 + bonus


## 이 영웅의 기본 공격 배율. 버프를 건 영웅과 같은 곳(성벽 위 / 성벽 아래)에 있을 때만 받는다.
func get_attack_multiplier(hero_index: int) -> float:
	var bonus: float = 0.0
	for buff: BuffState in _buffs:
		if is_in_buff(buff, hero_index):
			bonus += buff.attack_bonus
	return 1.0 + bonus


## 이 영웅의 액티브 스킬 공격력 배율. 버프를 건 영웅과 같은 곳에 있을 때만 받는다.
func get_skill_multiplier(hero_index: int) -> float:
	var bonus: float = 0.0
	for buff: BuffState in _buffs:
		if is_in_buff(buff, hero_index):
			bonus += buff.skill_bonus
	return 1.0 + bonus


## 이 영웅이 버프를 받는지. 버프를 건 영웅이 성벽 위면 성벽 위 영웅, 성벽 아래면 성벽 아래 영웅이 받는다.
## 사다리를 오르내리는 중에는 버프를 건 영웅도, 받는 영웅도 해당하지 않는다.
func is_in_buff(buff: BuffState, hero_index: int) -> bool:
	if not is_alive(buff.caster) or not is_alive(hero_index):
		return false
	var zone: Zone = _zone(buff.caster)
	return zone != Zone.CLIMBING and _zone(hero_index) == zone



## 영웅이 있는 곳. 성벽 위에서 사다리로 뛰어가는 중은 성벽 위, 성벽 아래에서 사다리로 가는 중은 성벽 아래다.
func _zone(hero_index: int) -> Zone:
	if is_climbing(hero_index):
		return Zone.CLIMBING
	if is_in_field(hero_index):
		return Zone.FIELD
	return Zone.WALL


func add_buff(attack_bonus: float, skill_bonus: float, duration: float, caster: int, hero_vfx: SkillVfx = null) -> void:
	var buff: BuffState = BuffState.new()
	buff.attack_bonus = attack_bonus
	buff.skill_bonus = skill_bonus
	buff.time_left = duration
	buff.caster = caster
	buff.hero_vfx = hero_vfx
	_buffs.append(buff)


## 버프 그림을 지금 버프를 받는 영웅에게만 붙여 둔다 (버프는 매 순간 다시 판단하므로 그림도 따라 붙었다 떨어진다).
## 크기는 영웅 키에 맞춘다 (그림의 견본 캐릭터 키 38px = 영웅 몸 높이, hero_scale배).
func _update_buff_auras() -> void:
	for key: int in _buff_auras.keys():
		if key >= _heroes.size():
			(_buff_auras[key] as VfxSprite).queue_free()
			_buff_auras.erase(key)
	for i: int in _heroes.size():
		var vfx: SkillVfx = null
		for buff: BuffState in _buffs:
			if buff.hero_vfx != null and is_in_buff(buff, i):
				vfx = buff.hero_vfx
				break
		var sprite: VfxSprite = _buff_auras.get(i) as VfxSprite
		if sprite != null and (vfx == null or sprite.vfx != vfx):
			sprite.queue_free()
			_buff_auras.erase(i)
			sprite = null
		if vfx == null:
			continue
		if sprite == null:
			sprite = VfxSprite.new()
			sprite.setup(vfx, Vector2.ZERO, 1.0)
			sprite.set_end_time(INF)
			add_child(sprite)
			_buff_auras[i] = sprite
		var anchor: Dictionary = get_vfx_anchor(i)
		sprite.position = anchor["feet"]
		sprite.scale = Vector2.ONE * vfx.hero_scale * float(anchor["height"]) / BUFF_VFX_HEIGHT


## 영웅 몸에 붙는 이펙트를 놓는 곳: {"feet": 발밑, "height": 보이는 키(px)}.
## 영웅 그림이 있으면 그림의 발밑과 키에, 없으면 몸 사각형에 맞춘다 (버프 기운, 치유·보호막 그림).
func get_vfx_anchor(hero_index: int) -> Dictionary:
	if _heroes[hero_index].data.sprite_frames != null:
		var anchor: Dictionary = get_sprite_anchor(hero_index)
		return { "feet": anchor["feet"], "height": HERO_SPRITE_HEIGHT * float(anchor["scale"]) }
	var body: Rect2 = get_body_rect(hero_index)
	return { "feet": Vector2(body.get_center().x, body.end.y), "height": body.size.y }


## 영웅 그림이 놓인 곳: {"feet": 발밑, "scale": 그림 배율}. 탐색 전투는 따로 정한다 (BattleSquad).
func get_sprite_anchor(hero_index: int) -> Dictionary:
	return _battlefield().get_hero_sprite_point(hero_index)


func add_shield(hero_index: int, amount: float, duration: float) -> void:
	if not is_alive(hero_index):
		return
	var state: HeroState = _heroes[hero_index]
	# 다시 걸면 새로 걸린 만큼으로 바뀐다 (겹치지 않는다).
	state.shield = amount
	state.shield_left = duration


func heal(hero_index: int, amount: float) -> void:
	if not is_alive(hero_index):
		return
	var state: HeroState = _heroes[hero_index]
	var before: float = state.hp
	state.hp = minf(state.hp + amount, state.max_hp)
	# 실제로 회복된 양만 보인다 (체력이 가득 차 있으면 숫자가 뜨지 않는다).
	hero_number.emit(_number_point(hero_index), state.hp - before, true)


## 영웅이 피해를 받는다. 보호막이 먼저 깎인다.
## show_number가 켜져 있으면 머리 위에 피해 숫자를 띄운다 (보스 액티브 스킬).
func damage_hero(hero_index: int, amount: float, show_number: bool = false) -> void:
	if not is_alive(hero_index):
		return
	# 방어력(영웅 + 장비)만큼 줄어든다. 보호막은 줄어든 피해를 먼저 받는다.
	amount = Units.apply_defense(amount, get_defense(hero_index))
	if show_number:
		hero_number.emit(_number_point(hero_index), amount, false)
	var state: HeroState = _heroes[hero_index]
	var absorbed: float = minf(state.shield, amount)
	state.shield -= absorbed
	state.hp -= amount - absorbed
	if state.hp <= 0.0:
		state.hp = 0.0
		state.alive = false
		state.shield = 0.0
		play_action(hero_index, HeroSprite.DEATH)
		_battlefield().set_hero_alive(hero_index, false)
		hero_died.emit(hero_index)


## 방금 기본 공격을 겨눈 쪽 (_try_attack이 정한다). 그 공격 동작 동안 그쪽을 본다.
var _attack_aim: Vector2 = Vector2.UP


func _battlefield() -> Battlefield:
	return get_parent() as Battlefield


func _process(delta: float) -> void:
	_time += delta
	for buff: BuffState in _buffs:
		buff.time_left -= delta
	_buffs = _buffs.filter(func(buff: BuffState) -> bool: return buff.time_left > 0.0)
	_update_buff_auras()
	for state: HeroState in _heroes:
		state.action_time += delta
		if state.shield_left > 0.0:
			state.shield_left -= delta
			if state.shield_left <= 0.0:
				state.shield = 0.0
	for flash: Array in _melee_flashes:
		flash[2] -= delta
	_melee_flashes = _melee_flashes.filter(func(flash: Array) -> bool: return flash[2] > 0.0)
	for flash: Array in _rect_flashes:
		flash[1] -= delta
	_rect_flashes = _rect_flashes.filter(func(flash: Array) -> bool: return flash[1] > 0.0)
	if active:
		_update_attacks(delta)
	queue_redraw()


## 근접 영웅(원거리 영웅은 _update_ranged_chase): 성벽에 몬스터가 붙어 있으면 자기 자리를 떠나 그 몬스터에게 걸어가고,
## 붙어 있는 몬스터가 없으면 자기 자리로 돌아간다.
## 우선순위: 지금 서 있는 곳이 아니라 자기 자리(원래 위치)에서 가장 가까운 몬스터.
func _update_melee_chase() -> void:
	for i: int in _heroes.size():
		var state: HeroState = _heroes[i]
		var attack: BasicAttackData = state.data.basic_attack
		if attack == null:
			continue
		if attack.kind != BasicAttackData.Kind.MELEE:
			_update_ranged_chase(i)
			continue
		if not state.alive:
			_battlefield().clear_hero_chase(i)
			continue
		# 쫓기는 성벽 위에서만 한다. 전장에 내려간 영웅은 그 자리에서만 싸운다.
		if not _battlefield().is_hero_on_wall(i):
			continue
		var home_x: float = _battlefield().get_hero_x(i)
		var target: Monster = null
		for monster: Monster in _monsters:
			if monster.position.y < monster.get_wall_stop_y() - 0.5:
				continue
			if target == null or absf(monster.position.x - home_x) < absf(target.position.x - home_x):
				target = monster
		if target != null:
			_battlefield().set_hero_chase(i, target.position.x, Units.to_px(state.data.move_speed))
		else:
			_battlefield().clear_hero_chase(i)


## 원거리 영웅: 성벽을 공격하는 몬스터(성벽에 붙은 근접 몬스터, 사거리에서 성벽을 쏘는 원거리 몬스터)가 사거리 밖이면,
## 성벽 위를 걸어 사거리가 닿는 곳까지 간다.
## 사거리 안에 들어오면 그 자리에 서서 쏘고, 성벽에 붙은 몬스터가 없으면 자기 자리로 돌아간다.
## 노리는 몬스터: 근접 영웅과 같이 자기 자리에서 가장 가까운, 성벽에 붙은 몬스터.
func _update_ranged_chase(i: int) -> void:
	var state: HeroState = _heroes[i]
	if not state.alive:
		_battlefield().clear_hero_chase(i)
		return
	if not _battlefield().is_hero_on_wall(i):
		return
	var home_x: float = _battlefield().get_hero_x(i)
	var target: Monster = null
	for monster: Monster in _monsters:
		# 성벽에 붙은 근접 몬스터뿐 아니라, 사거리에서 성벽을 쏘는 원거리 몬스터도 쫓는다.
		if not monster.is_attacking_wall():
			continue
		if target == null or absf(monster.position.x - home_x) < absf(target.position.x - home_x):
			target = monster
	if target == null:
		_battlefield().clear_hero_chase(i)
		return
	var origin: Vector2 = get_front_point(i)
	var center: Vector2 = target.get_center()
	var reach: float = Units.to_px(state.data.basic_attack.attack_range) + target.get_radius()
	if origin.distance_to(center) <= reach:
		# 이미 닿는다: 지금 자리에 선다.
		_battlefield().set_hero_chase(i, origin.x, Units.to_px(state.data.move_speed))
		return
	# 닿는 곳: 몬스터에서 가로로 (사거리에 조금 여유를 둔) 만큼 떨어진 자리.
	var dy: float = absf(center.y - origin.y)
	var dx: float = sqrt(maxf(reach * reach - dy * dy, 0.0)) * RANGED_CHASE_MARGIN
	var side: float = signf(origin.x - center.x) if not is_zero_approx(origin.x - center.x) else 1.0
	_battlefield().set_hero_chase(i, center.x + side * dx, Units.to_px(state.data.move_speed))


## 근접 영웅 기본 공격이 닿는 가장 긴 거리(px, 몸 가운데부터. 반원은 반지름, 직사각형은 길이). 근접 영웅이 없으면 0.
## 보스는 이보다 멀리서 때린다 (Monster._melee_reach_to_hero).
func get_max_melee_reach_px() -> float:
	var best: float = 0.0
	for state: HeroState in _heroes:
		var attack: BasicAttackData = state.data.basic_attack
		if attack == null or attack.kind != BasicAttackData.Kind.MELEE:
			continue
		var reach: float = Units.to_px(attack.rect_length) if attack.is_rect() else Units.to_px(attack.area) * 0.5
		best = maxf(best, reach)
	return best


func _update_attacks(delta: float) -> void:
	_update_melee_chase()
	for i: int in _heroes.size():
		var state: HeroState = _heroes[i]
		var attack: BasicAttackData = state.data.basic_attack
		if not state.alive or attack == null:
			continue
		# 사다리를 오르내리는 동안은 공격하지 않는다.
		if _battlefield().is_hero_climbing(i):
			continue
		state.attack_timer -= delta
		if state.attack_timer > 0.0:
			continue
		if _try_attack(i, attack):
			state.attack_timer = get_basic_cooldown(i)
			play_action(i, HeroSprite.ATTACK, _attack_aim)
		else:
			# 칠 몬스터가 없으면 준비된 채로 기다린다.
			state.attack_timer = 0.0


## 직사각형 근접 공격: origin에서 facing으로 뻗은 직사각형 안의 몬스터를 모두 친다. 하나라도 맞으면 true.
func _rect_attack(origin: Vector2, facing: Vector2, attack: BasicAttackData, damage: float) -> bool:
	var hit: bool = false
	for monster: Monster in _monsters.duplicate():
		if attack.rect_hits(origin, facing, monster.get_center(), monster.get_radius()):
			monster.take_damage(damage, attack.element, false)
			hit = true
	if hit and not show_melee_vfx(attack, origin, facing, Units.to_px(attack.rect_length)):
		_rect_flashes.append([attack.get_rect_px(origin, facing), MELEE_FLASH_TIME])
	return hit


## 근접 공격 이펙트 그림을 보여 준다. 그림이 없으면 false (그때는 범위 테두리를 그린다).
## reach = 공격 범위 길이(px): 직사각형은 길이, 반원은 반지름.
func show_melee_vfx(attack: BasicAttackData, origin: Vector2, facing: Vector2, reach: float) -> bool:
	if attack.vfx == null:
		return false
	var angle: float = facing.angle() if attack.vfx_rotate else 0.0
	var sprite: VfxSprite = VfxSprite.new()
	sprite.setup(attack.vfx, origin + facing * reach * attack.vfx_forward, reach / attack.vfx.blast_radius, angle)
	# 왼쪽을 볼 때는 뒤집힌 채 돌아가지 않게 거울처럼 비춘다.
	if attack.vfx_rotate and facing.x < -0.01:
		sprite.scale.y = -sprite.scale.y
	add_child(sprite)
	return true


func _try_attack(hero_index: int, attack: BasicAttackData) -> bool:
	_attack_aim = Vector2.UP
	var origin: Vector2 = get_front_point(hero_index)
	var reach: float = Units.to_px(attack.attack_range)
	var damage: float = get_basic_damage(hero_index) * get_attack_multiplier(hero_index)
	# 성벽 아래(전장)에 내려간 영웅은 자기 자리에서 가장 가까운 몬스터를 노린다.
	var field: bool = is_in_field(hero_index)
	var nearest: Monster = null
	if field:
		nearest = _nearest_monster(get_body_rect(hero_index).get_center())
	if attack.is_rect():
		# 바라보는 방향(디펜스에서는 위, 몬스터 쪽)으로 뻗은 직사각형 안의 몬스터를 모두 친다.
		# 전장에서는 가장 가까운 몬스터 쪽(상하좌우 중 가까운 방향)으로 뻗는다.
		var facing: Vector2 = Vector2.UP
		if nearest != null:
			facing = _cardinal(nearest.get_center() - origin)
		_attack_aim = facing
		return _rect_attack(origin, facing, attack, damage)
	if attack.kind == BasicAttackData.Kind.MELEE:
		# 앞쪽 반원(지름 = 범위) 안의 몬스터를 모두 친다.
		# 전장에 내려가 있으면 몬스터가 옆에서도 붙으므로 몸 가운데를 기준으로 한다.
		# 전장에서는 가장 가까운 몬스터 쪽 반원을 친다.
		reach = Units.to_px(attack.area) * 0.5
		var facing: Vector2 = Vector2.UP
		if field:
			origin = get_body_rect(hero_index).get_center()
			if nearest != null and nearest.get_center() != origin:
				facing = origin.direction_to(nearest.get_center())
		var hit: bool = false
		for monster: Monster in _monsters.duplicate():
			var center: Vector2 = monster.get_center()
			if (center - origin).dot(facing) < -monster.get_radius():
				continue
			if origin.distance_to(center) <= reach + monster.get_radius():
				monster.take_damage(damage, attack.element, false)
				hit = true
		if hit and not show_melee_vfx(attack, origin, facing, reach):
			_melee_flashes.append([origin, reach, MELEE_FLASH_TIME])
		_attack_aim = facing
		return hit

	# 원거리: 사거리 안에서 성벽에 가장 가까운 몬스터를 노린다.
	# 전장에 내려가 있으면 사거리 안에서 자기 자리에 가장 가까운 몬스터를 노린다.
	var target: Monster = null
	var best_distance: float = INF
	for monster: Monster in _monsters:
		if monster.is_doomed():
			continue
		var distance: float = origin.distance_to(monster.get_center())
		if distance > reach + monster.get_radius():
			continue
		if field:
			if distance < best_distance:
				target = monster
				best_distance = distance
		elif target == null or monster.position.y > target.position.y:
			target = monster
	if target == null:
		return false
	var projectile: HeroProjectile = HeroProjectile.new()
	# 겨눈 몬스터 쪽을 보고 쏜다. 그 방향 그림에 정해진 곳(멀린의 지팡이 끝 등)이 있으면 거기서 나간다.
	# 사거리는 몸 앞쪽 가운데에서 잰다.
	_attack_aim = target.get_center() - origin
	var sprite: Dictionary = _battlefield().get_hero_sprite_point(hero_index)
	projectile.position = HeroSprite.attack_point(_heroes[hero_index].data, HeroSprite.dir_name(_attack_aim), sprite["feet"], sprite["scale"], origin)
	projectile.setup(target, damage, attack, _monsters)
	_battlefield().add_child(projectile)
	return true


## 그 점에서 가장 가까운 살아 있는 몬스터 (곧 죽을 몬스터는 뺀다). 없으면 null.
func _nearest_monster(point: Vector2) -> Monster:
	var best: Monster = null
	var best_distance: float = INF
	for monster: Monster in _monsters:
		if monster.is_doomed():
			continue
		var distance: float = point.distance_to(monster.get_center())
		if distance < best_distance:
			best = monster
			best_distance = distance
	return best


## 방향을 상하좌우 중 가까운 쪽으로 맞춘다 (직사각형 공격은 축에 맞춰 뻗는다).
static func _cardinal(direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		return Vector2(signf(direction.x), 0.0)
	return Vector2(0.0, -1.0 if direction.y <= 0.0 else 1.0)


func _draw() -> void:
	for i: int in _heroes.size():
		var state: HeroState = _heroes[i]
		var body: Rect2 = get_body_rect(i)
		if not state.alive:
			continue
		# 체력 막대: 발밑. 보호막은 체력 위에 흰색으로 이어서 그린다.
		var bar: Rect2 = Rect2(body.position.x, body.end.y + 2.0, body.size.x, HP_BAR_HEIGHT)
		draw_rect(bar, COLOR_HP_BACK)
		var ratio: float = clampf(state.hp / state.max_hp, 0.0, 1.0)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)),
				COLOR_HP_LOW if ratio < 0.3 else COLOR_HP)
		if state.shield > 0.0:
			var shield_ratio: float = clampf(state.shield / state.max_hp, 0.0, 1.0)
			draw_rect(Rect2(bar.position + Vector2(0.0, -HP_BAR_HEIGHT - 1.0),
					Vector2(bar.size.x * shield_ratio, HP_BAR_HEIGHT)), COLOR_SHIELD)
	for flash: Array in _melee_flashes:
		var alpha: float = float(flash[2]) / MELEE_FLASH_TIME
		draw_arc(flash[0], flash[1], PI, TAU, 16, Color(1.0, 1.0, 1.0, alpha * 0.8), 1.0)
	for flash: Array in _rect_flashes:
		var rect_alpha: float = float(flash[1]) / MELEE_FLASH_TIME
		draw_rect(flash[0], Color(1.0, 1.0, 1.0, rect_alpha * 0.8), false, 1.0)


## 영웅 머리 위 (숫자를 띄우는 곳).
func _number_point(hero_index: int) -> Vector2:
	var body: Rect2 = get_body_rect(hero_index)
	return Vector2(body.get_center().x, body.position.y)


## 장비까지 더한 기본 공격 피해 (버프 배율 적용 전).
func get_basic_damage(hero_index: int) -> float:
	var state: HeroState = _heroes[hero_index]
	return state.data.get_basic_damage() + state.item_attack


## 장비까지 더한, 액티브 스킬 데미지 효과에 더해지는 피해 (레벨 보너스 + 장비).
func get_skill_damage_bonus(hero_index: int) -> float:
	var state: HeroState = _heroes[hero_index]
	return state.data.get_skill_damage_bonus() + state.item_skill_damage


## 이 영웅이 낀 장비가 더하는 수치 (GameState). GameState 스크립트가 이 스크립트를 거쳐 불러와지므로
## 이름으로 직접 부르지 않고 노드로 찾는다 (서로 불러오는 고리를 피한다).
func _item_stats(data: HeroData) -> Dictionary:
	var game_state: Node = get_node_or_null("/root/GameState")
	if game_state == null:
		return {"max_hp": 0.0, "attack": 0.0, "skill_damage": 0.0, "defense": 0.0, "basic_cooldown_cut": 0.0, "skill_cooldown_cut": 0.0}
	return game_state.call("get_item_stats", data)


## 장비까지 더한 방어력.
func get_defense(hero_index: int) -> float:
	return _heroes[hero_index].defense


## 장비의 쿨타임 감소를 넣은 기본 공격 간격(초). [임시] 감소는 최대 MAX_COOLDOWN_CUT까지.
func get_basic_cooldown(hero_index: int) -> float:
	var state: HeroState = _heroes[hero_index]
	return state.data.basic_attack.cooldown * (1.0 - minf(state.basic_cooldown_cut, MAX_COOLDOWN_CUT))


## 장비의 쿨타임 감소를 넣은 액티브 스킬 쿨타임(초).
func get_skill_cooldown(hero_index: int, skill: SkillData) -> float:
	var state: HeroState = _heroes[hero_index]
	return skill.cooldown * (1.0 - minf(state.skill_cooldown_cut, MAX_COOLDOWN_CUT))
