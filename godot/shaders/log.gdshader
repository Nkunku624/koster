// Bark with glowing cracks (glow > 0 for logs in the fire), end grain on the caps.
shader_type spatial;
#include "res://shaders/noise.gdshaderinc"
uniform float glow = 0.0;
instance uniform float radius = 0.08;
varying vec3 op;
varying vec3 onrm;
void vertex() { op = VERTEX; onrm = NORMAL; }
void fragment() {
	vec3 col;
	float em = 0.0;
	if (abs(onrm.y) > 0.7) {
		float rr = length(op.xz) / radius;
		float rings = sin(rr * 38.0 + snoise(op * 30.0) * 2.0) * 0.5 + 0.5;
		col = mix(vec3(0.3, 0.2, 0.12), vec3(0.45, 0.31, 0.19), rings);
		col = mix(col, vec3(0.05, 0.035, 0.025), smoothstep(0.8, 0.95, rr));
		em = smoothstep(0.55, 0.8, snoise(vec3(op.xz * 40.0, TIME * 0.3)) * 0.5 + 0.5) * 1.6;
	} else {
		float a = atan(op.z, op.x);
		float grain = snoise(vec3(cos(a) * 6.0, sin(a) * 6.0, op.y * 1.5)) * 0.5 + 0.5;
		float blot = snoise(vec3(cos(a) * 2.0, sin(a) * 2.0, op.y * 4.0));
		col = mix(vec3(0.08, 0.055, 0.035), vec3(0.24, 0.16, 0.1), grain);
		col *= 1.0 - 0.6 * smoothstep(0.3, 0.7, blot);
		float cr = snoise(vec3(cos(a) * 4.0, sin(a) * 4.0, op.y * 9.0));
		em = 1.0 - smoothstep(0.0, 0.07, abs(cr));
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
	EMISSION = vec3(1.0, 0.35, 0.08) * em * glow;
}
