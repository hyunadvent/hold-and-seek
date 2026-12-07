class_name BasicAttackData
extends Resource
## 영웅의 기본 공격. 전투 중 쿨타임마다 알아서 쓴다. 거리는 화면 높이 100 기준 단위다.

enum Kind { RANGED, MELEE }
## 근접 공격 범위의 모양. 반원: 앞쪽 반원(지름 = area). 직사각형: 바라보는 방향으로 뻗은 긴 직사각형(rect_width x rect_length).
enum Shape { SEMICIRCLE, RECT }

@export var display_name: String = ""
@export var kind: Kind = Kind.RANGED
@export var damage: float = 0.0
## 사거리. 원거리는 이 거리 안의 몬스터를 노린다. 근접은 사거리를 쓰지 않고 아래 "범위"로 친다.
## 근접은 성벽에 붙은 몬스터에게 걸어가서, 영웅 앞쪽 반원(지름 = 범위) 안의 몬스터를 모두 친다.
@export var attack_range: float = 0.0
## 범위(지름). 원거리 광역이면 맞은 곳 둘레가 이 크기만큼 함께 맞는다. 0이면 한 마리만.
## 근접은 앞쪽 반원의 크기(지름)다.
@export var area: float = 0.0
## 근접 범위 모양. RECT이면 area 대신 아래 두 값을 쓴다.
@export var shape: Shape = Shape.SEMICIRCLE
## 직사각형 범위의 폭(바라보는 방향과 수직)과 길이(바라보는 방향). 영웅 앞쪽 가운데에서 뻗는다.
@export var rect_width: float = 0.0
@export var rect_length: float = 0.0
@export var element: Element.Type = Element.Type.NONE
@export var cooldown: float = 0.0
## 원거리 투사체 속도(단위/초). 설계에 없어 임시로 정한 값이다.
@export var projectile_speed: float = 0.0
## 원거리 곧은 광선: 켜면 투사체가 날아가지 않고, 쏘는 순간 맞으며 쏜 곳에서 맞은 곳까지 광선이 잠깐 보인다.
@export var beam: bool = false
## 광선 색 (가운데는 더 밝게 그린다).
@export var beam_color: Color = Color("ff3030")
## 광선이 나가기까지 기다리는 시간(초). 공격 그림에서 휘두르는 칸(그림 도구의 hit_frame / fps)에 맞춘다. 피해도 그때 들어간다.
@export var beam_delay: float = 0.0
## 공격 이펙트 그림.
## 원거리: 투사체 그림. 오른쪽을 보는 되풀이 그림이고, 날아가는 쪽으로 돌린다. pivot = 투사체 자리(화살촉 등), 크기 = hero_scale배.
## 근접: 있으면 범위 테두리 대신 이것을 보여 준다.
## SkillVfx.pivot = 공격이 나가는 점(손끝, 휘두르는 원의 가운데), blast_radius = 그 점에서 이펙트 끝까지의 길이(시트 px).
## 오른쪽을 보는 그림이어야 하고, 바라보는 방향으로 돌려 그리며 크기는 공격 범위 길이에 맞춘다.
@export var vfx: SkillVfx
## 이펙트를 바라보는 방향으로 돌릴지 (둔기 타격처럼 방향이 없는 그림은 끈다).
@export var vfx_rotate: bool = true
## 이펙트를 놓는 곳: 공격이 나가는 점에서 바라보는 방향으로 범위 길이의 몇 배 앞 (0이면 그 점).
@export var vfx_forward: float = 0.0


func is_rect() -> bool:
	return kind == Kind.MELEE and shape == Shape.RECT


## 직사각형 범위 (px). origin = 영웅 앞쪽 가운데, facing = 바라보는 방향 (위 또는 오른쪽처럼 축 방향).
func get_rect_px(origin: Vector2, facing: Vector2) -> Rect2:
	var width: float = Units.to_px(rect_width)
	var length: float = Units.to_px(rect_length)
	var far: Vector2 = origin + facing * length
	var side: Vector2 = Vector2(-facing.y, facing.x) * width * 0.5
	return Rect2(origin - side, Vector2.ZERO).expand(far + side).abs()


## 몬스터(중심, 반지름)가 직사각형 범위에 닿는지.
func rect_hits(origin: Vector2, facing: Vector2, center: Vector2, radius: float) -> bool:
	return get_rect_px(origin, facing).grow(radius).has_point(center)
