class_name BossData
extends MonsterData
## 보스 몬스터. 몬스터와 같은 기본 공격(근접/원거리, 공격력, 공격 간격)에 더해,
## 영웅과 같은 방식의 액티브 스킬(SkillData: 효과 부품 + 수치)을 가진다.
## 보스는 스킬을 쿨타임마다 쓴다.

## 액티브 스킬.
@export var skill: SkillData

## 양손 내려치기 (사용자 요청: 성채 보스): 0보다 크면 기본 공격 대신 내려치기를 한다.
## 그림 "slam"을 보이고, 내려치는 칸(slam_hit_frame)에 발밑에서 이 반경(단위) 안에 있는 영웅 모두와 성벽에 기본 공격 피해를 준다.
## [임시] 반경은 그림의 충격파 고리 크기(가로 반지름 28칸 x 크기 2 = 약 56px)에 맞췄다.
@export var slam_radius: float = 0.0
## 내려치는 칸 (slam 그림의 몇째 칸, 0부터).
@export var slam_hit_frame: int = 4
