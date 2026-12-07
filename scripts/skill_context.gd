class_name SkillContext
extends RefCounted
## 스킬 효과 부품에 넘기는 정보.

## 스킬을 쓴 영웅 번호.
var caster_index: int = -1
## 스킬을 쓴 영웅의 앞쪽 가운데 (전장 쪽).
var origin: Vector2 = Vector2.ZERO
## 조준한 위치 (위치 지정 스킬). 그 밖의 스킬은 영웅 자리.
var point: Vector2 = Vector2.ZERO
## 방향 스킬의 방향 (길이 1).
var direction: Vector2 = Vector2.UP
## 영웅 선택 스킬로 고른 영웅. 없으면 -1.
var target_hero: int = -1
var monsters: Array[Monster] = []
var squad: HeroSquad
## 스킬을 쓴 몬스터(보스 스킬일 때). 영웅 스킬이면 null.
var caster_node: Node2D
## 스킬이 만든 노드(레이저 등)를 붙일 곳 (전장).
var layer: Node2D
## 연출을 그리는 곳.
var fx: SkillCaster
## 영웅 액티브 스킬 공격력 배율 (주인공 버프 등).
var damage_multiplier: float = 1.0
## 영웅 레벨 때문에 데미지 효과에 더해지는 데미지. 배율보다 먼저 더한다: (데미지 + 이 값) x 배율.
var damage_bonus: float = 0.0
## 몬스터가 다가오는 방향 (사각 범위의 길이 방향). 디펜스는 아래(위에서 내려옴), 탐색 전투는 왼쪽.
var monster_direction: Vector2 = Vector2.DOWN
## 스킬을 쓴 전투 화면 (디펜스). 성채 수리·몬스터 되돌리기처럼 전투 전체에 닿는 효과가 쓴다. 탐색 전투는 null.
## 이 화면이 가진 함수: repair_wall(amount), push_monsters_back(), shake_screen(px, time).
var field: Object
