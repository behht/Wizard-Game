// Chunky cobblestones with glowing magic seams between them.
// Works on any shape (it projects from 3 sides), so slap it on walls,
// floors, paths, whatever.
shader_type spatial;

uniform vec3 stone_light : source_color = vec3(0.55, 0.5, 0.68);
uniform vec3 stone_dark : source_color = vec3(0.3, 0.28, 0.42);
uniform vec3 gap_color : source_color = vec3(0.05, 0.05, 0.1);
uniform vec3 seam_glow : source_color = vec3(0.25, 0.5, 1.0);
uniform float glow_strength = 1.2;
uniform float stones_per_meter = 1.7;
uniform float gap_width = 0.07;
uniform float seam_glow_amount = 0.35; // 0 = dark gaps, 1 = every gap glows

varying vec3 world_pos;
varying vec3 world_normal;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// x: distance to the stone's middle, y: distance to the nearest gap, z: stone id
vec3 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 best = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g) * 0.8 + 0.1;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				best = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(sqrt(d1), sqrt(d2) - sqrt(d1), hash12(best));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 w = pow(abs(world_normal), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = world_pos * stones_per_meter;
	// Pick the projection that faces this surface most (cheaper than blending all 3).
	vec2 uv = p.xz;
	if (w.x > w.y && w.x > w.z) {
		uv = vec2(p.z * 0.8, p.y);
	} else if (w.z > w.y) {
		uv = vec2(p.x * 0.8, p.y);
	}
	vec3 v = voronoi(uv);
	float edge = v.y;
	float gap = 1.0 - smoothstep(gap_width * 0.5, gap_width, edge);
	float bevel = smoothstep(0.0, 0.35, edge); // stones look rounded: darker near edges
	float speck = hash12(floor(uv * 14.0));
	vec3 stone = mix(stone_dark, stone_light, v.z * 0.8 + speck * 0.2);
	stone *= 0.55 + 0.45 * bevel;
	ALBEDO = mix(stone, gap_color, gap);
	ROUGHNESS = mix(0.85, 1.0, gap);
	float glowing = step(1.0 - seam_glow_amount, hash12(floor(uv * 0.5) + 3.0));
	float pulse = 0.7 + 0.3 * sin(TIME * 1.3 + v.z * 6.0);
	EMISSION = seam_glow * gap * glowing * glow_strength * pulse;
}
