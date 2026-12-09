class_name SkillVfx
extends Resource
## 스킬 이펙트 그림: 스프라이트 시트(칸이 격자로 놓인 PNG)를 차례로 보여 준다.
## 시트는 pixelfx로 만들었다 (`assets/vfx/`, MIT 라이선스).

@export var texture: Texture2D
## 한 칸 크기(px)와 한 줄의 칸 수, 전체 칸 수, 초당 칸 수.
@export var frame_size: Vector2i = Vector2i(16, 16)
@export var columns: int = 1
@export var frames: int = 1
@export var fps: float = 15.0
## 칸 안에서 조준한 곳에 놓을 점 (폭발이 땅에 닿는 곳).
@export var pivot: Vector2 = Vector2.ZERO
## 시트 그림에서 폭발이 퍼지는 반지름(px). 스킬 범위에 맞춰 이 값으로 크기를 줄이거나 늘린다.
@export var blast_radius: float = 50.0
## 시트의 이 시각부터 보여 준다 (운석이 떨어지는 앞부분을 건너뛰어 피해가 들어가는 순간에 맞춘다).
@export var start_time: float = 0.0
## 이 시각에 끝낸다 (뒤의 긴 연기를 자른다). 0이면 끝까지. 끝나기 전 fade_time 동안 흐려진다.
@export var end_time: float = 0.0
@export var fade_time: float = 0.5
## 되풀이 그림 (보호막처럼 계속 보이는 것). 켜면 끝 칸 다음에 첫 칸으로 돌아가고, end_time에 끝난다.
@export var loop: bool = false
## 영웅에게 붙이는 그림(버프, 치유, 보호막, 도발)의 크기 배율.
@export var hero_scale: float = 1.0
## 날아가는 그림(직선 스킬)의 속도(px/초).
@export var travel_speed: float = 0.0


func get_end_time() -> float:
	var full: float = float(frames) / fps
	if loop:
		return end_time if end_time > 0.0 else full
	return full if end_time <= 0.0 else minf(end_time, full)


## 디펜스 2D 조명 시험 (BattleLighting, [임시]): 이 그림이 나오는 동안 둘레를 비추는 빛. light_energy가 0이면 빛이 없다.
@export_group("빛")
@export var light_color: Color = Color(1.0, 0.85, 0.6)
@export var light_energy: float = 0.0
## 빛이 닿는 반지름(px, 화면).
@export var light_radius: float = 64.0
## 그림이 나온 뒤 가장 밝아지는 시각(초). 그때까지 light_start_rate배에서 오른다.
@export var light_peak_time: float = 0.1
@export var light_start_rate: float = 0.3
## 가장 밝은 뒤 이 시간(초)마다 1/e로 줄어든다. 0이면 줄지 않고 그림과 함께 흐려진다.
@export var light_decay: float = 0.3
