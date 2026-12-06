// Wooden planks with grain. world_aligned = true uses world position (good for
// floors), false uses the mesh UVs (good for ramps and furniture).
shader_type spatial;

uniform vec3 wood_light : source_color = vec3(0.42, 0.27, 0.16);
uniform vec3 wood_dark : source_color = vec3(0.22, 0.13, 0.08);
uniform float planks_per_meter = 3.5;
uniform bool world_aligned = true;

varying vec3 world_pos;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_aligned ? world_pos.xz : UV * vec2(8.0, 1.5);
	float plank = floor(p.x * planks_per_meter);
	float along = p.y + hash11(plank) * 7.0;
	float seam_x = fract(p.x * planks_per_meter);
	float seam_y = fract(along * 0.5);
	float seam = max(1.0 - smoothstep(0.0, 0.05, seam_x), 1.0 - smoothstep(0.0, 0.015, seam_y));
	float grain = 0.5 + 0.5 * sin(along * 40.0 + sin(p.x * 30.0 + along * 3.0) * 2.0);
	vec3 col = mix(wood_dark, wood_light, 0.45 + 0.35 * hash11(plank + 5.0) + 0.2 * grain);
	ALBEDO = col * (1.0 - seam * 0.65);
	ROUGHNESS = 0.8;
}
