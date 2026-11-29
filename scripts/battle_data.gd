class_name BattleData
extends Resource
## 탐색 전투(턴제) 한 판의 구성: 싸우는 영웅과 몬스터.
## 지금은 시험판이다. 턴 규칙의 수치(스킬 쿨타임을 턴으로 바꾸는 값, 버프·도발·보호막이 이어지는 턴)는
## 설계에 없어 임시로 정한 값이다.

## 싸우는 영웅 (위에서부터 화면 왼쪽에 선다).
@export var heroes: Array[HeroData] = []
## 싸우는 몬스터 (화면 오른쪽에 선다).
@export var enemies: Array[MonsterData] = []
## [임시] 스킬 쿨타임(초)을 턴으로 바꿀 때 한 턴의 초. 쿨타임 턴 = 올림(초 / 이 값).
@export var seconds_per_turn: float = 10.0
## [임시] 버프·도발·보호막이 이어지는 턴 수 (쓴 판의 남은 차례 + 다음 판까지).
@export var status_turns: int = 2
