class_name BattleMonsterShadows
extends Node2D
## 탐색 전투 몬스터들의 그림자 층. 몬스터 층(Monsters)보다 먼저 그려서
## 몬스터끼리 겹쳐도 그림자가 다른 몬스터 몸 위에 올라오지 않는다.
## 그림 안의 그림자만 남기는 셰이더(monster_shadow.gdshader, shadow_only)를 쓴다.

const SHADER: Shader = preload("res://scenes/battle/monster_shadow.gdshader")

## 그림자를 그릴 몬스터들 (battle.gd의 monsters 배열을 함께 쓴다).
var monsters: Array[Monster] = []


func _ready() -> void:
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter(&"shadow_only", true)
	material = shader_material


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for monster: Monster in monsters:
		if is_instance_valid(monster) and monster is BattleMonster:
			(monster as BattleMonster).draw_shadow(self)
