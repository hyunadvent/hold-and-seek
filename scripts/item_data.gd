class_name ItemData
extends Resource
## 장비 아이템 하나. `data/items/` 아래 .tres 파일로 만든다.
## 장비 칸은 영웅마다 5개: 왼손, 오른손, 갑옷, 반지, 목걸이 (EquipSlot).
## 아이템은 직업 아이템(roles에 적은 직업만 낀다)과 전체 착용 아이템(roles가 비어 있음)으로 나뉜다.
## 한손 무기와 방패는 한 손씩(왼손이나 오른손), 양손 무기는 양손을 모두 차지한다.
## [임시] 아이템 효과는 아직 설계가 없어, 지금은 수치 세 가지(체력, 기본 공격, 스킬 피해)만 더한다.

## 어느 칸에 끼는지.
## - ONE_HAND: 한손 무기나 방패 (왼손이나 오른손 한 칸)
## - TWO_HAND: 양손 무기 (왼손과 오른손을 모두 차지)
enum Kind { ONE_HAND, TWO_HAND, ARMOR, RING, NECKLACE }

const KIND_NAMES: Dictionary = {
	Kind.ONE_HAND: "한손",
	Kind.TWO_HAND: "양손",
	Kind.ARMOR: "갑옷",
	Kind.RING: "반지",
	Kind.NECKLACE: "목걸이",
}

@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.ONE_HAND
## 낄 수 있는 직업 (HeroData.role). 비어 있으면 전체 착용 아이템 (누구나 낀다).
@export var roles: PackedStringArray = PackedStringArray()
## [임시] 최대 체력에 더한다.
@export var max_hp: float = 0.0
## [임시] 기본 공격 피해에 더한다 (버프 배율보다 먼저 더한다).
@export var attack: float = 0.0
## [임시] 액티브 스킬의 피해 효과(범위·직선 피해)에 더한다 (레벨 보너스처럼).
@export var skill_damage: float = 0.0


## 이 아이템을 그 칸에 낄 수 있는지.
func fits(slot: EquipSlot.Type) -> bool:
	match kind:
		Kind.ONE_HAND, Kind.TWO_HAND:
			return slot == EquipSlot.Type.LEFT_HAND or slot == EquipSlot.Type.RIGHT_HAND
		Kind.ARMOR:
			return slot == EquipSlot.Type.ARMOR
		Kind.RING:
			return slot == EquipSlot.Type.RING
		Kind.NECKLACE:
			return slot == EquipSlot.Type.NECKLACE
	return false


## 이 영웅이 낄 수 있는지 (직업 아이템이면 그 직업만).
func can_wear(hero: HeroData) -> bool:
	return roles.is_empty() or roles.has(hero.role)


## 누가 낄 수 있는지 ("전체 착용" 또는 "궁수·군기수 전용").
func get_roles_text() -> String:
	return "전체 착용" if roles.is_empty() else "%s 전용" % "·".join(roles)


## 효과 설명 (장비 화면에 보인다).
func get_stats_text() -> String:
	var parts: PackedStringArray = [KIND_NAMES[kind]]
	parts.append(get_roles_text())
	if max_hp != 0.0:
		parts.append("체력 %+d" % roundi(max_hp))
	if attack != 0.0:
		parts.append("기본 공격 %+d" % roundi(attack))
	if skill_damage != 0.0:
		parts.append("스킬 피해 %+d" % roundi(skill_damage))
	return " · ".join(parts)
