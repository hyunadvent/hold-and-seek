class_name SkillCaster
extends Node2D
## 영웅 스킬의 쿨타임과 사용을 맡는다.
## 자동이면 쿨타임마다 알아서 쓰고, 수동이면 스킬바 버튼을 누른 뒤 전장을 눌러 위치를 정한다.

## 자동/수동이 바뀌거나 조준을 시작·취소할 때 보낸다.
signal state_changed

const AIM_COLOR: Color = Color(1.0, 0.95, 0.6, 0.9)
const AIM_FILL: Color = Color(1.0, 0.95, 0.6, 0.18)
const BLAST_COLOR: Color = Color(1.0, 0.75, 0.3, 1.0)
## 스킬이 터지는 연출 시간(초).
const BLAST_TIME: float = 0.35


## 스킬바 한 칸 (영웅 하나의 스킬 하나).
class Slot:
	var hero_index: int
	var skill_index: int
	var skill: SkillData
	var cooldown_left: float = 0.0

	func _init(hero: int, index: int, data: SkillData) -> void:
		hero_index = hero
		skill_index = index
		skill = data


var auto_mode: bool = true
## 전투 중일 때만 쿨타임이 돌고 스킬을 쓸 수 있다.
var active: bool = false

var _slots: Array[Slot] = []
var _monsters: Array[Monster] = []
var _aiming: Slot = null
var _aim_point: Vector2 = Vector2.ZERO
## 터지는 연출: [위치, 반지름, 남은 시간]
var _blasts: Array[Array] = []


func setup(heroes: Array[HeroData], monsters: Array[Monster]) -> void:
	_monsters = monsters
	for hero_index: int in heroes.size():
		var hero: HeroData = heroes[hero_index]
		for skill_index: int in hero.skills.size():
			var skill: SkillData = hero.skills[skill_index]
			if skill != null:
				_slots.append(Slot.new(hero_index, skill_index, skill))


func get_slot(hero_index: int, skill_index: int) -> Slot:
	for slot: Slot in _slots:
		if slot.hero_index == hero_index and slot.skill_index == skill_index:
			return slot
	return null


func is_aiming_slot(slot: Slot) -> bool:
	return _aiming == slot


func is_aiming() -> bool:
	return _aiming != null


func set_auto_mode(value: bool) -> void:
	auto_mode = value
	_aiming = null
	queue_redraw()
	state_changed.emit()


## 수동일 때 스킬바 버튼을 누르면 조준을 시작한다. 같은 버튼을 다시 누르면 취소한다.
func request_aim(hero_index: int, skill_index: int) -> void:
	if auto_mode or not active:
		return
	var slot: Slot = get_slot(hero_index, skill_index)
	if slot == null or slot.cooldown_left > 0.0:
		return
	_aiming = null if _aiming == slot else slot
	queue_redraw()
	state_changed.emit()


func update_aim(point: Vector2) -> void:
	_aim_point = point
	queue_redraw()


func confirm_aim(point: Vector2) -> void:
	if _aiming == null:
		return
	var slot: Slot = _aiming
	_aiming = null
	_cast(slot, point)
	state_changed.emit()


func cancel_aim() -> void:
	if _aiming == null:
		return
	_aiming = null
	queue_redraw()
	state_changed.emit()


func _process(delta: float) -> void:
	_update_blasts(delta)
	if not active:
		return
	for slot: Slot in _slots:
		slot.cooldown_left = maxf(slot.cooldown_left - delta, 0.0)
		if auto_mode and slot.cooldown_left <= 0.0:
			var target: Monster = _find_auto_target()
			if target != null:
				_cast(slot, target.get_center())


## 자동 조준 (임시): 성벽에 가장 가까운 몬스터를 노린다.
func _find_auto_target() -> Monster:
	var best: Monster = null
	for monster: Monster in _monsters:
		if best == null or monster.position.y > best.position.y:
			best = monster
	return best


func _cast(slot: Slot, point: Vector2) -> void:
	slot.cooldown_left = slot.skill.cooldown
	slot.skill.cast(point, _monsters)
	_blasts.append([point, slot.skill.get_aim_radius(), BLAST_TIME])
	queue_redraw()


func _update_blasts(delta: float) -> void:
	if _blasts.is_empty():
		return
	for blast: Array in _blasts:
		blast[2] -= delta
	_blasts = _blasts.filter(func(blast: Array) -> bool: return blast[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	for blast: Array in _blasts:
		var point: Vector2 = blast[0]
		var radius: float = blast[1]
		var t: float = 1.0 - float(blast[2]) / BLAST_TIME
		var color: Color = BLAST_COLOR
		color.a = 1.0 - t
		draw_circle(point, radius * (0.6 + 0.4 * t), Color(color, color.a * 0.35))
		draw_arc(point, radius, 0.0, TAU, 32, color, 1.0)
	if _aiming != null:
		var radius: float = _aiming.skill.get_aim_radius()
		draw_circle(_aim_point.round(), radius, AIM_FILL)
		draw_arc(_aim_point.round(), radius, 0.0, TAU, 32, AIM_COLOR, 1.0)
