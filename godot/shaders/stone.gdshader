// Rock with snow on top: melted and wet on the side facing the fire, a cap left on the far side.
shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
varying vec3 wn;
varying vec3 wp;
void vertex() {
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 n = normalize(wn);
	float k = snoise(wp * 9.0) * 0.5 + 0.5;
	vec3 rock = mix(vec3(0.06, 0.062, 0.07), vec3(0.17, 0.175, 0.19), k);
	float away = dot(normalize(n.xz + 1e-4), normalize(wp.xz));
	float s = smoothstep(0.45, 0.75, n.y + 0.25 * away + snoise(wp * 14.0) * 0.18);
	ALBEDO = mix(rock, vec3(0.55, 0.58, 0.64), s);
	ROUGHNESS = mix(0.55, 0.8, s);
}
