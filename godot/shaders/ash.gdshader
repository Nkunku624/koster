// Dark trampled ash around the fire fading into the snow, with an ember bed glowing at the rim of the mound.
shader_type spatial;
render_mode blend_mix, depth_draw_never;
#include "res://shaders/noise.gdshaderinc"
uniform float heat = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float rr = length(op.xz);
	float r = rr / 1.8;
	float n = snoise(vec3(op.xz * 9.0, 0.0)) * 0.5 + 0.5;
	float sp = snoise(vec3(op.xz * 45.0, 2.0));
	vec3 c = mix(vec3(0.008, 0.006, 0.005), vec3(0.019, 0.014, 0.011), smoothstep(0.0, 0.42, r));
	c = mix(c, vec3(0.06, 0.048, 0.04), smoothstep(0.42, 0.68, r));
	c = mix(c, vec3(0.1, 0.09, 0.08), smoothstep(0.68, 1.0, r));
	c *= 0.75 + 0.5 * n + step(0.75, sp) * 0.6 - step(0.75, -sp) * 0.5;
	float rj = r + (n - 0.5) * 0.08;
	float a = rj < 0.42 ? mix(1.0, 0.96, rj / 0.42) : rj < 0.68 ? mix(0.96, 0.65, (rj - 0.42) / 0.26) : mix(0.65, 0.0, clamp((rj - 0.68) / 0.32, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	float e1 = snoise(vec3(op.xz * 4.0, TIME * 0.22)) * 0.5 + 0.5;
	float e2 = snoise(vec3(op.xz * 12.0, TIME * 0.7)) * 0.5 + 0.5;
	float glow = pow(e1 * 0.65 + e2 * 0.35, 3.2) * smoothstep(1.0, 0.15, rr);
	EMISSION = vec3(6.0, 1.5, 0.22) * glow * (0.55 + 0.45 * heat) * step(rr, 1.0);
	ALPHA = max(a, smoothstep(1.0, 0.7, rr));
}
