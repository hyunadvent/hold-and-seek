class_name BattleShadows
extends Node2D
## 탐색 전투의 그림자 층 (몬스터와 영웅). 몬스터 층과 영웅 층보다 먼저 그려서
## 서로 겹쳐도 그림자가 다른 몬스터·영웅 몸 위에 올라오지 않는다.
## 그림 안의 그림자만 남기는 셰이더(battle_shadow.gdshader, shadow_only)로 한 색으로 그리고,
## 부모 CanvasGroup(Shadows)이 통째로 옅게 그린다 (영웅 그림 속 그림자와 같은 불투명도, 겹쳐도 더 진해지지 않는다).

const SHADER: Shader = preload("res://scenes/battle/battle_shadow.gdshader")

## 그림자를 그릴 몬스터들 (battle.gd의 monsters 배열을 함께 쓴다).
var monsters: Array[Monster] = []
## 그림자를 그릴 영웅들.
var squad: BattleSquad


func _ready() -> void:
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"shadow_only", true)
	material = shader_material


## 몸만 그리는 재료 (몬스터·영웅이 쓴다).
static func body_material() -> ShaderMaterial:
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = SHADER
	return shader_material


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for monster: Monster in monsters:
		if is_instance_valid(monster) and monster is BattleMonster:
			(monster as BattleMonster).draw_shadow(self)
	if squad != null:
		squad.draw_shadows(self)
