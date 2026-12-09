class_name BattleData
extends Resource
## 탐색 전투(실시간 횡스크롤) 한 판의 구성: 싸우는 영웅과 몬스터.
## 영웅은 화면 왼쪽 1/6 자리에 한 줄로 서고, 몬스터는 오른쪽 5/6 자리에서 다가온다.

## 싸우는 영웅 (위에서부터 줄을 선다. 스킬바도 이 순서).
@export var heroes: Array[HeroData] = []
## 나오는 몬스터 종류와, 같은 번호의 enemy_counts가 그 수.
@export var enemies: Array[MonsterData] = []
@export var enemy_counts: Array[int] = []
## 탐색 전투의 기본 이동 속도(단위/초). 영웅과 몬스터가 같다 (영웅 데이터의 move_speed는 쓰지 않는다).
## 몬스터는 여기에 MonsterData.battle_speed_rate를 곱한다 (특수 몬스터만 1.5, 0.5 같은 값).
@export var base_move_speed: float = 11.0
## 같은 속성 공격을 받을 때의 피해 비율 (디펜스와 같은 값).
@export var same_element_rate: float = 0.7
## 이기면 얻는 아이템 (가방에 들어간다).
@export var reward_items: Array[ItemData] = []
## 2D 조명의 바탕 밝기 (ExploreBattleLighting, 전장 전체에 곱한다). 흰색이면 조명 전 밝기 그대로이고 배경 빛·스킬 빛만 더해진다 (디펜스 DefenseConfig.ambient와 같다).
@export var ambient: Color = Color.WHITE


## 나오는 몬스터를 한 마리씩 펼친 목록.
func get_enemy_list() -> Array[MonsterData]:
	var list: Array[MonsterData] = []
	for i: int in enemies.size():
		var count: int = enemy_counts[i] if i < enemy_counts.size() else 1
		for n: int in count:
			list.append(enemies[i])
	return list
