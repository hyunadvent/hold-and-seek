class_name Units
## 설계 수치의 거리 단위. 게임 화면 높이를 100으로 본다 (640x360에서 1 = 3.6px).
## 영웅·스킬 데이터의 사거리, 범위(지름), 너비, 투사체 속도는 이 단위로 적는다.

const PX_PER_UNIT: float = 360.0 / 100.0


static func to_px(units: float) -> float:
	return units * PX_PER_UNIT


## 방어력이 공격력보다 커도 들어가는 최소 피해 (확정). 원래 피해가 이보다 작으면 원래 피해 그대로 (병력 화살 0.5 등).
const MIN_DAMAGE: float = 1.0


## 방어력: 받는 피해 한 번마다 방어력만큼 뺀다 (공격 15, 방어력 2면 13). 피해가 0이면 0.
static func apply_defense(damage: float, defense: float) -> float:
	if damage <= 0.0:
		return 0.0
	return maxf(damage - defense, minf(damage, MIN_DAMAGE))


## 바닥 위 두 점의 거리 (비스듬히 내려다보는 화면). 바닥의 원은 화면에서 세로가 squash배인 타원으로 보이므로,
## 세로 거리를 squash로 나눠 잰다. squash 1이면 보통 거리. 원형 스킬 범위·사거리가 쓴다.
static func ground_distance(a: Vector2, b: Vector2, squash: float) -> float:
	var d: Vector2 = b - a
	return Vector2(d.x, d.y / maxf(squash, 0.01)).length()
