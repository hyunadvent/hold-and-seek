class_name PushBackEffect
extends SkillEffect
## 몬스터 되돌리기: 전장의 몬스터를 모두 처음 나오는 자리(숲 맨 위)로 보낸다. 가로 위치는 그대로다.
## 디펜스에서만 된다 (SkillContext.field의 push_monsters_back). 쓸 때 화면이 차가운 빛으로 한 번 번쩍인다.

@export var flash_color: Color = Color(0.55, 0.75, 1.0, 0.45)


func apply(context: SkillContext) -> void:
	if context.field == null or not context.field.has_method("push_monsters_back"):
		return
	context.field.push_monsters_back()
	if flash_color.a > 0.0:
		context.fx.add_screen_flash(flash_color)
