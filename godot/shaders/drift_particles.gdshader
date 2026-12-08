// Ground blizzard: wide translucent snow veils skimming the terrain with the wind.
shader_type particles;
uniform float wind = 0.0;
uniform vec3 box = vec3(22.0, 1.5, 22.0);

float hsh(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 2147483647u) / 2147483647.0;
}

float gh(vec2 q) {
	float x = q.x, z = q.y;
	float k = smoothstep(3.0, 12.0, length(q));
	float ax = max(0.0, abs(x) - 5.0 - 1.5 * sin(z * 0.05));
	return k * (0.35 * sin(x * 0.13) * cos(z * 0.11) + 0.18 * sin(x * 0.41 + z * 0.27) + 0.08 * sin(z * 0.9 - x * 0.5)
		+ 0.04 * sin(x * 1.7) * sin(z * 1.3) + 0.24 * max(0.0, sin(x * 0.55 + z * 0.21)) * max(0.0, cos(z * 0.37 - x * 0.12)))
		+ 0.05 * pow(ax, 1.7);
}

void start() {
	uint i = INDEX;
	float s = 2.5 + hsh(i * 9u + 4u) * 4.5;
	TRANSFORM = mat4(1.0);
	TRANSFORM[0].x = s * 1.8;
	TRANSFORM[1].y = s * 0.6;
	TRANSFORM[3].xyz = vec3((hsh(i * 9u + 1u) - 0.5) * 2.0 * box.x, 0.0, (hsh(i * 9u + 2u) - 0.5) * 2.0 * box.z);
	CUSTOM = vec4(0.15 + hsh(i * 9u + 3u) * 1.4, 0.8 + hsh(i * 9u + 5u) * 0.7, hsh(i * 9u + 6u) * 10.0, 0.08 + hsh(i * 9u + 7u) * 0.12);
}

void process() {
	VELOCITY = vec3(wind * CUSTOM.y * 1.4, 0.0, 0.0);
	vec3 p = TRANSFORM[3].xyz;
	if (p.x > box.x) { p.x -= 2.0 * box.x; }
	p.y = gh(p.xz) + CUSTOM.x;
	TRANSFORM[3].xyz = p;
}
