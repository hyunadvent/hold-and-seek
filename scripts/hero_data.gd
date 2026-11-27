class_name HeroData
extends Resource
## 영웅 한 명의 데이터. `data/heroes/` 아래 .tres 파일로 만든다.
## 영웅 이름과 스킬은 기획자가 직접 정한다. 설계가 없는 동안은 임시 영웅을 쓴다.

@export var display_name: String = ""
## 스킬바 얼굴 자리에 보일 짧은 이름 (얼굴 그림이 생기기 전까지 쓴다).
@export var short_name: String = ""
@export var level: int = 1
## 스킬 1번, 2번, 3번. 아직 없는 칸은 null로 둔다.
@export var skills: Array[SkillData] = []
