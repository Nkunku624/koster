shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/noise.gdshaderinc"
varying float seed;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]) * s, normalize(INV_VIEW_MATRIX[1]) * s, normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	seed = MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float n = snoise(vec3(UV * 3.0, seed + TIME * 0.1)) * 0.5 + 0.5;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.3, 1.0, r)) * (0.5 + 0.5 * n);
}
