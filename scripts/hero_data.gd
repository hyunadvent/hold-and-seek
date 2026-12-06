class_name HeroData
extends Resource
## 영웅 한 명의 데이터. `data/heroes/` 아래 .tres 파일로 만든다.
## 영웅 이름과 스킬은 기획자가 직접 정한다. 거리는 화면 높이 100 기준 단위다.
##
## 영웅은 액티브 스킬 하나만 쓴다.
## - 기본: skill
## - 부여효과 단계(Lv10~): special_skills 중 고른 하나 (special_choice)
## - 진화 단계(Lv20~): evolved_skills 중 고른 부여효과와 같은 번호의 것

@export var display_name: String = ""
## 스킬바 얼굴 자리에 보일 짧은 이름 (얼굴 그림이 생기기 전까지 쓴다).
@export var short_name: String = ""
## 등급 (일반/희귀/에픽/전설/신화).
@export var grade: HeroGrade.Type = HeroGrade.Type.NORMAL
## 직업 (군기수, 기사 등).
@export var role: String = ""
## 주인공인지. 주인공은 디펜스와 탐색대에서 뺄 수 없다.
@export var is_protagonist: bool = false
@export var level: int = 1
## 레벨 계수: 레벨이 1 오를 때마다 오르는 데미지. 추가 데미지 = 계수 x (레벨 - 1).
## 기본 공격과 액티브 스킬의 계수가 영웅마다 다르다.
@export var basic_attack_level_coef: float = 0.0
@export var skill_level_coef: float = 0.0
@export var max_hp: float = 0.0
## 방어력: 받는 피해 한 번마다 이만큼 줄어든다 (공격 15, 방어력 2면 13).
@export var defense: float = 0.0
## 임시 그림에서 이 영웅의 옷 색 (탐색 맵과 디펜스에서 영웅을 구분한다).
@export var color: Color = Color("3d4a7a")
## 영웅 스프라이트 (애니메이션 이름 "동작_방향", HeroSprite 참고). 없으면 color로 임시 그림을 그린다.
@export var sprite_frames: SpriteFrames
## 얼굴 그림 (스킬바와 대화 상자의 얼굴 자리). 없으면 short_name 글자를 쓴다.
@export var portrait: Texture2D
## 원거리 기본 공격이 나가는 곳 (방향 이름 → 발밑에서 그림 1배 픽셀로 잰 위치, 예: 멀린의 지팡이 끝).
## 쏘는 칸의 그림에서 잰다 (tools/<영웅>_sprite). 없는 방향은 몸 앞쪽 가운데에서 나간다.
@export var attack_points: Dictionary = {}
## 성벽 위에서 걷는 속도(단위/초). 근접 영웅이 성벽에 붙은 몬스터에게 갈 때 쓴다.
## 설계에 없어 임시로 정한 값이다.
@export var move_speed: float = 0.0
@export var basic_attack: BasicAttackData
## 액티브 스킬 (기본).
@export var skill: SkillData
## 부여효과(Lv10): 고를 수 있는 스킬들. 플레이어가 그중 하나를 고른다.
@export var special_skills: Array[SkillData] = []
## 고른 부여효과 번호 (0부터). 고르는 화면이 생기기 전까지는 여기서 정한다.
@export var special_choice: int = 0
## 진화(Lv20): special_skills와 같은 순서로, 고른 부여효과를 바탕으로 진화한 스킬.
## 하나뿐이면 어떤 부여효과를 골랐든 그것을 쓴다.
@export var evolved_skills: Array[SkillData] = []


## 지금 레벨에서 실제로 쓰는 액티브 스킬.
func get_active_skill(rules: HeroRules) -> SkillData:
	var stage: HeroRules.Stage = rules.get_stage(level)
	if stage == HeroRules.Stage.EVOLVED:
		var evolved: SkillData = _pick(evolved_skills)
		if evolved != null:
			return evolved
	if stage != HeroRules.Stage.BASE:
		var special: SkillData = _pick(special_skills)
		if special != null:
			return special
	return skill


func _pick(list: Array[SkillData]) -> SkillData:
	if list.is_empty():
		return null
	return list[clampi(special_choice, 0, list.size() - 1)]


## 레벨이 더해진 기본 공격 데미지 (버프 배율 적용 전).
func get_basic_damage() -> float:
	return basic_attack.damage + basic_attack_level_coef * (level - 1)


## 레벨 때문에 액티브 스킬의 데미지 효과(범위·직선 피해)에 더해지는 데미지.
func get_skill_damage_bonus() -> float:
	return skill_level_coef * (level - 1)
