class_name BattleGrade
## 디펜스 게임 화면 색 보정 (docs/art/defense_battlefield.md 4-2의 3번).
## 전장(Battlefield)이 처음 들어올 때 자기를 담은 SubViewportContainer에 셰이더를 건다. UI는 그 밖에 있어 안 받는다.
## 켜고 끄기: F9 키, 또는 실행할 때 `-- --grade=off`.

const SHADER: Shader = preload("res://scenes/defense/battle_grade.gdshader")

static var enabled: bool = not OS.get_cmdline_user_args().has("--grade=off")


static func attach(node: Node) -> void:
	var container: SubViewportContainer = _container_of(node)
	if container == null:
		return
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	container.material = material if enabled else null
	container.set_meta(&"battle_grade", material)


static func toggle(node: Node) -> void:
	enabled = not enabled
	var container: SubViewportContainer = _container_of(node)
	if container != null and container.has_meta(&"battle_grade"):
		container.material = container.get_meta(&"battle_grade") if enabled else null


static func _container_of(node: Node) -> SubViewportContainer:
	var viewport: Viewport = node.get_viewport()
	if viewport == null:
		return null
	return viewport.get_parent() as SubViewportContainer
