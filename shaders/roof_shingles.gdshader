// Rounded purple roof shingles in rows. Uses the mesh UVs (cones and
// cylinders have them built in). cull_disabled so it looks right from inside too.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 shingle_light : source_color = vec3(0.42, 0.2, 0.72);
uniform vec3 shingle_dark : source_color = vec3(0.16, 0.07, 0.32);
uniform float rows = 14.0;
uniform float columns = 40.0;
uniform vec3 sparkle_color : source_color = vec3(0.7, 0.5, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float row = floor(UV.y * rows);
	vec2 q = vec2(UV.x * columns + mod(row, 2.0) * 0.5, UV.y * rows);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	// Scalloped bottom edge: distance from a circle hanging off each shingle.
	float d = length(vec2(f.x - 0.5, (1.0 - f.y) * 1.2));
	float shade = smoothstep(0.75, 0.2, d);
	float id = hash12(cell);
	vec3 col = mix(shingle_dark, shingle_light, 0.35 + 0.5 * shade * (0.7 + 0.3 * id));
	float edge = smoothstep(0.62, 0.7, d) * (1.0 - smoothstep(0.7, 0.8, d));
	col *= 1.0 - edge * 0.6;
	ALBEDO = col;
	ROUGHNESS = 0.6;
	float twinkle = step(0.985, id) * (0.5 + 0.5 * sin(TIME * 2.0 + id * 40.0));
	EMISSION = sparkle_color * twinkle * 1.5;
}
