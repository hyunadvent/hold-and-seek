class_name Element
## 공격과 몬스터의 속성.

enum Type { NONE, FIRE, WATER, EARTH, WIND, DARK, LIGHT }

const NAMES: Dictionary = {
	Type.NONE: "무속성",
	Type.FIRE: "화속성",
	Type.WATER: "수속성",
	Type.EARTH: "지속성",
	Type.WIND: "풍속성",
	Type.DARK: "어둠속성",
	Type.LIGHT: "빛속성",
}

## 스킬 연출 색 (임시).
const COLORS: Dictionary = {
	Type.NONE: Color(1.0, 0.85, 0.45),
	Type.FIRE: Color(1.0, 0.45, 0.2),
	Type.WATER: Color(0.35, 0.65, 1.0),
	Type.EARTH: Color(0.7, 0.55, 0.3),
	Type.WIND: Color(0.6, 1.0, 0.7),
	Type.DARK: Color(0.6, 0.35, 0.9),
	Type.LIGHT: Color(1.0, 1.0, 0.75),
}


## 몬스터가 받는 피해 배율.
## 무속성 몬스터는 어떤 속성 공격이든 모두 받는다.
## 속성 몬스터는 자기와 같은 속성의 공격만 same_rate(예: 0.7)만큼 받고, 다른 속성은 모두 받는다.
static func damage_rate(attack: Type, monster: Type, same_rate: float) -> float:
	if monster != Type.NONE and attack == monster:
		return same_rate
	return 1.0
