// Raymarched volumetric flame inside a unit box; stops at opaque geometry (logs, stones).
shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/noise.gdshaderinc"

uniform float heat = 1.0;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 lpos;
varying vec3 cam_l;

void vertex() {
	lpos = VERTEX;
	cam_l = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float dens(vec3 p, float t) {
	float y = p.y + 0.5;
	float n1 = fbm3(vec3(p.x * 5.0, p.y * 2.4 - t * 2.8, p.z * 5.0));
	float n2 = snoise(vec3(p.x * 12.0 + 3.1, p.y * 3.4 - t * 4.6, p.z * 12.0 - 1.7));
	vec2 off = vec2(n1, snoise(vec3(p.z * 2.4 + 7.0, p.y * 2.0 - t * 1.6, p.x * 2.4))) * 0.12 * y;
	float r = length(p.xz + off);
	float w = mix(0.44, 0.02, pow(y, 0.75));
	float d = 1.0 - r / w + n1 * 1.0 + n2 * 0.5 - y * 0.55;
	d *= smoothstep(0.0, 0.06, y) * smoothstep(1.0, 0.6, y) * smoothstep(0.5, 0.32, length(p.xz));
	return clamp(d, 0.0, 1.0);
}

vec3 ramp(float x) {
	vec3 a = vec3(0.22, 0.015, 0.0), b = vec3(1.0, 0.2, 0.015), c = vec3(1.0, 0.55, 0.1), e = vec3(1.0, 0.8, 0.42);
	return x < 0.35 ? mix(a, b, x / 0.35) : x < 0.7 ? mix(b, c, (x - 0.35) / 0.35) : mix(c, e, min((x - 0.7) / 0.3, 1.0));
}

void fragment() {
	vec3 ro = cam_l;
	vec3 rd = normalize(lpos - cam_l);
	vec3 inv = 1.0 / rd;
	vec3 t0 = (-0.5 - ro) * inv, t1 = (0.5 - ro) * inv;
	vec3 tn = min(t0, t1), tf = max(t0, t1);
	float a = max(max(max(tn.x, tn.y), tn.z), 0.0);
	float b = min(min(tf.x, tf.y), tf.z);
	// opaque scene depth -> local ray distance
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vp.xyz /= vp.w;
	vec3 wp = (INV_VIEW_MATRIX * vec4(vp.xyz, 1.0)).xyz;
	vec3 lh = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	b = min(b, dot(lh - ro, rd));
	if (b <= a) {
		discard;
	}
	const int N = 84;
	float dt = (b - a) / float(N);
	float t = a + dt * fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	float tm = TIME;
	vec3 col = vec3(0.0);
	for (int i = 0; i < N; i++) {
		vec3 p = ro + rd * t;
		float d = dens(p, tm);
		float m = smoothstep(0.1, 0.16, d);
		if (m > 0.0) {
			float y = p.y + 0.5;
			float temp = (0.22 + d) * (1.25 - y * 0.7) * (0.85 + 0.15 * heat);
			col += ramp(clamp(temp, 0.0, 1.0)) * m * dt * 2.6;
		}
		t += dt;
	}
	ALBEDO = col * (0.75 + 0.25 * heat);
}
