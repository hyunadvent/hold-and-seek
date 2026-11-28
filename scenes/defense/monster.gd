class_name Monster
extends Node2D
## 위에서 내려와 성벽에 닿으면 멈추고 일정 간격으로 성벽을 때린다.
## 도발당하면 그 영웅 쪽으로 방향을 바꿔 성벽 위를 따라 그 영웅 앞까지 간다.
## 거기서 성벽 위 영웅을 공격할 수 있는 몬스터(근접-지상이 아닌 몬스터)는 그 영웅을 때리고,
## 근접-지상 몬스터는 그 영웅 앞의 성벽을 때린다.
## 성벽 앞(전장)에 내려간 영웅이 시야 안에 들어오면, 종류와 상관없이 그 영웅을 먼저 공격한다.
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
const COLOR_TAUNTED: Color = Color("ffd0a0")
## 비행 몬스터 연출: 몸을 띄우는 높이(px)와 그림자 색.
const FLY_HEIGHT: int = 4
const COLOR_SHADOW: Color = Color(0.0, 0.0, 0.0, 0.3)
## 판의 기울기(아래로 향하는 성분)가 이보다 작으면 수평 판으로 보고 가까운 끝으로 돌아간다.
const SLIDE_MIN_SLOPE: float = 0.2
## 도발한 영웅 앞에 이만큼(영웅 몸 절반 + 내 몸 절반) 가까이 가면 때리기 시작한다.
const HERO_HALF_WIDTH: float = 10.0

var _data: MonsterData
var _move_speed: float = 0.0
var _stop_y: float = 0.0
var _hp: float = 0.0
## 이미 날아오고 있는 화살들이 줄 피해의 합. 같은 몬스터에 화살이 몰리지 않게 한다.
var _incoming_damage: float = 0.0
var _attack_timer: float = 0.0
var _lunge_left: float = 0.0
## 놓인 장애물(판)들.
var _obstacles: ObstacleLayer
## 판에 막혀 옆으로 돌아가는 방향. -1 왼쪽, 1 오른쪽, 0은 막히지 않음.
var _slide_direction: int = 0
var _squad: HeroSquad
## 같은 속성 공격을 받을 때의 피해 비율.
var _same_element_rate: float = 0.7
## 나를 도발한 영웅. 없으면 -1.
var _taunt_hero: int = -1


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


## 날아오는 화살만으로 이미 죽게 되어 있는지.
func is_doomed() -> bool:
	return _incoming_damage >= _hp


func reserve_damage(damage: float) -> void:
	_incoming_damage += damage


## 피해를 받는다. 속성에 따라 실제로 받는 양이 달라진다.
func take_damage(damage: float, element: Element.Type, was_reserved: bool) -> void:
	if was_reserved:
		_incoming_damage -= damage
	if _hp <= 0.0:
		# 이미 죽었다 (여러 공격이 같은 프레임에 맞힌 경우). 처치를 두 번 세지 않는다.
		return
	_hp -= damage * Element.damage_rate(element, _data.element, _same_element_rate)
	if _hp <= 0.0:
		died.emit(self)
		queue_free()


## 이 영웅 쪽으로 방향을 바꾼다.
func taunt(hero_index: int) -> void:
	_taunt_hero = hero_index
	_slide_direction = 0
	queue_redraw()


func get_taunt_hero() -> int:
	return _taunt_hero


func _process(delta: float) -> void:
	if _data == null:
		return
	if _taunt_hero >= 0 and not _squad.is_alive(_taunt_hero):
		# 도발한 영웅이 쓰러지면 다시 성벽을 노린다.
		_taunt_hero = -1
		queue_redraw()

	# 1순위: 시야 안에 들어온, 성벽 앞에 내려간 영웅 (모든 몬스터가 공격할 수 있다).
	# 2순위: 나를 도발한 영웅이 성벽 앞에 내려가 있으면 그 영웅에게 간다.
	var field_hero: int = _squad.find_field_hero_in_sight(get_center(), Units.to_px(_data.sight))
	if field_hero < 0 and _taunt_hero >= 0 and _squad.is_in_field(_taunt_hero):
		field_hero = _taunt_hero
	if field_hero >= 0:
		_engage_field_hero(delta, field_hero)
		return

	if position.y < _stop_y:
		var goal: Vector2 = Vector2(NAN, NAN)
		if _taunt_hero >= 0:
			goal = Vector2(_squad.get_front_point(_taunt_hero).x, _stop_y - get_radius())
		_move(delta, goal)
		return

	if _taunt_hero >= 0:
		# 성벽 위를 따라 도발한 영웅 앞까지 간다.
		var dx: float = _squad.get_front_point(_taunt_hero).x - position.x
		var reach: float = HERO_HALF_WIDTH + get_radius()
		if absf(dx) > reach:
			position.x += signf(dx) * minf(_move_speed * delta, absf(dx) - reach)
			return

	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		_lunge_left = LUNGE_TIME
		if _taunt_hero >= 0 and _data.can_attack_hero_on_wall():
			attacked_hero.emit(_taunt_hero, _data.attack_damage)
		else:
			attacked.emit(_data.attack_damage)
		queue_redraw()
	elif _lunge_left > 0.0:
		_lunge_left -= delta
		if _lunge_left <= 0.0:
			queue_redraw()


## 성벽 앞에 내려간 영웅에게 다가가고, 몸이 닿으면 그 영웅을 때린다.
func _engage_field_hero(delta: float, hero_index: int) -> void:
	var body: Rect2 = _squad.get_body_rect(hero_index)
	var center: Vector2 = get_center()
	if center.distance_to(body.get_center()) > get_radius() + body.size.x * 0.5 + 1.0:
		_move(delta, body.get_center())
		return
	_attack_timer += delta
	if _attack_timer >= _data.attack_interval:
		_attack_timer -= _data.attack_interval
		_lunge_left = LUNGE_TIME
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
		position = center + heading * step + Vector2(0.0, radius)
		position.y = minf(position.y, _stop_y)
		_slide_direction = 0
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
	position = next_center + Vector2(0.0, radius)
	position.y = minf(position.y, _stop_y)


func _draw() -> void:
	if _data == null:
		return
	var size: int = _data.size
	var lunge: int = LUNGE_DISTANCE if _lunge_left > 0.0 else 0
	@warning_ignore("integer_division")
	var left: int = -size / 2
	var top: int = -size + lunge
	if _data.movement == MonsterData.Movement.FLYING:
		# 비행 몬스터: 발밑에 그림자를 두고 몸을 띄워 그린다.
		@warning_ignore("integer_division")
		draw_rect(Rect2(left + 2, 1, size - 4, 3), COLOR_SHADOW)
		top -= FLY_HEIGHT
	draw_rect(Rect2(left, top, size, size), _data.color)
	if _taunt_hero >= 0:
		# 도발당한 몬스터는 테두리가 밝다.
		draw_rect(Rect2(left, top, size, size), COLOR_TAUNTED, false, 1.0)
	# 아래(성벽 쪽)를 보는 눈.
	@warning_ignore("integer_division")
	var eye: int = maxi(size / 8, 1)
	draw_rect(Rect2(left + eye * 2, top + size - eye * 4, eye, eye), COLOR_EYE)
	draw_rect(Rect2(left + size - eye * 3, top + size - eye * 4, eye, eye), COLOR_EYE)
