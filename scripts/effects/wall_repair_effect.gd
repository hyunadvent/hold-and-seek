class_name WallRepairEffect
extends SkillEffect
## 성채 수리: 성벽 내구도를 amount만큼 되살린다 (최대 내구도를 넘지 않는다).
## 디펜스에서만 된다 (SkillContext.field의 repair_wall). 쓸 때 화면이 따뜻한 빛으로 한 번 번쩍인다.

@export var amount: int = 300
@export var flash_color: Color = Color(1.0, 0.85, 0.45, 0.35)


func apply(context: SkillContext) -> void:
	if context.field == null or not context.field.has_method("repair_wall"):
		return
	context.field.repair_wall(amount)
	if flash_color.a > 0.0:
		context.fx.add_screen_flash(flash_color)
