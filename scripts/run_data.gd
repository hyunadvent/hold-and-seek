class_name RunData
extends Resource
## 회차마다 초기화되는 데이터. 새 회차를 시작하면 새로 만든다.
## (나중에 들어갈 것: 아이템과 장비, 남은 근원)

## 지금 몇 번째 판인지. 한 판 = 디펜스 1회 + 탐색 1회. 디펜스를 시작할 때 1 오른다.
## 0이면 첫 디펜스 전(튜토리얼 탐색)이다.
@export var round: int = 0
## 이번 탐색에서 남은 안개 걷기 횟수 (직전 디펜스 점수로 정해진다).
## 새 칸이 밝혀지는 이동 한 번에 1회 쓴다. 이미 밝혀진 곳 안에서는 횟수를 쓰지 않고 계속 돌아다닌다.
@export var fog_clears: int = 0
## 탐색 맵에서 주인공 일행이 있는 칸.
@export var explore_cell: Vector2i = Vector2i.ZERO
## 일행(보유 영웅). 첫 자리는 주인공이다. 디펜스에는 이 영웅들이 선다.
@export var party: Array[HeroData] = []
## 지금 받은 요청(퀘스트). 없으면 null.
@export var quest: QuestData
## 이번 디펜스를 시작한 요청 (웨이브 전 대화, 끝난 뒤 후퇴 등). 요청 없이 시작한 디펜스면 null.
@export var defense_quest: QuestData
## 디펜스가 끝나 최후의 성채로 후퇴하는 중인지 (탐색 화면이 후퇴 연출을 한다).
@export var pending_retreat: bool = false
## 최후의 성채로 옮겨 왔는지. 그 뒤 디펜스와 탐색은 최후의 성채에서 한다.
@export var at_last_wall: bool = false
## 맵에서 사라진 칸 이벤트 (맵 데이터 `entities`의 번호). 합류한 영웅 등.
@export var gone_entities: PackedInt32Array = PackedInt32Array()
## 후퇴하는 동안 일행 뒤를 함께 걷는 영웅들 (첫 성채를 지키던 영웅). 도중에 한 명씩 사라진다.
@export var retreat_companions: Array[HeroData] = []
## 후퇴하는 동안 새로 밝힌 칸 (맵 칸 번호). 스테이지 1이 끝나면 근원지와 최후의 성채를 빼고 다시 가린다.
@export var retreat_revealed: PackedInt32Array = PackedInt32Array()
## 튜토리얼 길에서 근원지를 발견하는 장면을 봤는지, 몬스터가 몰려오는 기운 대화를 봤는지.
## 디펜스에서 영웅마다 고른 성벽 위 자리 (영웅 데이터 → 자리 0~4). 다음 디펜스에서 그대로 쓴다.
@export var hero_slots: Dictionary = {}
@export var saw_travel_discovery: bool = false
@export var warned: bool = false
## 최후의 성채에서 깬 스테이지 수 (0이면 다음 디펜스가 스테이지 1).
@export var last_wall_stage: int = 0
## 이겨서 사라진 숨은 몬스터 무리 (맵 데이터 `encounters`의 번호).
@export var cleared_encounters: PackedInt32Array = PackedInt32Array()
## 지금 하는 탐색 전투의 무리 번호 (없으면 -1)와, 지면 돌아갈 칸 (들어오기 직전 칸).
@export var battle_encounter: int = -1
@export var battle_return_cell: Vector2i = Vector2i.ZERO
## 지금 하는 탐색 전투가 근원지 전투면 그 근원지 (맵 데이터 `entities`의 번호). 아니면 -1.
@export var battle_source: int = -1
## 지금 하는 탐색 전투가 일어난 맵 칸 (배경을 고른다, BattleBackdrop). 마주친 칸 또는 근원지 칸.
@export var battle_cell: Vector2i = Vector2i(-1, -1)
## 탐색에서 다친 영웅의 남은 체력 (영웅 데이터 → 체력). 없으면 체력이 가득하다. 디펜스가 시작되면 비운다 (모두 회복).
@export var hero_hp: Dictionary = {}
## 가진 아이템 (아무도 끼지 않은 것). 회차가 바뀌면 사라진다.
@export var inventory: Array[ItemData] = []
## 영웅마다 낀 장비 (영웅 데이터 → 칸 5개의 배열, EquipSlot 순서. 빈 칸은 null).
## 양손 무기는 왼손과 오른손 칸에 같은 아이템이 들어 있다.
@export var equipment: Dictionary = {}
## 탐색 맵에 떨어져 있는 아이템과 그 칸 (같은 번호끼리 짝). 디펜스에서 몬스터가 떨어뜨린 것. 그 칸에 가면 줍는다.
@export var dropped_items: Array[ItemData] = []
@export var dropped_cells: Array[Vector2i] = []
## 던전(동굴 속 작은 맵) 안이면 그 동굴의 원래 맵 칸. 밖이면 (-1, -1).
@export var dungeon_cave: Vector2i = Vector2i(-1, -1)
## 던전 안에서 밝혀진 칸 (던전 맵 칸마다 1). 밖에서는 비어 있다.
@export var dungeon_revealed: PackedByteArray = PackedByteArray()
## 들어간 던전의 상태 (동굴 칸 → {revealed, cleared, items, cells}). 회차가 바뀌면 사라져 던전이 다시 채워진다.
@export var dungeon_states: Dictionary = {}
## 던전에 들어가며 맡겨 둔 원래 맵의 것 {cell, cleared, items, cells}. 나오면 되돌린다.
@export var world_stash: Dictionary = {}


## 되돌리기용 복사본. 목록은 따로 복사해서 원본과 공유하지 않는다 (영웅 데이터 자체는 공유).
func copy() -> RunData:
	var other: RunData = RunData.new()
	other.round = round
	other.fog_clears = fog_clears
	other.explore_cell = explore_cell
	other.party = party.duplicate()
	other.gone_entities = gone_entities.duplicate()
	other.retreat_companions = retreat_companions.duplicate()
	other.retreat_revealed = retreat_revealed.duplicate()
	other.hero_slots = hero_slots.duplicate()
	other.saw_travel_discovery = saw_travel_discovery
	other.warned = warned
	other.last_wall_stage = last_wall_stage
	other.cleared_encounters = cleared_encounters.duplicate()
	other.hero_hp = hero_hp.duplicate()
	other.inventory = inventory.duplicate()
	other.dropped_items = dropped_items.duplicate()
	other.dropped_cells = dropped_cells.duplicate()
	other.equipment = {}
	for hero: Variant in equipment:
		other.equipment[hero] = (equipment[hero] as Array).duplicate()
	other.quest = quest
	other.defense_quest = defense_quest
	other.pending_retreat = pending_retreat
	other.at_last_wall = at_last_wall
	other.dungeon_cave = dungeon_cave
	other.dungeon_revealed = dungeon_revealed.duplicate()
	other.dungeon_states = dungeon_states.duplicate(true)
	other.world_stash = world_stash.duplicate(true)
	return other
