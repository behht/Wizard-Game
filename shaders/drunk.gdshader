// Witch's Brew screen effect: double vision, swimmy wobble, smeared edges.
// intensity 0..1 grows with every brew you drink.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float intensity = 0.0;

void fragment() {
	float t = TIME;
	vec2 uv = SCREEN_UV;
	// slow seasick wobble
	vec2 wob = vec2(sin(uv.y * 6.0 + t * 1.3), cos(uv.x * 5.0 + t * 1.1)) * 0.006 * intensity;
	uv += wob;
	// double vision: a ghost copy drifting left and right
	vec2 ghost = vec2(sin(t * 0.7), sin(t * 0.53) * 0.4) * 0.025 * intensity;
	vec3 a = textureLod(screen, uv, 0.0).rgb;
	vec3 b = textureLod(screen, uv + ghost, 0.0).rgb;
	vec3 col = mix(a, (a + b) * 0.5, clamp(intensity * 1.4, 0.0, 1.0));
	// blurry edges
	float edge = smoothstep(0.25, 0.75, distance(SCREEN_UV, vec2(0.5)));
	vec3 blurred = textureLod(screen, uv, 2.5 * intensity).rgb;
	col = mix(col, blurred, edge * intensity);
	// warm boozy tint + vignette
	col *= mix(vec3(1.0), vec3(1.08, 0.95, 1.05), intensity);
	col *= 1.0 - edge * 0.45 * intensity;
	COLOR = vec4(col, 1.0);
}
