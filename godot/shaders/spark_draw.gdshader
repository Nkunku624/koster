shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = COLOR.rgb * 5.0 * (1.0 - smoothstep(0.35, 1.0, r));
}
