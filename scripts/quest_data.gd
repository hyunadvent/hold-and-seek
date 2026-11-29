class_name QuestData
extends Resource
## 탐색 중의 요청(퀘스트). 받으면 탐색 화면 오른쪽 아래 버튼이 이 퀘스트의 동작 이름이 된다.
## (퀘스트 내용과 문구는 내가 정한다. 지금은 튜토리얼의 "성벽으로 가"만 있다.)

enum Kind {
	## 첫 성채로 걸어가 사다리로 성벽에 올라가고 디펜스를 시작한다.
	GO_TO_WALL,
}

@export var kind: Kind = Kind.GO_TO_WALL
## 오른쪽 아래 버튼에 보이는 동작 이름.
@export var action_label: String = ""
## 퀘스트를 받았을 때 묻는 말 (바로 할지, 좀 더 돌아볼지).
@export var prompt: String = ""
## 바로 하기 / 좀 더 돌아보기 버튼 글자.
@export var go_now_label: String = ""
@export var stay_label: String = ""
## 이 요청으로 시작하는 디펜스에서, 장애물 배치가 끝나고 웨이브가 시작되기 전에 나오는 대화 (`data/dialogue/`).
@export_file("*.json") var defense_start_dialogue: String = ""
## 이 요청으로 시작한 디펜스가 끝나면(지든 이기든) 결과 화면 대신 최후의 성채로 후퇴한다 (프롤로그의 정해진 패배).
@export var retreat_after_defense: bool = false
## 후퇴하기 전 대화, 후퇴 길에서 멈췄을 때(근원지를 봤을 때) 대화.
@export_file("*.json") var retreat_dialogue: String = ""
@export_file("*.json") var discovery_dialogue: String = ""
## 최후의 성채 성벽 위에 올라온 뒤 대화. 대화가 끝나면 최후의 성채에서 디펜스(스테이지 1)를 준비한다.
@export_file("*.json") var arrival_dialogue: String = ""
## 이 요청으로 시작한 디펜스에서 일행이 성벽에 도착했을 때 이미 성벽 위에 서 있는 영웅들과 그 자리(0~4).
## 그 디펜스에서 함께 싸우고, 후퇴할 때 함께 가다가 도중에 한 명씩 사라진다 (일행에는 들어오지 않는다).
@export var garrison_heroes: Array[HeroData] = []
@export var garrison_slots: Array[int] = []
