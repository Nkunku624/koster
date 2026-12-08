// Final touch on the rendered frame: 1-pixel sharpen (no blur anywhere), soft vignette, faint film grain.
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float sharpen = 0.6;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c0 = texture(screen_tex, SCREEN_UV).rgb;
	vec3 bl = (texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb + texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb + texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.25;
	vec3 c = clamp(c0 + (c0 - bl) * sharpen, 0.0, 1.0);
	float v = smoothstep(1.15, 0.3, length((SCREEN_UV - 0.5) * vec2(1.25, 1.0)));
	c *= mix(0.5, 1.0, v);
	float g = fract(sin(dot(SCREEN_UV * vec2(1717.0, 1313.0) + fract(TIME), vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * 0.01;
	COLOR = vec4(c, 1.0);
}
