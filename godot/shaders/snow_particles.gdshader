// 150k snowflakes living in a wrapping box around the camp, pushed by gusty wind.
shader_type particles;
uniform float wind = 0.0;
uniform float wz = 0.0;
uniform float fall = 1.0;
uniform vec3 box = vec3(17.0, 14.0, 17.0);

float hsh(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 2147483647u) / 2147483647.0;
}

void start() {
	uint i = INDEX;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = vec3((hsh(i * 3u + 11u) - 0.5) * 2.0 * box.x, hsh(i * 3u + 12u) * box.y, (hsh(i * 3u + 13u) - 0.5) * 2.0 * box.z);
	CUSTOM.x = 0.3 + hsh(i * 7u + 5u) * 0.6;
	CUSTOM.y = hsh(i * 5u + 3u) * 6.283;
}

void process() {
	float v = CUSTOM.x;
	float ph = CUSTOM.y;
	VELOCITY = vec3(sin(TIME * 0.5 + ph) * 0.12 + wind * (0.6 + 0.5 * v),
		-v * fall + sin(TIME * 3.0 + ph) * wind * 0.05,
		wz + cos(TIME * 0.7 + ph * 1.3) * 0.1 * wind);
	vec3 p = TRANSFORM[3].xyz;
	if (p.x > box.x) { p.x -= 2.0 * box.x; } else if (p.x < -box.x) { p.x += 2.0 * box.x; }
	if (p.z > box.z) { p.z -= 2.0 * box.z; } else if (p.z < -box.z) { p.z += 2.0 * box.z; }
	if (p.y < 0.0) { p.y += box.y; }
	TRANSFORM[3].xyz = p;
}
