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
## 연출을 그리는 곳.
var fx: SkillCaster
## 영웅 액티브 스킬 공격력 배율 (주인공 버프 등).
var damage_multiplier: float = 1.0
