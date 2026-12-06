class_name HeroSprite
## 영웅 스프라이트(HeroData.sprite_frames)를 그리는 도우미. 디펜스, 탐색 전투, 탐색 맵이 함께 쓴다.
## 애니메이션 이름은 "동작_방향"이다 (예: idle_back, walk_left). 방향은 front, left, right, back.
## 한 칸은 64x48이고, 발 위치는 칸 안의 ORIGIN이다 (tools/chris_sprite 참고).

const ORIGIN: Vector2 = Vector2(32, 41)
const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const ATTACK: StringName = &"attack"
const SKILL: StringName = &"skill"
const HURT: StringName = &"hurt"
const DEATH: StringName = &"death"
const CLIMB: StringName = &"climb"
## 방향이 없는 동작(쓰러짐은 옆, 오르기는 뒤만 있다)일 때 대신 찾아볼 방향 순서.
const FALLBACK_DIRS: Array[String] = ["right", "back", "front", "left"]


## 바라보는 방향(화면 기준 벡터)을 방향 이름으로. 가로가 더 크면 왼쪽·오른쪽.
static func dir_name(facing: Vector2) -> String:
	if absf(facing.x) >= absf(facing.y) and not is_zero_approx(facing.x):
		return "right" if facing.x > 0.0 else "left"
	return "back" if facing.y < 0.0 else "front"


## 그 동작·방향에 맞는 애니메이션 이름. 그 방향이 없으면 다른 방향을, 동작이 없으면 서 있기를 쓴다.
static func anim_name(frames: SpriteFrames, action: StringName, dir: String) -> StringName:
	var want: StringName = StringName("%s_%s" % [action, dir])
	if frames.has_animation(want):
		return want
	for other: String in FALLBACK_DIRS:
		var name: StringName = StringName("%s_%s" % [action, other])
		if frames.has_animation(name):
			return name
	if action != IDLE:
		return anim_name(frames, IDLE, dir)
	return &""


## 한 번만 하는 동작(공격, 스킬 등)이 time초 뒤에 끝났는지. 되풀이하는 동작은 끝나지 않는다.
static func is_finished(frames: SpriteFrames, action: StringName, dir: String, time: float) -> bool:
	var anim: StringName = anim_name(frames, action, dir)
	if anim == &"" or frames.get_animation_loop(anim):
		return false
	return time >= frames.get_frame_count(anim) / maxf(frames.get_animation_speed(anim), 0.01)


## canvas에 영웅 한 칸을 그린다. feet: 발 위치, pixel_scale: 그림 1픽셀이 화면 몇 픽셀인지.
## time: 그 동작을 시작하고 지난 시간(초). 한 번만 하는 동작은 끝나면 마지막 칸에 멈춘다.
static func draw(canvas: CanvasItem, frames: SpriteFrames, action: StringName, dir: String, time: float,
		feet: Vector2, pixel_scale: float, modulate: Color = Color.WHITE) -> void:
	var anim: StringName = anim_name(frames, action, dir)
	if anim == &"":
		return
	var count: int = frames.get_frame_count(anim)
	var index: int = int(floorf(time * frames.get_animation_speed(anim)))
	index = posmod(index, count) if frames.get_animation_loop(anim) else mini(index, count - 1)
	var texture: Texture2D = frames.get_frame_texture(anim, index)
	if texture == null:
		return
	var size: Vector2 = texture.get_size() * pixel_scale
	canvas.draw_texture_rect(texture, Rect2((feet - ORIGIN * pixel_scale).round(), size), false, modulate)


## 원거리 기본 공격이 나가는 곳 (HeroData.attack_points). 그 방향 값이 없으면 fallback.
## feet: 발 위치, pixel_scale: 그림 1픽셀이 화면 몇 픽셀인지 (draw와 같다).
static func attack_point(data: HeroData, dir: String, feet: Vector2, pixel_scale: float, fallback: Vector2) -> Vector2:
	if data == null or not data.attack_points.has(dir):
		return fallback
	return feet + (data.attack_points[dir] as Vector2) * pixel_scale


## 얼굴 자리(panel)에 얼굴 그림을 넣는다. 그림이 있으면 글자(label)를 숨기고, 없으면 글자를 보인다.
## 얼굴 그림은 panel 크기에 들어가는 가장 큰 정수 배로 키워(픽셀이 고르게) 가운데에 둔다.
static func set_portrait(panel: Control, label: Label, texture: Texture2D) -> void:
	var face: TextureRect = panel.get_node_or_null("Face") as TextureRect
	if face == null:
		face = TextureRect.new()
		face.name = "Face"
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(face)
	face.texture = texture
	face.visible = texture != null
	label.visible = texture == null
	if texture != null:
		var inner: Vector2 = panel.custom_minimum_size
		var zoom: float = maxf(floorf(minf(inner.x / texture.get_width(), inner.y / texture.get_height())), 1.0)
		var size: Vector2 = texture.get_size() * zoom
		face.set_anchors_preset(Control.PRESET_CENTER)
		face.offset_left = -size.x * 0.5
		face.offset_top = -size.y * 0.5
		face.offset_right = size.x * 0.5
		face.offset_bottom = size.y * 0.5
