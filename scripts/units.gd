class_name Units
## 설계 수치의 거리 단위. 게임 화면 높이를 100으로 본다 (640x360에서 1 = 3.6px).
## 영웅·스킬 데이터의 사거리, 범위(지름), 너비, 투사체 속도는 이 단위로 적는다.

const PX_PER_UNIT: float = 360.0 / 100.0


static func to_px(units: float) -> float:
	return units * PX_PER_UNIT
