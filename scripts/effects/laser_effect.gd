class_name LaserEffect
extends SkillEffect
## 레이저 (보스 스킬): 살아 있는 영웅 중 서로 다른 영웅 target_count명을 무작위로 고르고 (한 영웅이 두 번 맞지 않는다),
## warning_time초 동안 경고선을 보인 뒤 그 영웅들에게 피해를 준다. 사다리를 오르내리는 영웅은 맞지 않는다.

@export var target_count: int = 0
@export var damage: float = 0.0
## 경고선이 보이는 시간(초). 이 시간이 지나면 맞는다.
@export var warning_time: float = 0.0


func apply(context: SkillContext) -> void:
	var targets: Array[int] = []
	for i: int in context.squad.count():
		if context.squad.is_alive(i) and not context.squad.is_climbing(i):
			targets.append(i)
	targets.shuffle()
	targets = targets.slice(0, target_count)
	for hero_index: int in targets:
		var laser: BossLaser = BossLaser.new()
		laser.setup(context.caster_node, hero_index, damage * context.damage_multiplier, warning_time, context.squad)
		context.layer.add_child(laser)
