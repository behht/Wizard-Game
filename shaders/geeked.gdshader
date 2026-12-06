// The "geeked" screen effect from the weed potion: wobbly vision, colors
// shifting, little double vision, dreamy vignette. intensity goes 0..1.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

vec3 hue_shift(vec3 c, float a) {
	const vec3 k = vec3(0.57735);
	float ca = cos(a);
	return c * ca + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - ca);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	vec2 wobble = vec2(sin(uv.y * 9.0 + t * 1.7), cos(uv.x * 7.0 + t * 1.3)) * 0.006 * intensity;
	vec2 drift = vec2(sin(t * 0.7), cos(t * 0.5)) * 0.008 * intensity;
	vec3 a = textureLod(screen_texture, uv + wobble, 0.0).rgb;
	vec3 b = textureLod(screen_texture, uv + wobble + drift, 0.0).rgb; // double vision
	vec3 col = mix(a, b, 0.35 * intensity);
	// Rainbow fringe on the edges.
	float ca = 0.004 * intensity;
	col.r = mix(col.r, textureLod(screen_texture, uv + vec2(ca, 0.0), 0.0).r, intensity);
	col.b = mix(col.b, textureLod(screen_texture, uv - vec2(ca, 0.0), 0.0).b, intensity);
	col = mix(col, hue_shift(col, sin(t * 0.4) * 0.6), intensity);
	float grey = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, mix(vec3(grey), col, 1.6), intensity); // extra saturated
	float vig = smoothstep(0.85, 0.25, length(uv - 0.5));
	col *= mix(1.0, mix(0.55, 1.05, vig), intensity);
	col += vec3(0.08, 0.15, 0.04) * intensity * (1.0 - vig); // green haze round the edges
	COLOR = vec4(col, 1.0);
}
