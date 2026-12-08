class_name BattleSquad
extends HeroSquad
## 탐색 전투(횡스크롤)의 영웅들. 디펜스 영웅 상태(체력, 보호막, 버프, 치유)를 그대로 쓰고,
## 성벽 대신 들판에서 움직이며 기본 공격을 자동으로 한다.
##  - 근접 영웅: 가장 가까운 몬스터에게 걸어가 닿으면 앞쪽 범위 안을 친다.
##  - 원거리 영웅: 가장 가까운 몬스터가 사거리에 들어올 때까지만 앞으로 가고, 거기서 쏜다.
## 몬스터가 없으면 그 자리에 선다. 모든 영웅은 들판에 있으므로 주인공 버프는 모두가 받는다.

## 영웅 몸 크기(px). 탐색 전투 화면의 영웅 크기 (임시).
const BODY_SIZE: Vector2 = Vector2(16, 26)
## 원거리 영웅이 사거리의 몇 배 거리에서 멈추는지 (끝에 걸리지 않게 조금 안쪽).
const RANGED_STOP: float = 0.85
## 영웅끼리 이 거리(px)보다 가까우면 서로 밀어낸다.
const SEPARATION: float = 20.0
## [임시] 원거리 영웅이 가장 앞선 근접 영웅보다 최소한 이만큼(px) 뒤에 선다.
const RANGED_BEHIND: float = 24.0
const COLOR_EYE: Color = Color("f6e27a")
## 스프라이트 1픽셀을 화면 몇 픽셀로 그리는지. 디펜스 성벽 위와 같은 2배 (몸 약 36px, 1배는 너무 작아 보였다).
const SPRITE_SCALE: float = 2.0
const COLOR_DOWN: Color = Color(0.3, 0.3, 0.32, 0.8)
## 고른 영웅 둘레의 깜빡이는 테두리 색 (디펜스 Battlefield.COLOR_MOVE_SELECT와 같다).
const COLOR_SELECT: Color = Color(0.45, 0.9, 1.0)
## 고른 영웅을 직접 옮기는 속도: 전투가 시작될 때 걷던 속도(move_speed_px)의 이 배수 (사용자 요청: 2배).
const MANUAL_SPEED_RATE: float = 2.0

## 고른 영웅 (디펜스와 같은 방식, 없으면 -1). 고른 동안에는 스스로 걷지 않고, 클릭한 곳이나 방향키 쪽으로만 걷는다.
## 그 자리에서 닿는 몬스터는 그대로 친다. 고르기를 풀면 다시 스스로 움직인다 (사용자 결정).
var selected: int = -1
## 고른 영웅이 클릭으로 걸어가는 곳 (없으면 NAN).
var _manual_goal: Vector2 = Vector2(NAN, NAN)
## 고른 영웅이 이번 화면에 걸었는지 (걸었으면 걷는 쪽을 보고, 아니면 몬스터 쪽을 본다).
var _selected_moved: bool = false
## 방향키로 걸었는지 (battle.gd의 _process가 squad보다 먼저 또는 나중에 돌아도 한 화면 늦게 반영된다).
var _key_moved: bool = false
## 영웅마다 바라보는 쪽 (1 오른쪽, -1 왼쪽).
var _facing: Array[float] = []
## 몬스터와 가로 차이가 이보다 작으면 돌아서지 않는다 (px).
const FACING_DEADZONE: float = 4.0

## 영웅의 발 위치 (몸의 아래쪽 가운데).
var _feet: Array[Vector2] = []
## 움직일 수 있는 영역 (발 위치).
var bounds: Rect2 = Rect2(0, 0, 640, 300)
## 기본 공격·이동을 하는지 (스킬의 쿨타임은 SkillCaster.active).
var fighting: bool = false
## 탐색 전투의 이동 속도(px/초). 영웅 모두 같고, 몬스터의 기본 속도와도 같다 (BattleData.base_move_speed).
var move_speed_px: float = 54.0
## 근접 공격 연출 (바라보는 쪽 반원): [중심, 반지름, 남은 시간, 바라보는 쪽 1·-1]
var _side_flashes: Array[Array] = []
## 지난 화면의 발 위치 (걷는 중인지 알아내는 데 쓴다)와, 영웅마다 걷는 중인지.
var _prev_feet: Array[Vector2] = []
var _walking: Array[bool] = []


func setup_battle(heroes: Array[HeroData], monsters: Array[Monster], starts: Array[Vector2]) -> void:
	setup(heroes, monsters)
	selected = -1
	_manual_goal = Vector2(NAN, NAN)
	_feet = starts.duplicate()
	_prev_feet = _feet.duplicate()
	_walking.clear()
	_walking.resize(_feet.size())
	_facing.clear()
	for i: int in _feet.size():
		_facing.append(1.0)
	_selected_moved = false
	for state: HeroState in _heroes:
		state.attack_timer = state.data.basic_attack.cooldown * randf() if state.data.basic_attack != null else 0.0


func get_body_rect(hero_index: int) -> Rect2:
	var feet: Vector2 = _feet[hero_index]
	return Rect2(feet - Vector2(BODY_SIZE.x * 0.5, BODY_SIZE.y), BODY_SIZE)


## 영웅의 앞쪽 가운데 (바라보는 쪽). 기본 공격과 스킬이 여기서 나간다.
func get_front_point(hero_index: int) -> Vector2:
	var body: Rect2 = get_body_rect(hero_index)
	return Vector2(body.end.x if get_facing(hero_index) > 0.0 else body.position.x, body.get_center().y)


## 영웅이 바라보는 쪽: 1 오른쪽, -1 왼쪽 (사용자 요청: 뒤쪽 몬스터를 보고 그쪽으로 간다).
##  - 스스로 움직이는 영웅: 가장 가까운 몬스터 쪽을 본다.
##  - 고른 영웅: 걸으면 걷는 쪽, 서 있으면 가장 가까운 몬스터 쪽.
func get_facing(hero_index: int) -> float:
	return _facing[hero_index] if hero_index < _facing.size() else 1.0


## 그림 방향 이름 (HeroSprite): "right" 또는 "left".
func facing_name(hero_index: int) -> String:
	return "right" if get_facing(hero_index) > 0.0 else "left"


## 가장 가까운 몬스터 쪽으로 돌아선다 (가로 차이가 FACING_DEADZONE보다 클 때만, 겹칠 때 떨리지 않게).
func _face_closest(hero_index: int) -> void:
	var center: Vector2 = get_body_rect(hero_index).get_center()
	var best: Monster = null
	var best_distance: float = INF
	for monster: Monster in _monsters:
		var distance: float = center.distance_to(monster.get_center())
		if distance < best_distance:
			best = monster
			best_distance = distance
	if best == null:
		return
	var dx: float = best.get_center().x - center.x
	if absf(dx) > FACING_DEADZONE:
		_facing[hero_index] = signf(dx)


## 고른 영웅이 dx만큼 걸었으면 그쪽을 본다.
func _face_move(dx: float) -> void:
	if absf(dx) > 0.01:
		_facing[selected] = signf(dx)
		_selected_moved = true


func get_feet(hero_index: int) -> Vector2:
	return _feet[hero_index]


func get_sprite_anchor(hero_index: int) -> Dictionary:
	return { "feet": _feet[hero_index], "scale": SPRITE_SCALE }


func is_on_wall(_hero_index: int) -> bool:
	return false


func is_climbing(_hero_index: int) -> bool:
	return false


func is_in_field(_hero_index: int) -> bool:
	return true


func damage_hero(hero_index: int, amount: float, show_number: bool = false) -> void:
	if not is_alive(hero_index):
		return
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
		hero_died.emit(hero_index)


func _process(delta: float) -> void:
	# 버프·보호막 시간과 연출은 디펜스와 같다 (active는 꺼 두어 성벽용 공격은 돌지 않는다).
	active = false
	super._process(delta)
	for flash: Array in _side_flashes:
		flash[2] -= delta
	_side_flashes = _side_flashes.filter(func(flash: Array) -> bool: return flash[2] > 0.0)
	_update_walking()
	if selected >= 0 and not is_alive(selected):
		set_selected(-1)
	if not fighting:
		return
	_step_manual_goal(delta)
	for i: int in _heroes.size():
		var state: HeroState = _heroes[i]
		if not state.alive:
			continue
		if i != selected or not _selected_moved:
			_face_closest(i)
		if state.data.basic_attack == null:
			continue
		if i == selected:
			# 고른 영웅: 다가가지 않고 그 자리에서 닿는 몬스터만 친다.
			state.attack_timer -= delta
			if state.attack_timer <= 0.0:
				if _attack(i, state.data.basic_attack):
					state.attack_timer = get_basic_cooldown(i)
					play_action(i, HeroSprite.ATTACK)
				else:
					state.attack_timer = 0.0
			continue
		var attack: BasicAttackData = state.data.basic_attack
		var target: Monster = _closest_monster(i)
		if target == null:
			continue
		var reach: float = _reach(attack) + target.get_radius()
		var front: Vector2 = get_front_point(i)
		var center: Vector2 = target.get_center()
		# 직사각형 근접은 몬스터가 직사각형 안에 들어올 때까지 다가간다 (폭이 좁아 거리만으로는 안 맞을 수 있다).
		var too_far: bool = front.distance_to(center) > reach * (RANGED_STOP if attack.kind == BasicAttackData.Kind.RANGED else 0.95)
		if attack.is_rect():
			too_far = not attack.rect_hits(front, Vector2(_facing[i], 0.0), center, target.get_radius())
		if too_far:
			var speed: float = move_speed_px
			if attack.kind == BasicAttackData.Kind.RANGED:
				# 원거리는 줄을 지키며 바라보는 쪽으로만 가고, 오른쪽으로 갈 때는 근접 영웅보다 앞서지 않는다 (뒤에서 쏜다).
				var step: float = minf(speed * delta, maxf(front.distance_to(center) - reach * RANGED_STOP, 0.0))
				if _facing[i] > 0.0:
					_feet[i].x = minf(_feet[i].x + step, maxf(_feet[i].x, _melee_front_x() - RANGED_BEHIND))
				else:
					_feet[i].x -= step
			else:
				_feet[i] += front.direction_to(center) * speed * delta
		state.attack_timer -= delta
		if state.attack_timer <= 0.0:
			if _attack(i, attack):
				state.attack_timer = get_basic_cooldown(i)
				play_action(i, HeroSprite.ATTACK)
			else:
				state.attack_timer = 0.0
	_separate()


## 고르기 테두리와 누르는 자리: 그림 크기에 맞춘 사각형 (디펜스 성벽 위 영웅과 같은 20x32). 몸 판정(BODY_SIZE)보다 크다.
func get_select_rect(hero_index: int) -> Rect2:
	var feet: Vector2 = _feet[hero_index].round()
	return Rect2(feet.x - 10.0, feet.y - 32.0, 20.0, 32.0)


## 누른 점에 있는 살아 있는 영웅 (그림 크기 사각형으로 잰다). 없으면 -1.
func hero_at_point(point: Vector2) -> int:
	for i: int in _heroes.size():
		if _heroes[i].alive and get_select_rect(i).grow(2.0).has_point(point):
			return i
	return -1


## 영웅을 고른다 (-1이면 고르기를 푼다). 클릭으로 가던 곳은 지운다.
func set_selected(hero_index: int) -> void:
	if hero_index >= 0 and not is_alive(hero_index):
		hero_index = -1
	selected = hero_index
	_manual_goal = Vector2(NAN, NAN)


## 고른 영웅을 point로 걷게 한다 (들판 안으로 맞춘다).
func order_walk(point: Vector2) -> void:
	if selected < 0:
		return
	_manual_goal = point.clamp(bounds.position, bounds.end)


## 고른 영웅을 dir 쪽으로 이번 프레임만큼 걷게 한다 (방향키·WASD). 클릭으로 가던 곳은 지운다.
func step_selected(dir: Vector2, delta: float) -> void:
	if selected < 0 or dir == Vector2.ZERO or not fighting:
		return
	_manual_goal = Vector2(NAN, NAN)
	var before: float = _feet[selected].x
	_feet[selected] = (_feet[selected] + dir.normalized() * move_speed_px * MANUAL_SPEED_RATE * delta).clamp(bounds.position, bounds.end)
	_face_move(_feet[selected].x - before)
	_key_moved = true


func _step_manual_goal(delta: float) -> void:
	# 고른 영웅이 걷는 중인지는 이 화면의 클릭 이동과 지난 화면의 방향키 이동으로 정한다.
	_selected_moved = _key_moved
	_key_moved = false
	if selected < 0 or is_nan(_manual_goal.x):
		return
	var before: float = _feet[selected].x
	var step: float = move_speed_px * MANUAL_SPEED_RATE * delta
	if _feet[selected].distance_to(_manual_goal) <= step:
		_feet[selected] = _manual_goal
		_manual_goal = Vector2(NAN, NAN)
	else:
		_feet[selected] += _feet[selected].direction_to(_manual_goal) * step
	_face_move(_feet[selected].x - before)


## 살아 있는 근접 영웅 중 가장 앞(오른쪽)에 선 영웅의 x. 근접 영웅이 없으면 끝없이 앞.
func _melee_front_x() -> float:
	var front: float = -INF
	var any: bool = false
	for i: int in _heroes.size():
		var attack: BasicAttackData = _heroes[i].data.basic_attack
		if _heroes[i].alive and attack != null and attack.kind == BasicAttackData.Kind.MELEE:
			front = maxf(front, _feet[i].x)
			any = true
	return front if any else INF


func _reach(attack: BasicAttackData) -> float:
	if attack.kind == BasicAttackData.Kind.MELEE:
		return Units.to_px(attack.area) * 0.5
	return Units.to_px(attack.attack_range)


func _closest_monster(hero_index: int) -> Monster:
	var front: Vector2 = get_front_point(hero_index)
	var best: Monster = null
	var best_distance: float = INF
	for monster: Monster in _monsters:
		var distance: float = front.distance_to(monster.get_center())
		if distance < best_distance:
			best = monster
			best_distance = distance
	return best


func _attack(hero_index: int, attack: BasicAttackData) -> bool:
	var front: Vector2 = get_front_point(hero_index)
	var damage: float = get_basic_damage(hero_index) * get_attack_multiplier(hero_index)
	if attack.is_rect():
		# 바라보는 방향(오른쪽, 몬스터 쪽)으로 뻗은 직사각형 안의 몬스터를 모두 친다.
		return _rect_attack(front, Vector2(_facing[hero_index], 0.0), attack, damage)
	if attack.kind == BasicAttackData.Kind.MELEE:
		# 앞쪽 범위(지름 = area) 안의 몬스터를 모두 친다.
		var reach: float = _reach(attack)
		var hit: bool = false
		for monster: Monster in _monsters.duplicate():
			if front.distance_to(monster.get_center()) <= reach + monster.get_radius():
				monster.take_damage(damage, attack.element, false)
				hit = true
		if hit and not show_melee_vfx(attack, front, Vector2(_facing[hero_index], 0.0), reach):
			_side_flashes.append([front, reach, MELEE_FLASH_TIME, _facing[hero_index]])
		return hit
	# 원거리: 사거리 안에서 가장 가까운 몬스터 (이미 죽게 된 몬스터는 건너뛴다).
	var reach_px: float = _reach(attack)
	var target: Monster = null
	for monster: Monster in _monsters:
		if monster.is_doomed():
			continue
		var distance: float = front.distance_to(monster.get_center())
		if distance > reach_px + monster.get_radius():
			continue
		if target == null or distance < front.distance_to(target.get_center()):
			target = monster
	if target == null:
		return false
	var projectile: HeroProjectile = HeroProjectile.new()
	# 그림에 정해진 곳(멀린의 지팡이 끝 등)이 있으면 거기서 나간다. 탐색 전투에서는 오른쪽을 본다.
	projectile.position = HeroSprite.attack_point(_heroes[hero_index].data, facing_name(hero_index), _feet[hero_index], SPRITE_SCALE, front)
	projectile.setup(target, damage, attack, _monsters)
	get_parent().add_child(projectile)
	return true


func _separate() -> void:
	for i: int in _heroes.size():
		if not _heroes[i].alive:
			continue
		for j: int in range(i + 1, _heroes.size()):
			if not _heroes[j].alive:
				continue
			var offset: Vector2 = _feet[i] - _feet[j]
			var distance: float = offset.length()
			if distance < SEPARATION:
				if distance < 0.01:
					offset = Vector2(0, -1)
					distance = 1.0
				var push: Vector2 = offset / distance * (SEPARATION - distance) * 0.5
				_feet[i] += push
				_feet[j] -= push
	for i: int in _feet.size():
		_feet[i] = _feet[i].clamp(bounds.position, bounds.end)


## 지난 화면보다 발이 움직였으면 걷는 중이다.
func _update_walking() -> void:
	for i: int in _feet.size():
		_walking[i] = _feet[i].distance_squared_to(_prev_feet[i]) > 0.0001
		_prev_feet[i] = _feet[i]


## 그림자 층(BattleShadows)이 부른다: 영웅 그림을 같은 자리에 그린다 (그 층의 셰이더가 그림자만 남긴다).
func draw_shadows(canvas: CanvasItem) -> void:
	for i: int in _heroes.size():
		var frames: SpriteFrames = _heroes[i].data.sprite_frames
		if frames != null:
			var frame: Array = _current_frame(i)
			HeroSprite.draw(canvas, frames, frame[0], facing_name(i), frame[1], _feet[i], SPRITE_SCALE)


## 영웅이 지금 그리는 동작과 그 동작의 시간: [동작, 시간]. 하던 동작이 끝났으면 걷기나 서기로 돌아간다.
func _current_frame(hero_index: int) -> Array:
	var state: HeroState = _heroes[hero_index]
	var action: StringName = state.action
	if action == &"" or (state.alive and HeroSprite.is_finished(state.data.sprite_frames, action, facing_name(hero_index), state.action_time)):
		action = HeroSprite.WALK if hero_index < _walking.size() and _walking[hero_index] else HeroSprite.IDLE
		state.action = &""
	var time: float = state.action_time if state.action != &"" else _time
	return [action, time]


func _draw() -> void:
	# 몸: 스프라이트가 있으면 오른쪽(몬스터 쪽)을 보는 그림. 그림 속 발밑 그림자는 빼고 그린다 (BattleShadows 층이 그린다).
	# 없으면 임시 그림 (색 사각형과 오른쪽을 보는 눈). 쓰러진 영웅은 누운 회색.
	if material == null:
		material = BattleShadows.body_material()
	for i: int in _heroes.size():
		var body: Rect2 = get_body_rect(i)
		var frames: SpriteFrames = _heroes[i].data.sprite_frames
		if frames != null:
			var frame: Array = _current_frame(i)
			HeroSprite.draw(self, frames, frame[0], facing_name(i), frame[1], _feet[i], SPRITE_SCALE)
			continue
		if not _heroes[i].alive:
			draw_rect(Rect2(body.position.x - 5.0, body.end.y - 6.0, BODY_SIZE.y, 6.0), COLOR_DOWN)
			continue
		draw_rect(body, _heroes[i].data.color)
		draw_rect(Rect2(body.end.x - 6.0, body.position.y + 6.0, 2.0, 2.0), COLOR_EYE)
		draw_rect(Rect2(body.end.x - 3.0, body.position.y + 6.0, 2.0, 2.0), COLOR_EYE)
	super._draw()
	# 고른 영웅: 몸 둘레가 깜빡인다 (디펜스와 같다).
	if selected >= 0 and is_alive(selected):
		var picked: Rect2 = get_select_rect(selected)
		var pulse: float = 0.55 + 0.45 * sin(_time * TAU * 2.0)
		draw_rect(picked.grow(2.0), Color(COLOR_SELECT, pulse), false, 1.0)
		draw_rect(picked.grow(3.0), Color(COLOR_SELECT, pulse * 0.4), false, 1.0)
	# 근접 공격 연출: 앞쪽 반원.
	for flash: Array in _side_flashes:
		var alpha: float = float(flash[2]) / MELEE_FLASH_TIME
		var start: float = -PI * 0.5 if float(flash[3]) > 0.0 else PI * 0.5
		draw_arc(flash[0], flash[1], start, start + PI, 16, Color(1.0, 1.0, 1.0, alpha * 0.8), 1.0)
