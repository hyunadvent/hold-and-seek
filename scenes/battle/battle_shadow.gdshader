shader_type canvas_item;
// 탐색 전투 그림의 발밑 그림자 나누기.
//  - 몬스터 그림(자료 묶음 Tiny RPG): 불투명 #534545
//  - 영웅 그림: 반투명 #311e1e (루이는 #544446)
// 이 색들은 몸에는 쓰이지 않는다.
// shadow_only = false: 그림자를 뺀 몸만 그린다 (몬스터·영웅 자신).
// shadow_only = true: 그림자만 한 색으로 불투명하게 그린다 (그림자 층). 그림자 층이 통째로 옅게 그려지므로
//   그림자끼리 겹쳐도 더 진해지지 않고, 그림자가 다른 몬스터·영웅 위에 올라오지 않는다.

uniform bool shadow_only = false;

const vec3 MONSTER_SHADOW = vec3(83.0, 69.0, 69.0) / 255.0;
const vec3 HERO_SHADOW = vec3(49.0, 30.0, 30.0) / 255.0;
const vec3 LOUIS_SHADOW = vec3(84.0, 68.0, 70.0) / 255.0;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	bool is_shadow = (texel.a > 0.99 && distance(texel.rgb, MONSTER_SHADOW) < 0.02)
			|| (texel.a > 0.2 && texel.a < 0.99
				&& (distance(texel.rgb, HERO_SHADOW) < 0.02 || distance(texel.rgb, LOUIS_SHADOW) < 0.02));
	if (is_shadow != shadow_only) {
		discard;
	}
	// 몸은 그대로 둔다 (COLOR에는 이미 그림 색과 modulate가 곱해져 있다. 그림 색을 또 곱하면 어두워진다).
	if (shadow_only) {
		COLOR = vec4(HERO_SHADOW, 1.0);
	}
}
