class_name TroopData
extends Resource
## 병력(화면에 보이지 않음)이 쏘는 화살의 수치. `data/defense/troops.tres`에서 고친다.

## 병력 1명이 1초에 쏘는 화살 수. 전체 발사 속도 = 병력 수 x 이 값.
@export var arrows_per_troop_per_second: float = 3.0
## 화살 한 발의 피해.
@export var arrow_damage: float = 0.5
## 화살이 날아가는 속도(px/초).
@export var arrow_speed: float = 240.0
## 사거리(px, 640x360 기준): 병력 한 명이 서 있는 성벽 위를 중심으로 한 반원의 반지름.
## 각 병력은 자기 반원 안의 몬스터만 쏜다.
@export var arrow_range: float = 200.0
