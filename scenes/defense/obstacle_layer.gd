class_name ObstacleLayer
extends Node2D
## 배치 단계에 들판에 놓는 장애물. 일정한 길이의 판이며, 각도를 돌려서 놓는다.
## 몬스터는 판에 막히면 판을 따라 미끄러져 돌아 내려온다.

## 판을 놓거나 치울 때마다 보낸다.
signal changed
## 웨이브 중에 판이 부서지면 보낸다.
signal plank_broken

## 판이 맞았을 때 밝게 보이는 시간(초).
const HIT_FLASH_TIME: float = 0.12
## 부서진 판 조각이 흩어지며 사라지는 시간(초).
const BREAK_TIME: float = 0.4
const COLOR_HP_BACK: Color = Color(0.0, 0.0, 0.0, 0.6)
const COLOR_HP: Color = Color("e0b070")

## 휠이나 Q/E를 한 번 돌릴 때 바뀌는 각도(도).
const ROTATE_STEP_DEGREES: float = 15.0
## 놓인 판을 눌러 치울 때 허용하는 여유 거리(px).
const PICK_MARGIN: float = 3.0
const COLOR_BODY: Color = Color("a0703a")
## 마우스를 올린 판(누르면 다시 집어 든다).
const COLOR_BODY_HOVER: Color = Color("e0b070")
const COLOR_EDGE: Color = Color("5c3a17")
const COLOR_GHOST_OK: Color = Color(1.0, 1.0, 1.0, 0.5)
const COLOR_GHOST_BLOCKED: Color = Color(0.9, 0.2, 0.2, 0.5)


## 판 하나. a와 b는 양 끝점(640x360 좌표).
class Plank:
	var a: Vector2
	var b: Vector2
	## 남은 내구도. 근접-지상 보스가 때려서 0이 되면 판이 사라진다.
	var hp: float = 0.0
	## 판이 맞았을 때 잠깐 밝게 보이는 남은 시간(초).
	var flash_left: float = 0.0

	func _init(start: Vector2, end: Vector2, max_hp: float) -> void:
		a = start
		b = end
		hp = max_hp


## 놓인 판들. 몬스터가 이 레이어를 통해 막힘을 확인한다.
var planks: Array[Plank] = []
## 판의 두께(px).
var thickness: float = 6.0
## 판에 막혀 미끄러지는 동안의 이동 속도 배율.
var slow_multiplier: float = 0.7

var _max_count: int = 0
var _max_hp: float = 0.0
## 부서지는 중인 판 조각: [a, b, 남은 시간].
var _broken: Array[Array] = []
var _length: float = 48.0
var _angle_degrees: float = 0.0
var _ghost_center: Vector2 = Vector2.ZERO
var _ghost_visible: bool = false
## 놓인 판을 다시 집어 들고 옮기는 중인지.
var _holding: bool = false


func setup(max_count: int, length: float, plank_thickness: float, slow: float, plank_max_hp: float) -> void:
	_max_count = max_count
	_length = length
	thickness = plank_thickness
	slow_multiplier = slow
	_max_hp = plank_max_hp


## 판에 피해를 준다. 내구도가 0이 되면 판이 부서져 사라진다 (웨이브 중에는 다시 놓을 수 없다).
func damage_plank(plank: Plank, damage: float) -> void:
	if not planks.has(plank):
		return
	plank.hp -= damage
	plank.flash_left = HIT_FLASH_TIME
	if plank.hp <= 0.0:
		planks.erase(plank)
		_broken.append([plank.a, plank.b, BREAK_TIME])
		plank_broken.emit()
	queue_redraw()


func _process(delta: float) -> void:
	var dirty: bool = false
	for plank: Plank in planks:
		if plank.flash_left > 0.0:
			plank.flash_left -= delta
			dirty = true
	for piece: Array in _broken:
		piece[2] = float(piece[2]) - delta
		dirty = true
	_broken = _broken.filter(func(piece: Array) -> bool: return float(piece[2]) > 0.0)
	if dirty:
		queue_redraw()


func get_remaining() -> int:
	return _max_count - planks.size()


## 다음에 놓을 판의 각도를 돌린다. steps가 양수면 시계 방향.
func rotate_ghost(steps: int) -> void:
	_angle_degrees = fposmod(_angle_degrees + steps * ROTATE_STEP_DEGREES, 180.0)
	queue_redraw()


## 판을 들고 있으면 누른 곳에 놓는다. 들고 있지 않을 때 놓인 판을 누르면
## 그 판을 다시 집어 들고(각도도 그대로 가져온다), 빈 곳을 누르면 새 판을 놓는다.
func click_at(point: Vector2) -> void:
	if not _holding:
		var hit: Plank = _find_plank_near(point, thickness * 0.5 + PICK_MARGIN)
		if hit != null:
			planks.erase(hit)
			_angle_degrees = fposmod(rad_to_deg((hit.b - hit.a).angle()), 180.0)
			_holding = true
			_refresh()
			return
	var plank: Plank = _make_plank(point)
	if _can_place(plank):
		planks.append(plank)
		_holding = false
		_refresh()


## 집어 든 판이 있는지. 웨이브를 시작하면 들고 있던 판은 쓰지 않은 것으로 돌아간다.
func is_holding() -> bool:
	return _holding


func drop_held() -> void:
	_holding = false
	_refresh()


## 마우스 위치에 놓일 판을 미리 보여 준다.
func show_ghost(point: Vector2) -> void:
	_ghost_center = point.round()
	_ghost_visible = true
	queue_redraw()


func hide_ghost() -> void:
	_ghost_visible = false
	queue_redraw()


## 반지름 radius인 몸의 가운데가 center일 때 부딪히는 판. 없으면 null.
func find_blocking(center: Vector2, radius: float) -> Plank:
	return _find_plank_near(center, radius + thickness * 0.5)


## 판에 파고든 몸을 판 바깥으로 밀어낸 위치.
func push_out(center: Vector2, radius: float) -> Vector2:
	var result: Vector2 = center
	var min_distance: float = radius + thickness * 0.5
	for plank: Plank in planks:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(result, plank.a, plank.b)
		var offset: Vector2 = result - closest
		if offset.length() >= min_distance:
			continue
		if offset.length_squared() < 0.0001:
			offset = (plank.b - plank.a).orthogonal()
		result = closest + offset.normalized() * min_distance
	return result


func _refresh() -> void:
	changed.emit()
	queue_redraw()


func _find_plank_near(point: Vector2, distance: float) -> Plank:
	for plank: Plank in planks:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, plank.a, plank.b)
		if point.distance_to(closest) < distance:
			return plank
	return null


func _make_plank(center: Vector2) -> Plank:
	var half: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(_angle_degrees)) * _length * 0.5
	return Plank.new(center - half, center + half, _max_hp)


## 들판 안이어야 하고(성벽 바로 앞 한 줄은 비워 둔다), 화면 좌우 끝과는 몬스터가
## 지나갈 틈(타일 1칸)을 남겨야 하며, 다른 판과 겹치지 않고, 개수가 남아 있어야 한다.
func _can_place(plank: Plank) -> bool:
	if get_remaining() <= 0:
		return false
	var pad: float = thickness * 0.5
	var side_gap: float = Battlefield.TILE + pad
	for point: Vector2 in [plank.a, plank.b]:
		if point.x < side_gap or point.x > Battlefield.SCREEN_WIDTH - side_gap:
			return false
		if point.y < Battlefield.FIELD_TOP + pad:
			return false
		if point.y > Battlefield.WALL_TOP - Battlefield.TILE - pad:
			return false
	for other: Plank in planks:
		if _distance_between(plank, other) < thickness:
			return false
	return true


func _distance_between(p: Plank, q: Plank) -> float:
	if Geometry2D.segment_intersects_segment(p.a, p.b, q.a, q.b) != null:
		return 0.0
	var points: PackedVector2Array = Geometry2D.get_closest_points_between_segments(p.a, p.b, q.a, q.b)
	return points[0].distance_to(points[1])


func _draw() -> void:
	var hovered: Plank = null
	if _ghost_visible and not _holding:
		hovered = _find_plank_near(_ghost_center, thickness * 0.5 + PICK_MARGIN)
	for plank: Plank in planks:
		_draw_palisade(plank, plank == hovered or plank.flash_left > 0.0)
		if _max_hp > 0.0 and plank.hp < _max_hp:
			# 깎인 판: 가운데 아래에 내구도 막대를 보인다 (위쪽은 때리는 보스에 가려진다).
			var ratio: float = clampf(plank.hp / _max_hp, 0.0, 1.0)
			var mid: Vector2 = ((plank.a + plank.b) * 0.5).round()
			var bar: Rect2 = Rect2(mid.x - 10.0, mid.y + thickness, 20.0, 2.0)
			draw_rect(bar, COLOR_HP_BACK)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), COLOR_HP)
	# 부서진 판: 두 조각으로 갈라져 흩어지며 사라진다.
	for piece: Array in _broken:
		var t: float = 1.0 - float(piece[2]) / BREAK_TIME
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		var mid: Vector2 = (a + b) * 0.5
		var spread: Vector2 = (b - a).normalized() * 6.0 * t + Vector2(0.0, 4.0 * t)
		var color: Color = Color(WOOD[2], 1.0 - t)
		_draw_plank_shape(a - spread * Vector2(1, -1), mid - spread * Vector2(0.3, -1), thickness - 2.0, color)
		_draw_plank_shape(mid + spread * Vector2(0.3, 1), b + spread, thickness - 2.0, color)
	# 판을 모두 놓았으면(들고 있는 판도 없으면) 미리보기를 보이지 않는다.
	if _ghost_visible and hovered == null and get_remaining() > 0:
		var ghost: Plank = _make_plank(_ghost_center)
		var color: Color = COLOR_GHOST_OK if _can_place(ghost) else COLOR_GHOST_BLOCKED
		_draw_plank_shape(ghost.a, ghost.b, thickness, color)


## [임시] 나무 말뚝 방책 (사용자 요청 "실제 전장", docs/art/defense_battlefield.md 4-2의 9번): 도트 작업 세션의 방책 그림이 오기 전까지
## 판 선을 따라 끝을 깎은 말뚝을 세우고 가로대로 묶어 그린다 (나무 경사 #2a1d15 #43301f #5e452c #7a5c3b). 판정(판 선과 두께)은 그대로다.
## 깎인 판은 말뚝 몇 개가 부러져 짧아진다. hot: 놓을 판을 고르거나 맞았을 때 밝게.
const STAKE_STEP: float = 4.0
const STAKE_HEIGHT: float = 12.0
const WOOD: Array[Color] = [Color("2a1d15"), Color("43301f"), Color("5e452c"), Color("7a5c3b")]


func _draw_palisade(plank: Plank, hot: bool) -> void:
	var length: float = plank.a.distance_to(plank.b)
	var dir: Vector2 = (plank.b - plank.a) / maxf(length, 0.001)
	var bright: float = 0.35 if hot else 0.0
	# 바닥 그림자 (빛이 왼쪽 위에서 오므로 오른쪽 아래로).
	var side: Vector2 = dir.orthogonal() * 1.5
	var off: Vector2 = Vector2(2, 1)
	draw_colored_polygon(PackedVector2Array([plank.a + side + off, plank.b + side + off, plank.b - side + off, plank.a - side + off]),
			BattleFx.SHADOW_COLOR)
	var ratio: float = clampf(plank.hp / _max_hp, 0.0, 1.0) if _max_hp > 0.0 else 1.0
	var count: int = maxi(int(length / STAKE_STEP), 1)
	var start: float = (length - (count - 1) * STAKE_STEP) * 0.5
	# 뒤(위) 가로대.
	draw_line((plank.a + Vector2(0, -8)).round(), (plank.b + Vector2(0, -8)).round(), WOOD[1].lightened(bright), 1.0)
	for k: int in count:
		var base: Vector2 = (plank.a + dir * (start + k * STAKE_STEP)).round()
		var height: float = STAKE_HEIGHT - float((k * 7) % 3)
		# 깎인 정도만큼 말뚝이 부러져 짧아진다 (자리마다 정해진 순서로).
		if float((k * 5 + 3) % 10) / 10.0 >= ratio:
			height = 3.0
		var top: float = base.y - height
		draw_rect(Rect2(base.x - 1, top + 1, 3, height), WOOD[0].lightened(bright))
		draw_rect(Rect2(base.x - 1, top + 1, 1, height - 1), WOOD[3].lightened(bright))
		draw_rect(Rect2(base.x, top + 1, 1, height - 1), WOOD[2].lightened(bright))
		if height > 4.0:
			draw_rect(Rect2(base.x, top, 1, 1), WOOD[2].lightened(bright))
	# 앞 가로대.
	draw_line((plank.a + Vector2(0, -3)).round(), (plank.b + Vector2(0, -3)).round(), WOOD[1].lightened(bright), 1.0)


func _draw_plank_shape(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var side: Vector2 = (b - a).normalized().orthogonal() * width * 0.5
	draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), color)
