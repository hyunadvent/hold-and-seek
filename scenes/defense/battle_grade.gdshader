shader_type canvas_item;
// 디펜스 게임 화면 색 보정 (docs/art/defense_battlefield.md 4-2의 3번). 게임 SubViewportContainer에만 건다 (UI는 안 받는다).
// 값은 모두 [임시]: 화면을 보며 고친다.

uniform float saturation = 0.8;        // 채도 배율
uniform float contrast = 1.08;         // 대비 (0.5 기준)
uniform float brightness = 0.97;       // 밝기 배율
uniform vec3 shadow_tint : source_color = vec3(0.16, 0.13, 0.26);   // 어두운 곳이 기우는 색 (남보라)
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.86, 0.66); // 밝은 곳이 기우는 색 (따뜻하게)
uniform float shadow_amount = 0.22;
uniform float highlight_amount = 0.10;
uniform float vignette = 0.42;         // 가장자리 어두워지는 정도
uniform float vignette_start = 0.45;   // 가운데에서 이 거리부터 어두워진다 (화면 대각선 반 = 1)

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 c = src.rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= brightness;
	// 색조 이동: 어두운 곳은 남보라 쪽으로, 밝은 곳은 따뜻하게.
	float shadow_w = (1.0 - smoothstep(0.0, 0.45, luma)) * shadow_amount;
	float light_w = smoothstep(0.55, 1.0, luma) * highlight_amount;
	c = mix(c, c * 0.6 + shadow_tint * 0.4, shadow_w);
	c = mix(c, c * highlight_tint * 1.08, light_w);
	// 비네트: 가로가 긴 화면이라 세로는 덜 어둡게 (640x360 비율).
	vec2 d = (UV - 0.5) * vec2(1.0, 0.5625) * 2.0 / 1.147;
	float v = smoothstep(vignette_start, 1.0, length(d));
	c = mix(c, c * 0.55 + shadow_tint * 0.1, v * vignette);
	COLOR = vec4(clamp(c, 0.0, 1.0), src.a);
}
