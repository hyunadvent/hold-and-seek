class_name ExploreEntity
extends Resource
## 탐색 맵의 한 칸에 있는 것 (영웅, NPC, 근원). 이 칸으로는 들어가지 않고, 들어가려고 하면 이벤트가 일어난다.
## 영웅과 NPC는 대화를 시도한다 (화면 아래 대화창).
## (나중에 들어갈 것: 몬스터, 산·물 같은 이동 불가 지형, 근원, 포털, 아이템, 팻말)

enum Kind { HERO, NPC, SOURCE }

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


func get_display_name() -> String:
	if kind == Kind.HERO and hero != null:
		return hero.display_name
	return npc_name
