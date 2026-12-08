// Billboard flake, lit by the fire by distance, by the moon and by lightning.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 fire_pos = vec3(0.0, 0.9, 0.0);
uniform float fire_e = 1.0;
uniform float flash = 0.0;
uniform float moon = 1.0;
varying vec3 wpos;
void vertex() {
	mat4 mw = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * mw;
	wpos = MODEL_MATRIX[3].xyz;
	// keep flakes crisp dots: never bigger than ~5 px on a 900 px tall screen
	vec4 vc = VIEW_MATRIX * vec4(wpos, 1.0);
	float px = 0.05 * abs(PROJECTION_MATRIX[1][1]) * 0.5 * VIEWPORT_SIZE.y / max(-vc.z, 0.05);
	VERTEX *= min(1.0, 5.0 * VIEWPORT_SIZE.y / 900.0 / max(px, 1e-3));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	vec3 d = wpos - fire_pos;
	ALBEDO = vec3(0.3, 0.34, 0.42) * moon + vec3(1.0, 0.5, 0.2) * fire_e * 1.6 / (1.0 + dot(d, d) * 0.9) + vec3(0.6, 0.68, 0.9) * flash;
	ALPHA = (1.0 - smoothstep(0.55, 1.0, r)) * 0.95;
}
