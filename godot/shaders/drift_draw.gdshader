shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
uniform float storm = 1.0;
uniform vec3 fire_pos = vec3(0.0, 0.9, 0.0);
uniform float fire_e = 1.0;
uniform float flash = 0.0;
varying vec3 wpos;
varying vec4 cust;
void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]) * sx, normalize(INV_VIEW_MATRIX[1]) * sy, normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	wpos = MODEL_MATRIX[3].xyz;
	cust = INSTANCE_CUSTOM;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = snoise(vec3(UV * vec2(3.0, 1.5) + vec2(TIME * 0.4, 0.0), cust.z)) * 0.5 + 0.5;
	float a = (1.0 - smoothstep(0.2, 1.0, r)) * (0.4 + 0.6 * n) * cust.w * storm;
	a *= (1.0 - smoothstep(16.0, 22.0, abs(wpos.x))) * smoothstep(2.0, 4.0, length(wpos.xz));
	vec3 d = wpos - fire_pos;
	ALBEDO = vec3(0.16, 0.19, 0.27) + vec3(1.0, 0.5, 0.2) * fire_e * 1.2 / (1.0 + dot(d, d) * 0.5) + vec3(0.6, 0.68, 0.9) * flash;
	ALPHA = a;
}
