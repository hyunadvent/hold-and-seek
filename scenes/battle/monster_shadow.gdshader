shader_type canvas_item;
// 탐색 전투 몬스터 그림의 그림자 나누기. 자료 묶음(Tiny RPG) 그림에는 발밑 그림자(#534545)가 함께 그려져 있다.
// shadow_only = false: 그림자를 뺀 몸만 그린다 (몬스터 자신).
// shadow_only = true: 그림자만 그린다 (모든 몬스터 아래의 그림자 층). 그래서 그림자가 다른 몬스터 위에 올라오지 않는다.

uniform bool shadow_only = false;

const vec3 SHADOW_COLOR = vec3(83.0, 69.0, 69.0) / 255.0;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	bool is_shadow = texel.a > 0.5 && distance(texel.rgb, SHADOW_COLOR) < 0.02;
	if (is_shadow != shadow_only) {
		discard;
	}
	COLOR = texel * COLOR;
}
