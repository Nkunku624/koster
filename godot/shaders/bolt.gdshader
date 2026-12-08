shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float intensity = 0.0;
void fragment() {
	ALBEDO = vec3(3.2, 3.6, 5.0) * intensity;
}
