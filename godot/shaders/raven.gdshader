// Glossy black feathers with a cold blue sheen at grazing angles.
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	ALBEDO = vec3(0.007, 0.008, 0.011);
	METALLIC = 0.35;
	ROUGHNESS = 0.3;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.8);
	EMISSION = vec3(0.026, 0.036, 0.075) * rim;
}
