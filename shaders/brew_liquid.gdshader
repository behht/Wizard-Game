// Bubbly glowing potion soup for the cauldron. Change liquid_color from code
// to tint it (the cauldron does this while brewing).
shader_type spatial;

uniform vec3 liquid_color : source_color = vec3(0.25, 1.0, 0.45);
uniform float glow = 2.2;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV * 9.0;
	vec2 cell = floor(uv);
	float h = hash12(cell);
	float t = fract(TIME * (0.3 + h * 0.6) + h);
	vec2 center = cell + 0.5 + (vec2(hash12(cell + 2.0), hash12(cell + 9.0)) - 0.5) * 0.5;
	float r = length(uv - center);
	float bubble = smoothstep(0.08, 0.0, abs(r - t * 0.45)) * (1.0 - t);
	float swirl = 0.5 + 0.5 * sin(UV.x * 20.0 + TIME * 1.5) * sin(UV.y * 17.0 - TIME * 1.1);
	vec3 col = liquid_color * (0.6 + 0.4 * swirl) + vec3(1.0) * bubble * 0.6;
	ALBEDO = col * 0.4;
	EMISSION = col * glow;
	ROUGHNESS = 0.1;
}
