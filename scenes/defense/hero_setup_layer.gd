class_name HeroSetupLayer
extends Node2D
## 영웅 배치 단계 (디펜스 시작 전): 사다리로 올라온 일행이 성벽 왼쪽 끝에 서 있고,
## 성벽 위 빈 자리(5칸)가 반짝인다. 자리를 고르고 영웅을 고르면 그 영웅이 자리로 걸어간다.
## 일행이 모두 자리에 서거나 자리가 모두 차면 끝난다.

## 배치가 끝났다 (모두 자리에 도착했다).
signal all_placed

const COLOR_SLOT: Color = Color(1.0, 0.85, 0.35)
const COLOR_HEAD: Color = Color("e0c9a6")
## 자리 표시 크기 (영웅 몸 둘레).
const SLOT_HALF_WIDTH: float = 13.0
const SLOT_HEIGHT: float = 38.0
## 사다리로 올라온 영웅이 기다리는 곳: 왼쪽 사다리 옆부터 이 간격으로 선다.
const WAIT_START_X: float = 30.0
const WAIT_SPACING: float = 24.0
## 배치한 자리로 걸어가는 속도 배율 (영웅 규칙의 뛰는 속도 기준. 임시로 2배).
const WALK_SPEED_MULTIPLIER: float = 2.0

var _heroes: Array[HeroData] = []
## 영웅마다 발 위치와 고른 자리 (-1이면 아직 기다리는 중).
var _feet: Array[Vector2] = []
var _slot_of: Array[int] = []
## 영웅마다 바라보는 방향과 걷는지 (스프라이트 그림). 서 있으면 성벽 밖(뒤)을 본다.
var _dir: Array[String] = []
var _walking: Array[bool] = []
var _run_speed: float = 100.0
## 지금 고른 자리 (영웅 목록이 떠 있는 자리). 없으면 -1.
var selected_slot: int = -1
var _time: float = 0.0
## 배치가 끝났는지. setup을 부르기 전(배치를 하지 않는 디펜스)에는 끝난 것으로 두어 아무 일도 하지 않는다.
var _finished: bool = true


## heroes: 배치할 일행. garrison: 이미 성벽 위 자리에 서 있는 영웅들, garrison_slots: 그 자리(0~4).
## start_xs: 일행이 서 있는 곳 (배치 변경: 지금 자리). 비어 있으면 사다리 옆에서 기다린다.
func setup(heroes: Array[HeroData], run_speed: float,
		garrison: Array[HeroData] = [], garrison_slots: Array[int] = [], start_xs: Array[float] = []) -> void:
	_heroes = heroes.duplicate()
	_run_speed = run_speed * WALK_SPEED_MULTIPLIER
	_feet.clear()
	_slot_of.clear()
	_dir.clear()
	_walking.clear()
	selected_slot = -1
	for k: int in heroes.size():
		var x: float = start_xs[k] if k < start_xs.size() else WAIT_START_X + WAIT_SPACING * k
		_feet.append(Vector2(x, Battlefield.WALL_FEET_Y))
		_slot_of.append(-1)
		_dir.append("back")
		_walking.append(false)
	for g: int in mini(garrison.size(), garrison_slots.size()):
		_heroes.append(garrison[g])
		_feet.append(Vector2(Battlefield.slot_x(garrison_slots[g]), Battlefield.WALL_FEET_Y))
		_slot_of.append(garrison_slots[g])
		_dir.append("back")
		_walking.append(false)
	_finished = false
	queue_redraw()


## 이 점에 있는 성벽 위 자리 (0~4). 없으면 -1.
func slot_at_point(point: Vector2) -> int:
	for slot: int in Battlefield.SLOT_COUNT:
		if _slot_rect(slot).grow(3.0).has_point(point):
			return slot
	return -1


## 이 자리에 이미 영웅이 정해졌는지.
func is_slot_taken(slot: int) -> bool:
	return _slot_of.has(slot)


## 아직 자리가 정해지지 않은 영웅들 (일행 순서).
func get_unplaced() -> Array[int]:
	var list: Array[int] = []
	for k: int in _heroes.size():
		if _slot_of[k] < 0:
			list.append(k)
	return list


## k번째 영웅을 자리로 보낸다. 영웅은 그 자리까지 성벽 위를 걸어간다.
func assign(hero: int, slot: int) -> void:
	if hero < 0 or hero >= _heroes.size() or is_slot_taken(slot):
		return
	_slot_of[hero] = slot
	selected_slot = -1
	queue_redraw()


## 자리가 정해진 영웅들을 자리 왼쪽부터 늘어놓은 순서와 그 자리의 가로 중심.
## 자리가 없는 영웅은 빠진다 (자리가 모두 찬 경우).
func get_result() -> Dictionary:
	var pairs: Array = []
	for k: int in _heroes.size():
		if _slot_of[k] >= 0:
			pairs.append([_slot_of[k], k])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var heroes: Array[HeroData] = []
	var xs: Array[float] = []
	for pair: Array in pairs:
		heroes.append(_heroes[int(pair[1])])
		xs.append(Battlefield.slot_x(int(pair[0])))
	return {"heroes": heroes, "xs": xs}


func _process(delta: float) -> void:
	_time += delta
	var all_arrived: bool = true
	for k: int in _heroes.size():
		if _slot_of[k] < 0:
			continue
		var goal: Vector2 = Vector2(Battlefield.slot_x(_slot_of[k]), Battlefield.WALL_FEET_Y)
		var before: Vector2 = _feet[k]
		_feet[k] = _feet[k].move_toward(goal, _run_speed * delta)
		_walking[k] = not _feet[k].is_equal_approx(before)
		_dir[k] = HeroSprite.dir_name(_feet[k] - before) if _walking[k] else "back"
		if not _feet[k].is_equal_approx(goal):
			all_arrived = false
	var placed: int = _heroes.size() - _slot_of.count(-1)
	var placed_all: bool = get_unplaced().is_empty() or placed >= Battlefield.SLOT_COUNT
	if not _finished and placed_all and all_arrived:
		_finished = true
		all_placed.emit()
	queue_redraw()


func _slot_rect(slot: int) -> Rect2:
	var x: float = Battlefield.slot_x(slot)
	return Rect2(x - SLOT_HALF_WIDTH, Battlefield.WALL_FEET_Y - SLOT_HEIGHT + 2.0, SLOT_HALF_WIDTH * 2.0, SLOT_HEIGHT)


func _draw() -> void:
	if _finished:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * TAU * 1.6)
	for slot: int in Battlefield.SLOT_COUNT:
		if is_slot_taken(slot):
			continue
		var rect: Rect2 = _slot_rect(slot)
		var strength: float = 1.0 if slot == selected_slot else pulse
		draw_rect(rect, Color(COLOR_SLOT, 0.10 + 0.20 * strength))
		draw_rect(rect, Color(COLOR_SLOT, 0.45 + 0.55 * strength), false, 1.0)
	for k: int in _heroes.size():
		var feet: Vector2 = _feet[k].round()
		var frames: SpriteFrames = _heroes[k].sprite_frames
		if frames != null:
			# 디펜스 영웅과 같은 그림과 크기: 걸어가면 걷는 방향, 서 있으면 뒤(성벽 밖)를 본다.
			var action: StringName = HeroSprite.WALK if _walking[k] else HeroSprite.IDLE
			HeroSprite.draw(self, frames, action, _dir[k], _time, feet, Battlefield.HERO_SPRITE_SCALE)
			continue
		# 그림이 없는 영웅: 머리 12x12 + 몸 20x20, 영웅 색 옷.
		draw_rect(Rect2(feet + Vector2(-6.0, -32.0), Vector2(12.0, 12.0)), COLOR_HEAD)
		draw_rect(Rect2(feet + Vector2(-10.0, -20.0), Vector2(20.0, 20.0)), _heroes[k].color)


## 배치를 끝내지 않고 멈춘다 (배치 변경 취소). 배치가 끝났다고 알리지 않는다.
func stop() -> void:
	_finished = true
	selected_slot = -1
	queue_redraw()
