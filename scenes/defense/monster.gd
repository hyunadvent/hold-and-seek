class_name Monster
extends Node2D
## 위에서 내려와 성벽에 닿으면 멈추고 일정 간격으로 성벽을 때린다.
## 도발당하면 그 영웅 쪽으로 방향을 바꿔 성벽 위를 따라 그 영웅 앞까지 간다.
## 거기서 성벽 위 영웅을 공격할 수 있는 몬스터(근접-지상이 아닌 몬스터)는 그 영웅을 때리고,
## 근접-지상 몬스터는 그 영웅 앞의 성벽을 때린다.
## 성벽 앞(전장)에 내려간 영웅이 시야 안에 들어오면, 종류와 상관없이 그 영웅을 먼저 공격한다.
## 원거리 몬스터는 사거리까지 와서 멈추고 쏜다. 보스는 여기에 더해 액티브 스킬을 쿨타임마다 쓴다.
## 위치의 기준점은 몸의 아래쪽 가운데다.

## 성벽을 한 번 때릴 때마다 보낸다.
signal attacked(damage: int)
## 도발한 영웅을 한 번 때릴 때마다 보낸다.
signal attacked_hero(hero_index: int, damage: int)
## 체력이 0이 되어 죽을 때 보낸다.
signal died(monster: Monster)

## 때릴 때 앞으로 내미는 연출 (수치가 아니라 연출 값).
const LUNGE_TIME: float = 0.12
const LUNGE_DISTANCE: int = 2
const COLOR_EYE: Color = Color("f6e27a")
## 비행 몬스터 연출: 몸을 띄우는 높이(px)와 그림자 색.
const FLY_HEIGHT: int = 4
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.3)
## 판의 기울기(아래로 향하는 성분)가 이보다 작으면 수평 판으로 보고 가까운 끝으로 돌아간다.
const SLIDE_MIN_SLOPE: float = 0.2
## 도발한 영웅 앞에 이만큼(영웅 몸 절반 + 내 몸 절반) 가까이 가면 때리기 시작한다.
const HERO_HALF_WIDTH: float = 10.0
## 성벽 위 영웅의 몸 가운데 높이. 원거리 몬스터는 여기까지 사거리가 닿는 곳에서 멈춘다.
const HERO_LINE_Y: float = Battlefield.WALL_FEET_Y - 16.0
## 숲을 나오거나 들어갈 때 나타나고 사라지는 시간 (연출 값).
const FOREST_FADE_TIME: float = 0.25

## 숲 속의 지상 몬스터(보스 제외)는 나무에 가려 보이지 않고 공격받지 않는다 (사용자 요청).
## 디펜스 씬이 켠다 (탐색 전투 몬스터는 숲이 없어 꺼 둔다).
var forest_cover: bool = false
## 지금 숲에 가려져 있는지.
var _in_forest: bool = false
## 보이는 정도 0~1, 음수는 아직 정하지 않음.
var _forest_alpha: float = -1.0
## 투사체·보스 스킬 그림을 붙이는 곳. 디펜스는 몬스터를 높이 순서로 정렬하는 층에 두므로 그 위의 전장을 넣어 준다
## (효과가 몬스터 사이에 섞여 가려지지 않게). 없으면 부모.
var effect_layer: Node2D


func _effect_parent() -> Node2D:
	return effect_layer if effect_layer != null else get_parent() as Node2D


## 죽을 때 쓰러짐 그림(death_*)을 다 보여 준 뒤 지운다 (사용자 요청: 그냥 사라지지 않고 부서지며 없어진다).
## 디펜스 씬이 켠다 (탐색 전투 몬스터는 따로 움직여서 지금처럼 바로 지운다).
var play_death: bool = false
## 쓰러지는 중인 그림 이름 (비어 있으면 살아 있음)과 지난 시간.
var _death_anim: StringName = &""
var _death_time: float = 0.0
## 그림이 있는 몬스터의 동작 (디펜스만. _update_sprite_anim).
var _sprite_time: float = 0.0
var _sprite_attack_time: float = INF
var _sprite_walking: bool = false
var _sprite_dir: String = "_front"
var _sprite_last_pos: Vector2 = Vector2.ZERO
## 공격 동작 그림 이름 ("attack", 내려치기 보스는 "slam").
var _sprite_attack_action: String = "attack"
## 내려치기 (BossData.slam_radius): 내려치는 칸을 기다리는 중인지, 그때 함께 때릴 판.
var _slam_pending: bool = false
var _slam_plank: ObstacleLayer.Plank = null

var _data: MonsterData
var _move_speed: float = 0.0
var _stop_y: float = 0.0
var _hp: float = 0.0
## 이미 날아오고 있는 화살들이 줄 피해의 합. 같은 몬스터에 화살이 몰리지 않게 한다.
var _incoming_damage: float = 0.0
var _attack_timer: float = 0.0
var _lunge_left: float = 0.0
## 맞은 뒤 흰빛으로 번쩍이고 1px 밀려 보이는 남은 시간 (사용자 요청 "실제 전장", 그림만. 자리는 그대로).
var _hit_flash: float = 0.0
const HIT_FLASH_TIME: float = 0.07
const HIT_FLASH_COLOR: Color = Color(3.0, 3.0, 3.0, 1.0)
## 깊이 [임시]: 이 높이(발밑 y)에서 가장 어둡고, DEPTH_NEAR_Y부터는 그대로다.
const DEPTH_FAR_Y: float = 60.0
const DEPTH_NEAR_Y: float = 200.0
const DEPTH_FAR_TINT: Color = Color(0.76, 0.78, 0.86)
## 놓인 장애물(판)들.
var _obstacles: ObstacleLayer
## 판에 막혀 옆으로 돌아가는 방향. -1 왼쪽, 1 오른쪽, 0은 막히지 않음.
var _slide_direction: int = 0
var _squad: HeroSquad
## 같은 속성 공격을 받을 때의 피해 비율.
var _same_element_rate: float = 0.7
## 원거리 공격이 성벽에 맞았을 때 부르는 함수 (디펜스 씬이 넣어 준다). 몬스터가 죽어도 화살은 날아간다.
var wall_hit: Callable
## 나를 도발한 영웅. 없으면 -1.
var _taunt_hero: int = -1
## 도발에 걸린 뒤 흐른 시간(초). 머리 위 분노 표식(TauntMark)이 쓴다.
var _taunt_age: float = 0.0
## 보스 스킬 쿨타임 (보스만).
var _skill_timer: float = 0.0
## 속박 (BossData.root_duration): 다시 쓸 수 있을 때까지 남은 시간(초), 쓴 순간 보이는 사슬 줄(영웅 발 위치, 남은 시간).
var _root_cooldown_left: float = 0.0
var _root_lines: Array[Vector2] = []
var _root_line_left: float = 0.0
## 성벽(또는 성벽 위 영웅)을 공격하는 자리에 와 있는지. 근접은 성벽에 붙었을 때, 원거리는 사거리에서 멈춰 쏠 때.
var _at_wall: bool = false


func setup(data: MonsterData, move_speed: float, stop_y: float, obstacles: ObstacleLayer,
		squad: HeroSquad, same_element_rate: float) -> void:
	_data = data
	_move_speed = move_speed
	_stop_y = stop_y
	_hp = data.max_hp
	_obstacles = obstacles
	_squad = squad
	_same_element_rate = same_element_rate


## 몸의 가운데 (화살이 노리는 곳).
func get_center() -> Vector2:
	return position + Vector2(0.0, -_data.size * 0.5)


func get_radius() -> float:
	return _data.size * 0.5


## 날아오는 화살만으로 이미 죽게 되어 있는지. 숲에 가려진 몬스터도 노릴 수 없으므로 참이다 (화살·원거리 기본 공격이 고르지 않는다).
func is_doomed() -> bool:
	return _in_forest or _incoming_damage >= _hp


## 숲에 가려져 있어 보이지 않고 공격받지 않는지.
func is_in_forest() -> bool:
	return _in_forest


func reserve_damage(damage: float) -> void:
	_incoming_damage += damage


## 피해를 받는다. 속성에 따라 실제로 받는 양이 달라진다.
## 피해를 준다. 속성 배율을 적용해 실제로 깎인 피해를 돌려준다 (이미 죽었으면 0).
func take_damage(damage: float, element: Element.Type, was_reserved: bool) -> float:
	if was_reserved:
		_incoming_damage -= damage
	if _hp <= 0.0:
		# 이미 죽었다 (여러 공격이 같은 프레임에 맞힌 경우). 처치를 두 번 세지 않는다.
		return 0.0
	if _in_forest:
		# 숲에 가려진 몬스터는 맞지 않는다 (범위 스킬에 들어도). 0은 피해 숫자도 뜨지 않는다.
		return 0.0
	# 속성 배율을 먼저 곱하고 방어력을 뺀다. 방어력이 더 커도 최소 피해는 Units.MIN_DAMAGE.
	var dealt: float = Units.apply_defense(damage * Element.damage_rate(element, _data.element, _same_element_rate), _data.defense)
	_hp -= dealt
	if dealt > 0.0:
		_hit_flash = HIT_FLASH_TIME
		queue_redraw()
	if _hp <= 0.0:
		died.emit(self)
		_die()
	elif _data is BossData:
		# 보스 체력 막대를 바로 다시 그린다.
		queue_redraw()
	return dealt


## 이 영웅 쪽으로 방향을 바꾼다.
func taunt(hero_index: int) -> void:
	_taunt_hero = hero_index
	_taunt_age = 0.0
	_slide_direction = 0
	queue_redraw()


func get_taunt_hero() -> int:
	return _taunt_hero


func _process(delta: float) -> void:
	if _data == null:
		return
	if _death_anim != &"":
		_update_death(delta)
		return
	if _hit_flash > 0.0:
		_hit_flash -= delta
		queue_redraw()
	if play_death:
		# 깊이 (사용자 요청 "실제 전장"): 멀리(화면 위) 있는 몬스터일수록 조금 어둡고 푸르스름하다. 디펜스만.
		var near: float = clampf((position.y - DEPTH_FAR_Y) / (DEPTH_NEAR_Y - DEPTH_FAR_Y), 0.0, 1.0)
		self_modulate = DEPTH_FAR_TINT.lerp(Color.WHITE, near)
	_update_forest_cover(delta)
	_update_sprite_anim(delta)
	_update_slam()
	_update_boss_skill(delta)
	_update_boss_root(delta)
	if _taunt_hero >= 0:
		_taunt_age += delta
		queue_redraw()
	if _taunt_hero >= 0 and not _squad.is_alive(_taunt_hero):
		# 도발한 영웅이 쓰러지면 다시 성벽을 노린다.
		_taunt_hero = -1
		queue_redraw()

	# 1순위: 시야 안에 들어온, 성벽 앞에 내려간 영웅 (모든 몬스터가 공격할 수 있다).
	# 2순위: 나를 도발한 영웅이 성벽 앞에 내려가 있으면 그 영웅에게 간다.
	# 보스는 시야로 쫓지 않는다: 성벽을 때리러 가다가, 공격이 닿는 영웅이 있을 때만 그 영웅을 때린다
	# (성벽에 붙어 있어도). 영웅이 닿는 거리를 벗어나면 다시 성벽으로 간다.
	# 단, 속박된 영웅이 있으면 그 영웅에게 다가간다.
	var field_hero: int = -1
	if _data is BossData:
		field_hero = _field_hero_in_reach()
		if field_hero < 0:
			# 속박된 영웅이 있으면 다가가서 때린다 (사용자 요청: 묶어 두고도 못 때렸다).
			field_hero = _nearest_rooted_hero()
	else:
		field_hero = _squad.find_field_hero_in_sight(get_center(), Units.to_px(_data.sight))
	if field_hero < 0 and _taunt_hero >= 0 and _squad.is_in_field(_taunt_hero):
		field_hero = _taunt_hero
	_at_wall = false
	if _data.attack_kind == MonsterData.AttackKind.RANGED:
		_update_ranged(delta, field_hero)
		return
	if field_hero >= 0:
		_engage_field_hero(delta, field_hero)
		return

	if position.y < _wall_stop_y(position.x):
		var goal: Vector2 = Vector2(NAN, NAN)
		if _taunt_hero >= 0:
			var front_x: float = _squad.get_front_point(_taunt_hero).x
			goal = Vector2(front_x, _wall_stop_y(front_x) - get_radius())
		_move(delta, goal)
		return

	_at_wall = true
	if _taunt_hero >= 0:
		# 성벽 위를 따라 도발한 영웅 앞까지 간다.
		var dx: float = _squad.get_front_point(_taunt_hero).x - position.x
		var reach: float = HERO_HALF_WIDTH + get_radius()
		if absf(dx) > reach:
			_walk_along_wall(signf(dx) * minf(_move_speed * delta, absf(dx) - reach), _move_speed * delta)
			return

	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		if _start_slam(null):
			return
		_lunge_left = LUNGE_TIME
		_sprite_attack_time = 0.0
		if _taunt_hero >= 0 and _data.can_attack_hero_on_wall():
			attacked_hero.emit(_taunt_hero, _data.attack_damage)
		else:
			attacked.emit(_data.attack_damage)
			_shake_battlefield(false)
		queue_redraw()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		if _lunge_left <= 0.0:
			queue_redraw()


## 원거리 몬스터: 사거리까지 와서 멈추고 쏜다.
##  1순위: 시야 안에 들어온 성벽 아래(전장) 영웅 (도발한 영웅이 전장에 있으면 그 영웅)
##  그 밖: 도발당했으면 도발한 영웅을, 아니면 성벽과 사거리 안의 성벽 위 영웅 중 매번 무작위로 하나를 쏜다.
func _update_ranged(delta: float, field_hero: int) -> void:
	var reach: float = Units.to_px(_data.attack_range)
	var center: Vector2 = get_center()
	if field_hero >= 0:
		var hero_center: Vector2 = _squad.get_body_rect(field_hero).get_center()
		if center.distance_to(hero_center) > reach:
			_move(delta, hero_center)
			return
		_tick_ranged_attack(delta, field_hero)
		return
	# 성벽 위 영웅까지 닿는 곳까지 와서 멈춘다 (성벽은 그보다 가까워서 함께 닿는다).
	if position.y < _wall_stop_y(position.x) and HERO_LINE_Y - center.y > reach:
		var goal: Vector2 = Vector2(NAN, NAN)
		if _taunt_hero >= 0:
			var front_x: float = _squad.get_front_point(_taunt_hero).x
			goal = Vector2(front_x, _wall_stop_y(front_x) - get_radius())
		_move(delta, goal)
		return
	_at_wall = true
	_tick_ranged_attack(delta, -1)


## 공격 간격마다 한 발 쏜다. target_hero가 -1이면 쏠 때마다 대상을 고른다.
func _tick_ranged_attack(delta: float, target_hero: int) -> void:
	_attack_timer += delta
	if _attack_timer < _data.attack_interval:
		# 쏘는 그림을 미리 시작해 화살을 놓는 칸이 쏘는 순간에 오게 한다 (그림만, 쏘는 때는 그대로).
		var lead: float = _shot_lead_time()
		var start_at: float = _data.attack_interval - lead
		if lead > 0.0 and _attack_timer >= start_at and _attack_timer - delta < start_at:
			_sprite_attack_action = "attack"
			_sprite_attack_time = _attack_timer - start_at
			queue_redraw()
		if _lunge_left > 0.0:
			_lunge_left -= delta
			if _lunge_left <= 0.0:
				queue_redraw()
		return
	_attack_timer -= _data.attack_interval
	_lunge_left = LUNGE_TIME
	_sprite_attack_time = _shot_lead_time()
	queue_redraw()
	if target_hero < 0:
		target_hero = _pick_ranged_target()
	var shot: MonsterShot = MonsterShot.new()
	shot.position = get_center()
	shot.setup(target_hero, Vector2(position.x, Battlefield.WALL_TOP + 4.0), _data.attack_damage,
			Units.to_px(_data.projectile_speed), _squad, wall_hit)
	_effect_parent().add_child(shot)


## 쏘기 그림을 쏘는 순간보다 몇 초 먼저 시작하는지 (화살을 놓는 칸 / 그림 속도). 그림이나 칸이 없으면 0.
func _shot_lead_time() -> float:
	if _data.shot_release_frame <= 0 or _data.sprite_frames == null:
		return 0.0
	var anim: StringName = _sprite_anim_name("attack")
	if not _data.sprite_frames.has_animation(anim):
		return 0.0
	var lead: float = _data.shot_release_frame / _data.sprite_frames.get_animation_speed(anim)
	return lead if lead < _data.attack_interval else 0.0


## 성벽과 사거리 안의 성벽 위 영웅 중 무작위로 하나 (-1이면 성벽). 도발당했으면 도발한 영웅.
func _pick_ranged_target() -> int:
	var reach: float = Units.to_px(_data.attack_range)
	var center: Vector2 = get_center()
	if _taunt_hero >= 0 and _squad.is_on_wall(_taunt_hero):
		if center.distance_to(_squad.get_body_rect(_taunt_hero).get_center()) <= reach:
			return _taunt_hero
	var candidates: Array[int] = [-1]
	for i: int in _squad.count():
		if _squad.is_alive(i) and _squad.is_on_wall(i) \
				and center.distance_to(_squad.get_body_rect(i).get_center()) <= reach:
			candidates.append(i)
	return candidates[randi() % candidates.size()]


## 성벽 앞에 내려간 영웅에게 다가가고, 몸이 닿으면 그 영웅을 때린다.
func _engage_field_hero(delta: float, hero_index: int) -> void:
	var body: Rect2 = _squad.get_body_rect(hero_index)
	var center: Vector2 = get_center()
	if center.distance_to(body.get_center()) > _melee_reach_to_hero(body) and not _slam_reaches(body):
		_move(delta, body.get_center())
		return
	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		if _start_slam(null):
			return
		_lunge_left = LUNGE_TIME
		_sprite_attack_time = 0.0
		attacked_hero.emit(hero_index, _data.attack_damage)
		queue_redraw()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		if _lunge_left <= 0.0:
			queue_redraw()


## 아래로 간다. goal(몸 가운데가 갈 곳)이 있으면 그쪽으로 간다.
## 판에 막히면 판의 기울기를 따라 미끄러져 내려가고, 판이 거의 수평이면 가까운 쪽 끝으로 돌아간다.
func _move(delta: float, goal: Vector2) -> void:
	var step: float = _move_speed * delta
	var radius: float = get_radius()
	var center: Vector2 = get_center()
	var heading: Vector2 = Vector2.DOWN
	if not is_nan(goal.x):
		if center.distance_to(goal) <= step:
			heading = Vector2.ZERO
		else:
			heading = center.direction_to(goal)
	# 비행 몬스터는 판을 넘어 날아간다 (막히지도, 느려지지도 않는다).
	var plank: ObstacleLayer.Plank = null
	if _data.movement != MonsterData.Movement.FLYING:
		plank = _obstacles.find_blocking(center + heading * step, radius)
	if plank == null:
		position = _clamp_to_wall(center + heading * step + Vector2(0.0, radius))
		_slide_direction = 0
		return

	# 근접-지상 보스는 판을 돌아가지 않고, 멈춰서 판을 부순다.
	if _breaks_planks():
		_attack_plank(delta, plank)
		return

	# 판에 막혀 있는 동안은 느려진다.
	step *= _obstacles.slow_multiplier
	# 판을 따라 아래로 내려가는 방향.
	var along: Vector2 = (plank.b - plank.a).normalized()
	if along.y < 0.0:
		along = -along
	if along.y < SLIDE_MIN_SLOPE:
		if _slide_direction == 0:
			var left_x: float = minf(plank.a.x, plank.b.x)
			var right_x: float = maxf(plank.a.x, plank.b.x)
			_slide_direction = -1 if center.x - left_x <= right_x - center.x else 1
		along = Vector2(_slide_direction, 0.0)
	else:
		_slide_direction = 1 if along.x > 0.0 else -1

	var next_center: Vector2 = _obstacles.push_out(center + along * step, radius)
	if next_center.x < radius or next_center.x > Battlefield.SCREEN_WIDTH - radius:
		# 화면 끝에 막히면 반대쪽으로 돌아간다.
		_slide_direction = -_slide_direction
		return
	position = _clamp_to_wall(next_center + Vector2(0.0, radius))


## x에 섰을 때 발이 멈추는 성벽 앞면 y (보루 앞이면 보루 앞면, FortressArt.wall_front_y_span).
## 몸 그림 너비로 재서, 보루 옆에 선 몬스터 그림이 보루 돌 위에 겹치지 않는다.
func _wall_stop_y(x: float) -> float:
	var half: float = maxf(get_radius(), _shadow_half_width())
	return _stop_y + FortressArt.wall_front_y_span(x - half, x + half) - Battlefield.WALL_TOP


## 움직인 뒤 자리를 성벽 앞면 위로 맞춘다. 보루 옆(보루 앞면보다 아래)에 있다가 보루 쪽으로 옆걸음하면
## 보루 속으로 들어가지 않게 가로로는 멈추고 세로만 움직인다.
func _clamp_to_wall(next: Vector2) -> Vector2:
	var stop: float = _wall_stop_y(next.x)
	if next.y <= stop:
		return next
	if position.y > stop + 0.5:
		return Vector2(position.x, minf(next.y, _wall_stop_y(position.x)))
	return Vector2(next.x, stop)


## 성벽에 붙은 채 옆으로 dx만큼 간다. 앞에 보루가 있으면 먼저 보루 앞면까지 물러난 뒤 옆으로 간다.
func _walk_along_wall(dx: float, step: float) -> void:
	var next_stop: float = _wall_stop_y(position.x + dx)
	if next_stop < position.y - 0.01:
		position.y = maxf(next_stop, position.y - step)
		return
	position.x += dx
	# 보루를 지나면 다시 성벽 앞면까지 내려간다.
	position.y = minf(position.y + step, _wall_stop_y(position.x))


func _draw() -> void:
	if _data == null:
		return
	var size: int = _data.size
	var lunge: int = LUNGE_DISTANCE if _lunge_left > 0.0 else 0
	@warning_ignore("integer_division")
	var left: int = -size / 2
	var top: int = -size + lunge
	var flying: bool = _data.movement == MonsterData.Movement.FLYING
	if _death_anim != &"":
		# 쓰러지는 동안 발밑 그림자도 옅어진다.
		var frames: SpriteFrames = _data.sprite_frames
		var length: float = frames.get_frame_count(_death_anim) / maxf(frames.get_animation_speed(_death_anim), 0.01)
		BattleFx.draw_shadow(self, Vector2.ZERO, _shadow_half_width(), clampf(1.0 - _death_time / length, 0.0, 1.0))
		_draw_death()
		return
	# 발밑 그림자 (사용자 요청 "실제 전장"). 비행 몬스터는 몸에서 떨어진 땅에 작고 옅게.
	if flying:
		BattleFx.draw_shadow(self, Vector2.ZERO, _shadow_half_width() * 0.75, 0.6)
	else:
		BattleFx.draw_shadow(self, Vector2(0, lunge), _shadow_half_width())
	if _data.sprite_frames != null:
		# 그림이 있는 몬스터 (그림 안에 발밑 그림자가 있다).
		var fly: int = FLY_HEIGHT if _data.movement == MonsterData.Movement.FLYING else 0
		_draw_defense_sprite(Vector2(0, lunge - fly - (1 if _hit_flash > 0.0 else 0)))
		top = _sprite_head_y(lunge - fly)
		_draw_boss_hp(top)
		if _taunt_hero >= 0:
			TauntMark.draw(self, Vector2(0, top - 2), _taunt_age)
		return
	if flying:
		# 비행 몬스터: 몸을 띄워 그린다 (그림자는 위에서 발밑에 그렸다).
		top -= FLY_HEIGHT
	# [임시] 그림이 없는 몬스터 (사용자 요청 "실제 전장" 4-2의 9번): 도트 작업 세션의 그림이 오기 전까지 네모 대신
	# 두건 쓴 몸을 문서 색 경사로 그린다. 몬스터 색은 성벽 돌 회갈색 쪽으로 낮추고, 빛은 왼쪽 위에서 온다.
	if _hit_flash > 0.0:
		top -= 1
	var body: Color = _data.color.lerp(Color("4a4750"), 0.6)
	if _hit_flash > 0.0:
		body = body.lightened(0.7)
	var dark: Color = body.darkened(0.5)
	@warning_ignore("integer_division")
	var hood: int = maxi(size / 3, 3)
	draw_rect(Rect2(left + 1, top + hood - 1, size - 2, size - hood + 1), dark)
	draw_rect(Rect2(left + 2, top + hood, size - 4, size - hood - 1), body)
	draw_rect(Rect2(left + 2, top + hood, 1, size - hood - 1), body.lightened(0.25))
	draw_rect(Rect2(left + 3, top, size - 6, hood + 2), dark)
	draw_rect(Rect2(left + 4, top + 1, size - 8, hood), body.darkened(0.15))
	draw_rect(Rect2(left + 4, top + 1, 1, hood), body.lightened(0.2))
	# 두건 안 얼굴 그늘과 빛나는 눈 (아래, 성벽 쪽을 본다).
	draw_rect(Rect2(left + 5, top + hood - 2, size - 10, 3), Color("141216"))
	_draw_boss_hp(top)
	@warning_ignore("integer_division")
	var eye: int = maxi(size / 8, 1)
	draw_rect(Rect2(left + 5, top + hood - 1, eye, 1), COLOR_EYE)
	draw_rect(Rect2(left + size - 5 - eye, top + hood - 1, eye, 1), COLOR_EYE)
	if _taunt_hero >= 0:
		# 도발당한 몬스터는 머리 위에 붉은 분노 표식.
		TauntMark.draw(self, Vector2(0, top - 2), _taunt_age)


## 디펜스 몬스터 그림 (MonsterData.sprite_frames, 사용자 요청: 튜토리얼 몬스터를 블러드 몬스터 그림으로).
## 몬스터는 성벽(아래) 쪽으로 오므로 앞모습(_front)을 쓰고, 옆으로 더 많이 움직이면(판을 따라 돌 때 등) 그쪽 모습(_left/_right).
## 공격한 뒤 공격 동작을 한 번, 움직이면 걷기, 멈춰 있으면 서기. 방향 그림이 없으면 이름 없는 것(idle/walk/attack)을 쓴다.
## 이름이 탐색 전투 몬스터(BattleMonster)의 것과 겹치지 않게 _sprite_를 붙였다.
func _update_sprite_anim(delta: float) -> void:
	if _data.sprite_frames == null:
		return
	_sprite_time += delta
	_sprite_attack_time += delta
	var step: Vector2 = position - _sprite_last_pos
	_sprite_last_pos = position
	_sprite_walking = step.length_squared() > 0.0001
	if _sprite_walking:
		if absf(step.x) > absf(step.y) * 1.5:
			_sprite_dir = "_right" if step.x > 0.0 else "_left"
		else:
			_sprite_dir = "_front"
	queue_redraw()


## 죽음: 쓰러짐 그림이 있으면 (앞으로 오다 죽으면 death_front, 옆으로 가다 죽으면 death_left/right) 그 자리에서 다 보여 준 뒤 지운다.
## 디펜스는 died를 받으면 몬스터 목록에서 뺀다. 그래서 쓰러지는 동안은 아무도 노리지 않고, 맞지 않고(체력 0), 길도 막지 않는다.
## 쓰러짐 그림이 없으면 바로 지운다.
## 화면 흔들림 (디펜스만, 사용자 요청 "실제 전장"): 성벽을 때리면 작게, 보스 내려치기는 크게.
func _shake_battlefield(slam: bool) -> void:
	if not play_death:
		return
	var field: Battlefield = BattleFx.find_battlefield(self)
	if field == null:
		return
	if slam:
		field.shake(Battlefield.SHAKE_SLAM_PX, Battlefield.SHAKE_SLAM_TIME)
	else:
		field.shake_wall_hit()


## 쓰러졌는지 (쓰러지는 그림을 보이는 중이거나 이미 죽었다).
func is_dying() -> bool:
	return _hp <= 0.0 or _death_anim != &""


func _die() -> void:
	# 쓰러진 자리에 핏자국을 남긴다 (사용자 요청 "실제 전장", 디펜스만. 보스는 크게 여러 개).
	if play_death:
		var field: Battlefield = BattleFx.find_battlefield(self)
		if field != null:
			field.add_blood(position, 3 if _data is BossData else 1)
	var frames: SpriteFrames = _data.sprite_frames
	if not play_death or frames == null:
		queue_free()
		return
	var anim: StringName = _sprite_anim_name("death")
	if not frames.has_animation(anim):
		queue_free()
		return
	_death_anim = anim
	_death_time = 0.0
	_taunt_hero = -1
	queue_redraw()


func _update_death(delta: float) -> void:
	_death_time += delta
	var frames: SpriteFrames = _data.sprite_frames
	if _death_time >= frames.get_frame_count(_death_anim) / frames.get_animation_speed(_death_anim):
		queue_free()
		return
	queue_redraw()


func _draw_death() -> void:
	var frames: SpriteFrames = _data.sprite_frames
	var count: int = frames.get_frame_count(_death_anim)
	var index: int = mini(int(floorf(_death_time * frames.get_animation_speed(_death_anim))), count - 1)
	var texture: Texture2D = frames.get_frame_texture(_death_anim, index)
	if texture == null:
		return
	var s: float = _data.sprite_scale
	draw_texture_rect(texture, Rect2((-_data.sprite_origin * s).round(), texture.get_size() * s), false)


func _sprite_anim_name(action: String) -> StringName:
	var frames: SpriteFrames = _data.sprite_frames
	var named: StringName = StringName(action + _sprite_dir)
	if frames.has_animation(named):
		return named
	named = StringName(action + "_front")
	return named if frames.has_animation(named) else StringName(action)


func _draw_defense_sprite(feet: Vector2) -> void:
	var frames: SpriteFrames = _data.sprite_frames
	var anim: StringName = _sprite_anim_name(_sprite_attack_action)
	var time: float = _sprite_time
	if frames.has_animation(anim) and _sprite_attack_time < frames.get_frame_count(anim) / frames.get_animation_speed(anim):
		time = _sprite_attack_time
	else:
		anim = _sprite_anim_name("walk" if _sprite_walking else "idle")
	if not frames.has_animation(anim):
		return
	var count: int = frames.get_frame_count(anim)
	var index: int = int(floorf(time * frames.get_animation_speed(anim)))
	index = posmod(index, count) if frames.get_animation_loop(anim) else mini(index, count - 1)
	var texture: Texture2D = frames.get_frame_texture(anim, index)
	if texture == null:
		return
	var s: float = _data.sprite_scale
	draw_texture_rect(texture, Rect2((feet - _data.sprite_origin * s).round(), texture.get_size() * s), false,
			HIT_FLASH_COLOR if _hit_flash > 0.0 else Color.WHITE)


## 발밑 그림자 가로 반지름: 그림이 있으면 앞모습 서기 첫 칸의 보이는 폭으로, 없으면 몸 크기로 정한다 (종류마다 한 번 잰다).
static var _shadow_cache: Dictionary = {}
func _shadow_half_width() -> float:
	if not _shadow_cache.has(_data):
		var half: float = _data.size * BattleFx.SHADOW_WIDTH_RATE
		var frames: SpriteFrames = _data.sprite_frames
		if frames != null:
			var anim: StringName = &"idle_front" if frames.has_animation(&"idle_front") else &"idle"
			var texture: Texture2D = frames.get_frame_texture(anim, 0) if frames.has_animation(anim) else null
			if texture != null:
				half = texture.get_image().get_used_rect().size.x * _data.sprite_scale * 0.42
		_shadow_cache[_data] = half
	return float(_shadow_cache[_data])


## 머리 꼭대기 높이 (도발 표식, 보스 체력 막대 자리): 앞모습 서기 첫 칸의 보이는 부분 맨 위 (몬스터 종류마다 한 번 잰다).
static var _sprite_head_cache: Dictionary = {}
func _sprite_head_y(feet_y: int) -> int:
	if not _sprite_head_cache.has(_data):
		var frames: SpriteFrames = _data.sprite_frames
		var anim: StringName = &"idle_front" if frames.has_animation(&"idle_front") else &"idle"
		var texture: Texture2D = frames.get_frame_texture(anim, 0) if frames.has_animation(anim) else null
		var used_top: int = texture.get_image().get_used_rect().position.y if texture != null else int(_data.sprite_origin.y) - _data.size
		_sprite_head_cache[_data] = (used_top - _data.sprite_origin.y) * _data.sprite_scale
	return feet_y + int(_sprite_head_cache[_data])


func _ready() -> void:
	_sprite_last_pos = position
	# 나온 첫 화면부터 숲에 가려지게 한다 (첫 _process보다 먼저 그려진다).
	if _data != null:
		_update_forest_cover(0.0)


## 숲 속(FortressArt.is_in_forest, 숲 속 길은 아니다)에 있는 지상 몬스터는 보이지 않고, 숲을 벗어나면 나타난다.
## 보스와 비행 몬스터는 늘 보인다. 가려진 동안은 공격받지 않는다 (화살·영웅 공격이 고르지 않고, 범위 스킬에도 맞지 않는다).
## 몬스터 쪽 행동(움직임, 공격)은 그대로다.
func _update_forest_cover(delta: float) -> void:
	if not forest_cover:
		return
	_in_forest = _data.movement == MonsterData.Movement.GROUND and not (_data is BossData) \
			and FortressArt.is_in_forest(position)
	var target: float = 0.0 if _in_forest else 1.0
	if _forest_alpha < 0.0:
		_forest_alpha = target
	else:
		_forest_alpha = move_toward(_forest_alpha, target, delta / FOREST_FADE_TIME)
	modulate.a = _forest_alpha


## 보스: 액티브 스킬을 쿨타임마다 쓴다.
## 내려치기 보스면 기본 공격 대신 내려치기를 시작한다 (피해는 내려치는 칸에 _slam_hit가 준다). 시작했으면 참.
## plank: 막아선 판을 때리던 중이면 그 판 (함께 때린다).
func _start_slam(plank: ObstacleLayer.Plank) -> bool:
	var boss: BossData = _data as BossData
	if boss == null or boss.slam_radius <= 0.0:
		return false
	_sprite_attack_action = "slam"
	_sprite_attack_time = 0.0
	_slam_pending = true
	_slam_plank = plank
	queue_redraw()
	return true


func _update_slam() -> void:
	if not _slam_pending:
		return
	var boss: BossData = _data as BossData
	var speed: float = 10.0
	if _data.sprite_frames != null:
		var anim: StringName = _sprite_anim_name("slam")
		if _data.sprite_frames.has_animation(anim):
			speed = _data.sprite_frames.get_animation_speed(anim)
	if _sprite_attack_time < boss.slam_hit_frame / speed:
		return
	_slam_pending = false
	_slam_hit(Units.to_px(boss.slam_radius))


## 내려치기가 그 몸에 닿는 거리인지 (내려치는 보스가 몸이 닿기 전에 멈춰 내려친다. 반경의 90%, 조금 안쪽까지 다가간다).
func _slam_reaches(body: Rect2) -> bool:
	var boss: BossData = _data as BossData
	if boss == null or boss.slam_radius <= 0.0:
		return false
	var feet: Vector2 = position
	var nearest: Vector2 = Vector2(clampf(feet.x, body.position.x, body.end.x), clampf(feet.y, body.position.y, body.end.y))
	return feet.distance_to(nearest) <= Units.to_px(boss.slam_radius) * 0.9


## 내려쳤다: 발밑에서 반경 안에 몸이 닿는 영웅 모두(성벽 위 영웅도), 반경 안에 성벽이 있으면 성벽,
## 때리던 판이 있으면 그 판에 기본 공격 피해를 준다.
func _slam_hit(radius: float) -> void:
	var feet: Vector2 = position
	_shake_battlefield(true)
	# 충격파 빛 [임시]: 발밑에서 옅은 흙빛이 번쩍인다.
	var lights: BattleLighting = BattleLighting.of(self)
	if lights != null:
		lights.flash(get_parent().to_global(feet), SLAM_LIGHT_COLOR, 0.9, radius * 1.2, 0.12)
	for i: int in _squad.count():
		if not _squad.is_alive(i):
			continue
		var body: Rect2 = _squad.get_body_rect(i)
		var nearest: Vector2 = Vector2(clampf(feet.x, body.position.x, body.end.x), clampf(feet.y, body.position.y, body.end.y))
		# 성벽 앞 영웅은 보스의 근접 공격 거리 안이어도 맞는다 (근접 영웅이 보스를 치는 거리보다 길다).
		var in_reach: bool = _squad.is_in_field(i) and get_center().distance_to(body.get_center()) <= _melee_reach_to_hero(body)
		if feet.distance_to(nearest) <= radius or in_reach:
			attacked_hero.emit(i, _data.attack_damage)
	# 성벽 앞면 (보루가 반경 안에 걸치면 보루 앞면). 몬스터가 성벽에 붙어 서는 곳과 같다.
	# 내려치기는 바닥의 원이라 세로로는 반경 x GROUND_SQUASH까지만 닿는다 (사용자 요청: 어그로로 성벽에서 떨어진 보스가
	# 내려쳐도 성벽이 맞았다. 충격파가 성벽에 닿을 때만 맞는다).
	# 그래도 떨어져서 때리는 것 같다고 해서(사용자 요청) 그 거리의 SLAM_WALL_REACH_RATE배까지만 본다.
	var wall_gap: float = _stop_y + FortressArt.wall_front_y_span(feet.x - radius, feet.x + radius) - Battlefield.WALL_TOP - feet.y
	if wall_gap <= radius * Battlefield.GROUND_SQUASH * SLAM_WALL_REACH_RATE:
		attacked.emit(_data.attack_damage)
	if _slam_plank != null:
		_obstacles.damage_plank(_slam_plank, _data.attack_damage)
		_slam_plank = null
	# 둘레의 다른 몬스터도 맞는다 (사용자 요청). 발밑이 반경 안에 있는 몬스터. 숲에 가려진 몬스터는 take_damage가 막는다.
	# [임시] 피해는 기본 공격 피해에 보스 속성을 쓴다 (맞는 몬스터의 방어력·속성 배율 적용).
	var parent: Node = get_parent()
	if parent == null:
		return
	for node: Node in parent.get_children():
		var other: Monster = node as Monster
		if other == null or other == self or other._data == null or other._death_anim != &"":
			continue
		if feet.distance_to(other.position) <= radius:
			other.take_damage(_data.attack_damage, _data.element, false)


func _update_boss_skill(delta: float) -> void:
	var boss: BossData = _data as BossData
	if boss == null or boss.skill == null:
		return
	_skill_timer += delta
	if _skill_timer < boss.skill.cooldown:
		return
	_skill_timer = 0.0
	var context: SkillContext = SkillContext.new()
	context.caster_index = -1
	context.caster_node = self
	context.origin = get_center()
	context.point = get_center()
	context.squad = _squad
	context.layer = _effect_parent()
	context.damage_multiplier = 1.0
	boss.skill.cast(context)


## 속박: 시야 안에 성벽 앞 영웅이 있으면 그 영웅 모두를 묶는다 (BossData.root_duration초, 쿨타임 root_cooldown초).
func _update_boss_root(delta: float) -> void:
	var boss: BossData = _data as BossData
	if boss == null or boss.root_duration <= 0.0:
		return
	if _root_line_left > 0.0:
		_root_line_left -= delta
		queue_redraw()
	_root_cooldown_left -= delta
	if _root_cooldown_left > 0.0:
		return
	var sight: float = Units.to_px(boss.sight)
	var center: Vector2 = get_center()
	_root_lines.clear()
	for i: int in _squad.count():
		if not _squad.is_alive(i) or not _squad.is_in_field(i):
			continue
		if center.distance_to(_squad.get_body_rect(i).get_center()) > sight:
			continue
		_squad.root_hero(i, boss.root_duration)
		var body: Rect2 = _squad.get_body_rect(i)
		_root_lines.append(Vector2(body.get_center().x, body.end.y))
	if _root_lines.is_empty():
		return
	_root_cooldown_left = boss.root_cooldown
	_root_line_left = ROOT_LINE_TIME
	queue_redraw()


## 속박을 쓴 순간 보스에서 묶인 영웅 발밑으로 뻗는 보랏빛 사슬 줄 [임시].
const ROOT_LINE_TIME: float = 0.35
const ROOT_LINE_COLOR: Color = Color("b07cff")


func _draw_root_lines() -> void:
	if _root_line_left <= 0.0:
		return
	var alpha: float = clampf(_root_line_left / ROOT_LINE_TIME, 0.0, 1.0)
	var from: Vector2 = get_center() - position
	for target: Vector2 in _root_lines:
		var to: Vector2 = target - position
		# 고리를 띄엄띄엄 찍어 사슬처럼 보이게 한다.
		var length: float = from.distance_to(to)
		var steps: int = maxi(int(length / 4.0), 1)
		for k: int in steps + 1:
			var p: Vector2 = from.lerp(to, float(k) / float(steps)).round()
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color("2a1240", alpha * 0.8))
			draw_rect(Rect2(p - Vector2(0, 0), Vector2(2, 2) if k % 2 == 0 else Vector2(1, 1)), Color(ROOT_LINE_COLOR, alpha))


## 보스는 체력 막대를 몸 위에 보인다.
func _draw_boss_hp(top: int) -> void:
	if not (_data is BossData):
		return
	_draw_root_lines()
	var width: float = _data.size + 8.0
	var bar: Rect2 = Rect2(-width * 0.5, top - 5.0, width, 2.0)
	draw_rect(bar, Color(0.1, 0.1, 0.12, 0.9))
	var ratio: float = clampf(_hp / _data.max_hp, 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color("e05050"))


## 속박되어 성벽 앞에 서 있는 영웅 중 가장 가까운 영웅. 없으면 -1 (보스가 다가가 때린다).
func _nearest_rooted_hero() -> int:
	var center: Vector2 = get_center()
	var best: int = -1
	var best_distance: float = INF
	for i: int in _squad.count():
		if not _squad.is_alive(i) or not _squad.is_in_field(i) or not _squad.is_rooted(i):
			continue
		var distance: float = center.distance_to(_squad.get_body_rect(i).get_center())
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## 공격이 닿는, 성벽 앞에 내려간 영웅 중 가장 가까운 영웅. 없으면 -1.
## 근접은 몸이 닿는 거리, 원거리는 사거리.
func _field_hero_in_reach() -> int:
	var center: Vector2 = get_center()
	var best: int = -1
	var best_distance: float = INF
	for i: int in _squad.count():
		if not _squad.is_alive(i) or not _squad.is_in_field(i):
			continue
		var body: Rect2 = _squad.get_body_rect(i)
		var reach: float = _melee_reach_to_hero(body)
		if _data.attack_kind == MonsterData.AttackKind.RANGED:
			reach = Units.to_px(_data.attack_range)
		var distance: float = center.distance_to(body.get_center())
		if distance <= reach and distance < best_distance:
			best = i
			best_distance = distance
	return best


## 근접 공격이 그 영웅에게 닿는 거리 (몸 가운데끼리). 보통은 몸이 닿는 거리.
## 보스는 근접 영웅의 기본 공격보다 BOSS_REACH_MARGIN만큼 더 멀리서 때린다 (사용자 요청: 근접 영웅이 보스를 칠 수 있으면 보스도 그 영웅을 칠 수 있다).
const BOSS_REACH_MARGIN: float = 4.0
## [임시] 내려치기가 성벽에 닿는 세로 거리 = 바닥 타원 세로 반경(약 31px) x 이 값 (약 15px).
const SLAM_WALL_REACH_RATE: float = 0.5
## [임시] 내려치기 충격파 빛 색.
const SLAM_LIGHT_COLOR: Color = Color("ffe8b0")


func _melee_reach_to_hero(body: Rect2) -> float:
	var reach: float = get_radius() + body.size.x * 0.5 + 1.0
	if _data is BossData:
		reach = maxf(reach, _squad.get_max_melee_reach_px() + get_radius() + BOSS_REACH_MARGIN)
	return reach


## 판을 부수는 몬스터인지: 근접-지상 보스.
func _breaks_planks() -> bool:
	return _data is BossData and _data.attack_kind == MonsterData.AttackKind.MELEE \
			and _data.movement == MonsterData.Movement.GROUND


## 막아선 판을 기본 공격으로 때린다. 판의 내구도가 0이 되면 판이 사라지고 다시 내려간다.
func _attack_plank(delta: float, plank: ObstacleLayer.Plank) -> void:
	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		if _start_slam(plank):
			return
		_lunge_left = LUNGE_TIME
		_sprite_attack_time = 0.0
		_obstacles.damage_plank(plank, _data.attack_damage)
		queue_redraw()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		if _lunge_left <= 0.0:
			queue_redraw()


## 성벽(또는 성벽 위 영웅)을 공격하는 자리에 와 있는지. 성벽 위 영웅은 이런 몬스터를 쫓아가 친다.
## 근접 몬스터는 성벽에 붙었을 때, 원거리 몬스터는 사거리에 들어와 멈춰서 성벽 쪽을 쏠 때.
func is_attacking_wall() -> bool:
	return _at_wall


## 지금 자리에서 발이 멈추는 성벽 앞면 y (보루 앞이면 보루 앞면). 이 y에 닿아 있으면 성벽에 붙은 것이다.
func get_wall_stop_y() -> float:
	return _wall_stop_y(position.x)
