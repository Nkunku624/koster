// Striped wool serape: random earthy bands with thin ochre threads.
shader_type spatial;
render_mode cull_disabled;
varying vec3 op;
void vertex() { op = VERTEX; }
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	float y = op.y * 30.0 + 40.0;
	float k = floor(y + 0.6 * sin(floor(y * 0.37) * 2.1));
	float f = fract(y);
	vec3 c[6] = { vec3(0.042, 0.023, 0.016), vec3(0.11, 0.025, 0.014), vec3(0.024, 0.015, 0.012), vec3(0.147, 0.068, 0.023), vec3(0.042, 0.023, 0.016), vec3(0.065, 0.042, 0.03) };
	vec3 col = c[int(h1(k) * 5.999)];
	if (h1(k + 17.0) < 0.4 && f < 0.12) {
		col = vec3(0.25, 0.14, 0.05);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
