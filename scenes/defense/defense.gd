extends Control
## 디펜스 한 판의 진행: 몬스터를 내보내고 성벽 내구도를 관리한다.

@export var config: DefenseConfig

var _wall_hp: int = 0
var _spawn_timer: float = 0.0

@onready var _battlefield: Battlefield = $GameView/GameViewport/Battlefield
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_wall_hp = config.wall_max_hp
	_hud.set_wall_hp(_wall_hp, config.wall_max_hp)


func _process(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer >= config.spawn_interval:
		_spawn_timer -= config.spawn_interval
		_spawn_monster()


func _spawn_monster() -> void:
	var data: MonsterData = config.monster
	var monster: Monster = Monster.new()
	monster.setup(data, config.speed_table.get_speed(data.speed_tier), Battlefield.WALL_TOP)
	# 전장 가로 전체에 퍼져서, 숲 맨 위에서 나온다.
	@warning_ignore("integer_division")
	var half: int = data.size / 2
	monster.position = Vector2(
		randi_range(half, Battlefield.SCREEN_WIDTH - half),
		Battlefield.FOREST_TOP + data.size
	)
	monster.attacked.connect(_on_monster_attacked)
	_battlefield.add_child(monster)


func _on_monster_attacked(damage: int) -> void:
	_wall_hp = maxi(_wall_hp - damage, 0)
	_hud.set_wall_hp(_wall_hp, config.wall_max_hp)
