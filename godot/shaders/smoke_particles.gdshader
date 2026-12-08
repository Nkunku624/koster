// Thin smoke column drifting up and to the side, growing and fading.
shader_type particles;

float hsh(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 2147483647u) / 2147483647.0;
}

void start() {
	uint s = NUMBER * 5u + uint(RANDOM_SEED % 100000u) * 17u;
	CUSTOM = vec4(0.0, 5.0 + hsh(s + 1u) * 3.0, (hsh(s + 2u) - 0.5) * 0.25, (hsh(s + 3u) - 0.5) * 0.25);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3(CUSTOM.z, 1.5, CUSTOM.w);
	VELOCITY = vec3(0.0);
}

void process() {
	CUSTOM.x += DELTA;
	if (CUSTOM.x > CUSTOM.y) {
		ACTIVE = false;
	}
	float t = CUSTOM.x / CUSTOM.y;
	float s = 0.5 + t * 2.8;
	TRANSFORM = mat4(1.0);
	TRANSFORM[0].x = s;
	TRANSFORM[1].y = s;
	TRANSFORM[2].z = s;
	TRANSFORM[3].xyz = vec3(CUSTOM.z + t * t * 1.4, 1.5 + t * 4.8, CUSTOM.w + t * 0.5);
	VELOCITY = vec3(0.0);
	float q = (1.0 - t) * (1.0 - t);
	COLOR = vec4(0.05 + 0.09 * q, 0.05 + 0.035 * q, 0.06, 0.08 * sin(3.14159 * min(1.0, t * 1.05)));
}
