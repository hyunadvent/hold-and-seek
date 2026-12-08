class_name BattleMonster
extends Monster
## 탐색 전투(횡스크롤)의 몬스터. 디펜스 몬스터(피해, 속성, 도발)를 그대로 쓰고 움직임만 바꾼다.
## 가장 가까운 살아 있는 영웅(도발당했으면 그 영웅)에게 다가가,
## 근접 몬스터는 영웅 앞(오른쪽)에 붙으면, 원거리 몬스터는 사거리에 들어오면 멈추고 공격 간격마다 때린다.
## 위치의 기준점은 몸의 아래쪽 가운데다 (디펜스와 같다).

## 몬스터끼리 이 거리(px)보다 가까우면 서로 밀어낸다 (몸 크기의 비율).
const SEPARATION: float = 0.9
## 영웅과 가로로 이만큼(px)보다 멀면 처음 선 높이를 지킨 채 곧장 다가온다 (위아래로 넓게 퍼진 채 몰려온다).
## 가까워질수록 영웅 쪽으로 높이를 맞춘다.
const KEEP_LANE_X: float = 160.0
## 원거리 공격 연출 시간(초).
const SHOT_TIME: float = 0.15
const COLOR_SHOT: Color = Color(1.0, 0.6, 0.5)
const COLOR_HP_BACK: Color = Color(0.1, 0.1, 0.12, 0.9)
const COLOR_HP: Color = Color("e05050")

## 같은 판의 몬스터들 (서로 밀어내기용).
var others: Array[Monster] = []
## 움직일 수 있는 영역 (발 위치).
var bounds: Rect2 = Rect2(0, 0, 640, 300)
var _shot_left: float = 0.0
var _shot_to: Vector2 = Vector2.ZERO
## 그림: 지난 공격부터 지난 시간(초), 이번 프레임에 걸었는지, 왼쪽(영웅 쪽)을 보는지.
var _anim_time: float = 0.0
var _attack_time: float = INF
var _walking: bool = false
var _face_left: bool = true


func setup_battle(data: MonsterData, move_speed: float, squad: HeroSquad, same_element_rate: float) -> void:
	_data = data
	_move_speed = move_speed
	_hp = data.max_hp
	_squad = squad
	_same_element_rate = same_element_rate
	_attack_timer = data.attack_interval * randf()


func get_data() -> MonsterData:
	return _data


func _process(delta: float) -> void:
	_lunge_left = maxf(_lunge_left - delta, 0.0)
	_shot_left = maxf(_shot_left - delta, 0.0)
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_anim_time += delta
	_taunt_age += delta
	_attack_time += delta
	_walking = false
	var target: int = _pick_target()
	if target >= 0:
		var body: Rect2 = _squad.get_body_rect(target)
		var hero_center: Vector2 = body.get_center()
		var center: Vector2 = get_center()
		if absf(hero_center.x - center.x) > 1.0:
			_face_left = hero_center.x < center.x
		var in_reach: bool
		var goal: Vector2 = hero_center
		if _data.attack_kind == MonsterData.AttackKind.RANGED:
			in_reach = center.distance_to(hero_center) <= Units.to_px(_data.attack_range)
		else:
			# 근접은 영웅 앞(영웅이 바라보는 쪽)에 서야 친다 (사방에서 둘러싸지 않는다). 위아래로는 영웅 키만큼 비껴 서도 된다.
			var facing: float = (_squad as BattleSquad).get_facing(target) if _squad is BattleSquad else 1.0
			var edge_x: float = body.end.x if facing > 0.0 else body.position.x
			var front_x: float = edge_x + _body_radius() * facing
			var reach_y: float = body.size.y * 0.5 + _body_radius() * 0.5
			var ahead: float = (center.x - edge_x) * facing
			in_reach = ahead >= 0.0 and ahead <= _body_radius() + 2.0 and absf(center.y - hero_center.y) <= reach_y
			# 보스는 근접 영웅의 기본 공격보다 멀리서 때린다 (사용자 요청: 근접 영웅이 보스를 칠 수 있으면 보스도 그 영웅을 칠 수 있다).
			if _data is BossData and not in_reach:
				var hero_front: Vector2 = _squad.get_front_point(target)
				in_reach = hero_front.distance_to(center) <= _squad.get_max_melee_reach_px() + get_radius() + BOSS_REACH_MARGIN
			goal = Vector2(front_x, clampf(center.y, hero_center.y - reach_y, hero_center.y + reach_y))
		if not in_reach:
			position += _approach_direction(center, goal) * _move_speed * delta
			_walking = true
		elif _attack_timer <= 0.0:
			_attack_timer = _data.attack_interval
			_lunge_left = LUNGE_TIME
			_attack_time = 0.0
			if _data.attack_kind == MonsterData.AttackKind.RANGED:
				_shot_left = SHOT_TIME
				_shot_to = hero_center
			_squad.damage_hero(target, _data.attack_damage)
	_separate()
	position = position.clamp(bounds.position, bounds.end)
	queue_redraw()


## 도발한 영웅이 살아 있으면 그 영웅, 아니면 가장 가까운 살아 있는 영웅.
func _pick_target() -> int:
	if _squad.is_alive(_taunt_hero):
		return _taunt_hero
	_taunt_hero = -1
	var best: int = -1
	var best_distance: float = INF
	for i: int in _squad.count():
		if not _squad.is_alive(i):
			continue
		var distance: float = get_center().distance_to(_squad.get_body_rect(i).get_center())
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


## [임시] 그림 크기에 맞춘 몸 반지름 = 판정 크기(size)의 이 비율 (그림이 판정보다 커서 겹쳐 보였다).
const BODY_RADIUS_RATE: float = 0.7


## 그림 크기에 맞춘 몸 반지름 (근접이 서는 거리, 영웅·몬스터끼리 밀어내기에 쓴다).
func _body_radius() -> float:
	return _data.size * BODY_RADIUS_RATE


func _separate() -> void:
	# 영웅 몸 안으로 파고들지 않게 영웅에게서 밀려난다 (영웅은 밀리지 않는다).
	var center: Vector2 = get_center()
	for i: int in _squad.count():
		if not _squad.is_alive(i):
			continue
		var hero: Rect2 = _squad.get_body_rect(i)
		var hero_gap: float = hero.size.x * 0.5 + _body_radius()
		var away: Vector2 = center - hero.get_center()
		var hero_distance: float = away.length()
		if hero_distance < hero_gap:
			if hero_distance < 0.01:
				away = Vector2.RIGHT
				hero_distance = 1.0
			var push: Vector2 = away / hero_distance * (hero_gap - hero_distance)
			position += push
			center += push
	for other: Monster in others:
		if other == self or not is_instance_valid(other):
			continue
		var other_radius: float = (other as BattleMonster)._body_radius() if other is BattleMonster else other.get_radius()
		var gap: float = (_body_radius() + other_radius) * SEPARATION
		var offset: Vector2 = position - other.position
		var distance: float = offset.length()
		if distance < gap:
			if distance < 0.01:
				offset = Vector2(0, 1 if get_instance_id() > other.get_instance_id() else -1)
				distance = 1.0
			position += offset / distance * (gap - distance) * 0.5


func _draw() -> void:
	if _data == null:
		return
	var size: int = _data.size
	# 때릴 때 왼쪽(영웅 쪽)으로 내민다.
	var lunge: int = -LUNGE_DISTANCE if _lunge_left > 0.0 else 0
	@warning_ignore("integer_division")
	var left: int = -size / 2 + lunge
	var top: int = -size
	if _data.movement == MonsterData.Movement.FLYING:
		# 그림이 있으면 그림 속 그림자를 그림자 층이 땅에 그린다.
		if _data.sprite_frames == null:
			@warning_ignore("integer_division")
			draw_rect(Rect2(-size / 2 + 2, 1, size - 4, 3), COLOR_SHADOW)
		top -= FLY_HEIGHT
	if _data.sprite_frames != null:
		_draw_sprite(top + size)
	else:
		draw_rect(Rect2(left, top, size, size), _data.color)
		# 왼쪽(영웅 쪽)을 보는 눈.
		@warning_ignore("integer_division")
		var eye: int = maxi(size / 8, 1)
		draw_rect(Rect2(left + eye, top + eye * 2, eye, eye), COLOR_EYE)
		draw_rect(Rect2(left + eye * 3, top + eye * 2, eye, eye), COLOR_EYE)
	if _taunt_hero >= 0:
		# 도발당한 몬스터는 머리 위에 붉은 분노 표식.
		TauntMark.draw(self, Vector2(lunge, _head_y(top + size, top) - 2), _taunt_age)
	# 체력 막대 (다쳤을 때만).
	if _hp < _data.max_hp:
		var bar: Rect2 = Rect2(-size * 0.5, 2.0, size, 2.0)
		draw_rect(bar, COLOR_HP_BACK)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(_hp / _data.max_hp, 0.0, 1.0), bar.size.y)), COLOR_HP)
	if _shot_left > 0.0:
		draw_line(get_center() - position, _shot_to - position, Color(COLOR_SHOT, _shot_left / SHOT_TIME), 1.0)


## 머리 꼭대기 높이 (도발 표식 자리). 그림이 있으면 서기 첫 칸의 보이는 부분 맨 위를 재어(몬스터 종류마다 한 번) 쓴다.
## feet_y: 발 높이, box_top: 그림이 없을 때 쓰는 몸 사각형 위.
static var _head_cache: Dictionary = {}
func _head_y(feet_y: int, box_top: int) -> int:
	var frames: SpriteFrames = _data.sprite_frames
	if frames == null or not frames.has_animation(&"idle"):
		return box_top
	if not _head_cache.has(_data):
		var texture: Texture2D = frames.get_frame_texture(&"idle", 0)
		var used_top: int = texture.get_image().get_used_rect().position.y if texture != null else 0
		_head_cache[_data] = (used_top - _data.sprite_origin.y) * _data.sprite_scale
	return feet_y + int(_head_cache[_data])


## 몬스터 그림 한 칸: 공격 동작 중이면 공격, 걸으면 걷기, 아니면 서기.
## 그림 안의 발밑 그림자는 빼고 그린다 (그림자는 BattleShadows 층이 모든 몬스터 아래에 그린다).
## feet_y: 발 높이 (날면 위로 뜬다).
func _draw_sprite(feet_y: int) -> void:
	if material == null:
		material = BattleShadows.body_material()
	_draw_frame(self, Vector2(0, feet_y))


## 그림자 층(BattleShadows)이 부른다: 지금 그림을 땅 위 발 자리에 그린다 (그 층의 셰이더가 그림자만 남긴다).
## 나는 몬스터도 그림자는 땅에 남는다.
func draw_shadow(canvas: CanvasItem) -> void:
	if _data == null or _data.sprite_frames == null:
		return
	_draw_frame(canvas, position)


## 지금 그림 한 칸을 canvas에 그린다. feet: canvas 좌표의 발 위치.
## 그림은 오른쪽을 보므로 영웅이 왼쪽이면 발을 축으로 좌우를 뒤집는다.
func _draw_frame(canvas: CanvasItem, feet: Vector2) -> void:
	var frames: SpriteFrames = _data.sprite_frames
	var anim: StringName = &"idle"
	var time: float = _anim_time
	if frames.has_animation(&"attack") and _attack_time < frames.get_frame_count(&"attack") / frames.get_animation_speed(&"attack"):
		anim = &"attack"
		time = _attack_time
	elif _walking and frames.has_animation(&"walk"):
		anim = &"walk"
	if not frames.has_animation(anim):
		return
	var count: int = frames.get_frame_count(anim)
	var index: int = int(floorf(time * frames.get_animation_speed(anim)))
	index = posmod(index, count) if frames.get_animation_loop(anim) else mini(index, count - 1)
	var texture: Texture2D = frames.get_frame_texture(anim, index)
	if texture == null:
		return
	var s: float = _data.sprite_scale
	var rect: Rect2 = Rect2((-_data.sprite_origin * s).round(), texture.get_size() * s)
	canvas.draw_set_transform(feet.round(), 0.0, Vector2(-1, 1) if _face_left else Vector2.ONE)
	canvas.draw_texture_rect(texture, rect, false)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 다가가는 방향: 멀리 있을 때는 가로로만 오고, 가까워질수록(KEEP_LANE_X 안) 영웅의 높이로 꺾는다.
func _approach_direction(from: Vector2, to: Vector2) -> Vector2:
	var offset: Vector2 = to - from
	var turn: float = clampf(1.0 - absf(offset.x) / KEEP_LANE_X, 0.0, 1.0)
	var direction: Vector2 = Vector2(offset.x, offset.y * turn)
	if direction.length() < 0.01:
		return from.direction_to(to)
	return direction.normalized()
