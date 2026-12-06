// Ground colors picked by height and steepness: grass on flat bits,
// dirt patches, rock on slopes, snow on the mountain tops.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 grass_dark : source_color = vec3(0.05, 0.11, 0.1);
uniform vec3 grass_light : source_color = vec3(0.1, 0.2, 0.15);
uniform vec3 dirt_color : source_color = vec3(0.13, 0.1, 0.1);
uniform vec3 rock_color : source_color = vec3(0.22, 0.22, 0.3);
uniform vec3 snow_color : source_color = vec3(0.7, 0.76, 0.95);
uniform float snow_height = 40.0;

varying vec3 world_pos;
varying vec3 world_normal;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float big = vnoise(world_pos.xz * 0.07);
	float small = vnoise(world_pos.xz * 0.7);
	vec3 col = mix(grass_dark, grass_light, big * 0.7 + small * 0.3);

	float dirt = smoothstep(0.6, 0.75, vnoise(world_pos.xz * 0.045 + 13.0));
	col = mix(col, dirt_color * (0.8 + 0.4 * small), dirt * 0.85);

	float slope = 1.0 - world_normal.y;
	float rock = smoothstep(0.22, 0.36, slope + (small - 0.5) * 0.12);
	col = mix(col, rock_color * (0.75 + 0.5 * small), rock);

	float snow = smoothstep(snow_height - 4.0, snow_height + 4.0, world_pos.y + big * 8.0);
	snow *= 1.0 - smoothstep(0.5, 0.65, slope);
	col = mix(col, snow_color, snow);

	ALBEDO = col;
	ROUGHNESS = 0.95;
}
