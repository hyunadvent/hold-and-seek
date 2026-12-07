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


## 성채마다 다른 색 보정 (사용자 요청: 두 성채의 성격을 가른다). [임시] 값. 쓰지 않은 값은 셰이더 기본값이다.
## 낡은 성채(튜토리얼 성채): 조금 차갑고 바랜 쪽. 최후의 성채: 더 단단하고(대비) 따뜻한 쪽.
const LOOK_RUINED: Dictionary = {
	"saturation": 0.68, "contrast": 1.03, "brightness": 0.95,
	"shadow_tint": Color(0.13, 0.16, 0.24), "highlight_tint": Color(0.9, 0.94, 1.0), "highlight_amount": 0.07,
	"vignette": 0.5,
}
const LOOK_KEPT: Dictionary = {
	"saturation": 0.86, "contrast": 1.12, "brightness": 0.98,
	"shadow_tint": Color(0.18, 0.12, 0.22), "highlight_tint": Color(1.0, 0.83, 0.6), "highlight_amount": 0.15,
	"vignette": 0.4,
}


static func set_fortress(node: Node, ruined: bool) -> void:
	var container: SubViewportContainer = _container_of(node) if node.is_inside_tree() else null
	if container == null or not container.has_meta(&"battle_grade"):
		return
	var material: ShaderMaterial = container.get_meta(&"battle_grade")
	var look: Dictionary = LOOK_RUINED if ruined else LOOK_KEPT
	for key: String in look:
		material.set_shader_parameter(key, look[key])
