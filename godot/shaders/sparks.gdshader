// Sparks rising from the fire and wiggling in the hot air; burst = 1 for the shower when a log lands.
shader_type particles;
uniform float burst = 0.0;

float hsh(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 2147483647u) / 2147483647.0;
}

void start() {
	uint s = NUMBER * 7u + uint(RANDOM_SEED % 100000u) * 131u;
	float a = hsh(s + 1u) * 6.2832, r = hsh(s + 2u) * 0.28;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3(cos(a) * r, 0.2 + hsh(s + 3u) * 0.7, sin(a) * r);
	float sp = mix(0.45, 1.8, burst);
	VELOCITY = vec3((hsh(s + 4u) - 0.5) * sp, 0.9 + hsh(s + 5u) * mix(2.1, 3.4, burst), (hsh(s + 6u) - 0.5) * sp);
	CUSTOM = vec4(0.0, 0.9 + hsh(s + 7u) * 2.2, hsh(s + 8u) * 7.0, 0.0);
	COLOR = vec4(0.0);
}

void process() {
	CUSTOM.x += DELTA;
	float l = CUSTOM.x, ph = CUSTOM.z;
	if (l > CUSTOM.y) {
		ACTIVE = false;
	}
	VELOCITY.y *= 1.0 - 0.3 * DELTA;
	VELOCITY.x += sin(l * 5.0 + ph) * 1.1 * DELTA;
	VELOCITY.z += cos(l * 4.3 + ph) * 1.1 * DELTA;
	float k = max(0.0, 1.0 - l / CUSTOM.y);
	float b = k * k;  // x5 in the draw shader
	COLOR = vec4(b, b * (0.35 + 0.35 * k), b * 0.08, 1.0);
}
