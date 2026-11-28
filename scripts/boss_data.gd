class_name BossData
extends MonsterData
## 보스 몬스터. 몬스터와 같은 기본 공격(근접/원거리, 공격력, 공격 간격)에 더해,
## 영웅과 같은 방식의 액티브 스킬(SkillData: 효과 부품 + 수치)을 가진다.
## 보스는 스킬을 쿨타임마다 쓴다.

## 액티브 스킬.
@export var skill: SkillData
