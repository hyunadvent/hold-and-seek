class_name ExploreEntity
extends Resource
## 탐색 맵의 한 칸에 있는 것 (영웅, NPC, 근원). 이 칸으로는 들어가지 않고, 들어가려고 하면 이벤트가 일어난다.
## 영웅과 NPC는 대화를 시도한다 (화면 아래 대화창).
## (나중에 들어갈 것: 산 같은 이동 불가 지형, 포털)

## SIGN: 팻말 (단서). 그 칸으로는 못 들어가고, 다가가면 팻말의 글(dialogue)이 대화창에 뜬다.
enum Kind { HERO, NPC, SOURCE, SIGN }

@export var kind: Kind = Kind.HERO
## 맵 칸 좌표.
@export var cell: Vector2i = Vector2i.ZERO
## kind가 HERO일 때 그 영웅.
@export var hero: HeroData
## kind가 NPC 또는 SOURCE(몬스터 근원)일 때 이름.
@export var npc_name: String = ""
## 말을 걸면 나오는 대화 (`data/dialogue/` 아래 JSON 파일).
@export_file("*.json") var dialogue: String = ""
## 대화가 끝나면 받는 요청(퀘스트). 받으면 바로 할지 좀 더 돌아볼지 묻는다.
@export var quest: QuestData
## kind가 HERO일 때, 대화가 끝나면 일행에 합류하고 맵에서 사라지는지.
@export var joins_party: bool = false
## kind가 SOURCE일 때: 그 근원에서 나오는 몬스터 (근원지에 그 몬스터의 동상이 서 있다)와,
## 근원을 없애지 않으면 다음 디펜스에 더해지는 수. active_after_round 판이 지난 디펜스부터 더해지고,
## 그 판이 지난 뒤(첫 디펜스를 마친 뒤)부터 대화(dialogue)로 동상을 부숴 근원을 없앨 수 있다.
@export var statue_monster: MonsterData
@export var reinforcement_count: int = 0
@export var active_after_round: int = 0
## 최후의 성채로 옮긴 뒤의 디펜스에도 몬스터가 더해지는지. 첫 성채 근처의 근원(첫 웨이브)은 닿지 않는다.
@export var reaches_last_wall: bool = false
## kind가 SOURCE일 때: 이 근원지를 지키는 몬스터와의 전투. 있으면 다가갔을 때 대화 대신 이 전투가 시작되고,
## 이기면 근원이 사라진다 (전투로 없애는 근원지). 없으면 대화로 동상을 부순다.
@export var guard_battle: BattleData


func get_display_name() -> String:
	if kind == Kind.HERO and hero != null:
		return hero.display_name
	return npc_name
