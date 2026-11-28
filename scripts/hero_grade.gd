class_name HeroGrade
## 영웅 등급. 지금 들어간 영웅 5명이 직업별 에픽(Epic)의 기준이다.

enum Type { NORMAL, RARE, EPIC, LEGENDARY, MYTHIC }

const NAMES: Dictionary = {
	Type.NORMAL: "일반",
	Type.RARE: "희귀",
	Type.EPIC: "에픽",
	Type.LEGENDARY: "전설",
	Type.MYTHIC: "신화",
}

## 등급 색: 일반 회색, 희귀 파랑, 에픽 보라, 전설 금색, 신화 빨강.
const COLORS: Dictionary = {
	Type.NORMAL: Color(0.75, 0.75, 0.78),
	Type.RARE: Color(0.3, 0.55, 1.0),
	Type.EPIC: Color(0.7, 0.4, 1.0),
	Type.LEGENDARY: Color(1.0, 0.7, 0.2),
	Type.MYTHIC: Color(1.0, 0.25, 0.25),
}
