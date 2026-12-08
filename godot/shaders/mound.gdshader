// Smouldering ash mound: grey ash, radial glowing cracks, hot spots.
shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
uniform float glow = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	vec2 p = op.xz;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float n = snoise(vec3(p * 22.0, 0.0)) * 0.5 + 0.5;
	float n2 = snoise(vec3(p * 70.0, 3.0)) * 0.5 + 0.5;
	ALBEDO = mix(vec3(0.012, 0.01, 0.008), vec3(0.05, 0.045, 0.04), n * 0.75 + n2 * 0.25);
	ROUGHNESS = 1.0;
	float crack = snoise(vec3(cos(ang) * 3.0, sin(ang) * 3.0, r * 1.3 + 1.7));
	float cr = (1.0 - smoothstep(0.0, 0.05, abs(crack))) * smoothstep(0.8, 0.12, r);
	float hot = smoothstep(0.74, 0.86, snoise(vec3(p * 46.0, TIME * 0.2)) * 0.5 + 0.5) * smoothstep(0.75, 0.0, r);
	float pulse = 0.6 + 0.4 * snoise(vec3(p * 3.0, TIME * 0.6));
	EMISSION = vec3(1.0, 0.26, 0.03) * (cr * 1.8 + hot * 2.2) * glow * pulse;
}
