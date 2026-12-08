shader_type sky;
#include "res://shaders/noise.gdshaderinc"

uniform vec3 moon_dir = vec3(-0.55, 0.42, -0.72);
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform vec3 flash_dir = vec3(0.0, 0.35, -1.0);

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.010, 0.016, 0.036), vec3(0.0012, 0.0022, 0.0065), pow(h, 0.5));
	if (!AT_CUBEMAP_PASS) {
		vec3 cell = floor(d * 420.0);
		float s = hash3(cell);
		float star = step(0.9975, s) * smoothstep(0.02, 0.12, d.y) * (0.35 + 0.65 * hash3(cell + 7.0));
		c += vec3(0.9, 0.93, 1.0) * star * 1.4 * (1.0 - storm);
		vec3 md = normalize(moon_dir);
		float cd = dot(d, md);
		float disc = smoothstep(0.99955, 0.99962, cd);
		float crater = snoise(d * 90.0) * 0.5 + 0.5;
		c += vec3(1.5, 1.45, 1.32) * disc * (0.75 + 0.25 * crater) * (1.0 - storm);
		c += vec3(0.1, 0.13, 0.22) * pow(max(cd, 0.0), 400.0) * (1.0 - storm);
		vec2 uv = d.xz / (max(d.y, 0.0) + 0.12);
		float k = fbm4(vec3(uv * 0.55 + vec2(TIME * 0.025, TIME * 0.01), TIME * 0.015)) * 0.5 + 0.5;
		vec3 base = vec3(0.004, 0.0055, 0.009) * (0.5 + 1.2 * k);
		float g = pow(max(dot(d, normalize(flash_dir)), 0.0), 5.0);
		vec3 lit = vec3(0.5, 0.58, 0.85) * flash * (0.06 + 1.3 * g) * (0.3 + 0.9 * k);
		float a = storm * mix(0.82, 1.0, smoothstep(0.3, 0.7, k)) * smoothstep(-0.06, 0.06, d.y);
		c = mix(c, base + lit, a);
	}
	COLOR = c;
}
