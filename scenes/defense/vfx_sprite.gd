class_name VfxSprite
extends Sprite2D
## 스킬 이펙트 그림 하나를 한 번 보여 주고 사라진다 (SkillVfx).

var vfx: SkillVfx
## 따라갈 곳 (영웅의 발밑 등). 비어 있으면 처음 놓은 자리에 있다.
var follow: Callable
## 날아가는 그림: 초당 이만큼 움직인다.
var velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _end: float = 0.0
## 시작 전에 기다리는 시간 (나란히 놓은 그림을 조금씩 늦게 시작한다).
var _delay: float = 0.0


func setup(data: SkillVfx, point: Vector2, size: float, angle: float = 0.0, delay: float = 0.0) -> void:
	vfx = data
	texture = data.texture
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hframes = data.columns
	vframes = ceili(float(data.frames) / float(data.columns))
	# 칸 가운데가 아니라 pivot이 조준한 곳에 오게 한다.
	offset = Vector2(data.frame_size) * 0.5 - data.pivot
	position = point
	rotation = angle
	scale = Vector2.ONE * size
	_time = data.start_time
	_end = data.get_end_time()
	_delay = delay
	visible = delay <= 0.0
	_show_frame()


## 끝나는 시각을 바꾼다 (날아가는 그림은 다 날아가면 끝난다).
func set_end_time(sec: float) -> void:
	_end = _time + sec


func _process(delta: float) -> void:
	if _delay > 0.0:
		_delay -= delta
		if _delay > 0.0:
			return
		visible = true
	_time += delta
	if _time >= _end:
		queue_free()
		return
	if follow.is_valid():
		position = follow.call()
	position += velocity * delta
	_show_frame()


func _show_frame() -> void:
	var index: int = int(_time * vfx.fps)
	frame = posmod(index, vfx.frames) if vfx.loop else clampi(index, 0, vfx.frames - 1)
	var left: float = _end - _time
	modulate.a = clampf(left / vfx.fade_time, 0.0, 1.0) if vfx.fade_time > 0.0 else 1.0
