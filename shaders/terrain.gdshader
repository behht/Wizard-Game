// The ground. Picked by height and steepness: clumpy grass with pebbles and
// clover on flat bits, dirt patches, layered cliff rock on slopes, snow up
// high, and a worn cobbled road wherever the vertex colour's red says so.
// Detail fades out with distance so far hills stay calm.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/characters/common.gdshaderinc"

uniform vec3 grass_dark : source_color = vec3(0.04, 0.1, 0.09);
uniform vec3 grass_light : source_color = vec3(0.1, 0.21, 0.16);
uniform vec3 dirt_color : source_color = vec3(0.13, 0.1, 0.1);
uniform vec3 rock_color : source_color = vec3(0.24, 0.23, 0.32);
uniform vec3 snow_color : source_color = vec3(0.72, 0.78, 0.97);
uniform vec3 road_color : source_color = vec3(0.3, 0.28, 0.36);
uniform vec3 seam_glow : source_color = vec3(0.25, 0.5, 1.0);
uniform float snow_height = 40.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying float road;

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

// cell distance for cobbles / pebbles
vec2 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(hash12(n + g), hash12(n + g + 17.0));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d1, d2 - d1);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	road = COLOR.r;
}

void fragment() {
	float dist = length(VERTEX);
	float near_f = 1.0 - smoothstep(25.0, 70.0, dist);
	vec2 p = world_pos.xz;
	float big = vnoise(p * 0.07);
	float mid = vnoise(p * 0.7);
	float fine = vnoise(p * 6.0);
	float height = 0.0;

	// grass: clumps of light and dark, tiny clover blobs
	vec3 col = mix(grass_dark, grass_light, big * 0.6 + mid * 0.3 + fine * 0.1 * near_f);
	float clumps = smoothstep(0.55, 0.8, vnoise(p * 2.3));
	col *= 1.0 - clumps * 0.25;
	height += clumps * 0.02;
	// pebbles poking through
	vec2 pv = voronoi(p * 3.0);
	float pebble = (1.0 - smoothstep(0.18, 0.3, pv.x)) * step(0.72, hash12(floor(p * 3.0))) * near_f;
	col = mix(col, rock_color * (0.8 + 0.4 * fine), pebble);
	height += pebble * 0.03;

	float dirt = smoothstep(0.6, 0.75, vnoise(p * 0.045 + 13.0));
	col = mix(col, dirt_color * (0.75 + 0.5 * mid), dirt * 0.85);

	// cliffs: layered strata, triplanar so steep faces aren't stretched
	float slope = 1.0 - world_normal.y;
	float rock = smoothstep(0.22, 0.36, slope + (mid - 0.5) * 0.12);
	vec3 an = abs(world_normal);
	vec2 side_uv = an.x > an.z ? world_pos.zy : world_pos.xy;
	float strata = vnoise(vec2(side_uv.x * 0.3, side_uv.y * 2.2)) * 0.6 + vnoise(side_uv * 1.7) * 0.4;
	float cracks = 1.0 - smoothstep(0.0, 0.06, abs(vnoise(side_uv * 0.9) - 0.5));
	vec3 rock_col = rock_color * (0.6 + 0.6 * strata) * (1.0 - cracks * 0.5);
	col = mix(col, rock_col, rock);
	height += rock * (strata * 0.06 - cracks * 0.04);

	// the road: worn cobbles with faint glowing seams, like the tower
	vec2 cv = voronoi(p * 1.6);
	float cobble = smoothstep(0.04, 0.12, cv.y);
	float on_road = smoothstep(0.35, 0.75, road + (mid - 0.5) * 0.3);
	vec3 road_col = road_color * (0.7 + 0.4 * hash12(floor(p * 1.6 + 0.5))) * mix(0.35, 1.0, cobble);
	col = mix(col, road_col, on_road * (1.0 - rock));
	height += on_road * cobble * 0.04;

	float snow = smoothstep(snow_height - 4.0, snow_height + 4.0, world_pos.y + big * 8.0);
	snow *= 1.0 - smoothstep(0.5, 0.65, slope);
	col = mix(col, snow_color * (0.9 + 0.1 * fine), snow);

	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.6, snow);
	SPECULAR = 0.3 + snow * 0.3;
	NORMAL = bump_normal(NORMAL, VERTEX, height * near_f, 1.0);
	EMISSION = seam_glow * (1.0 - cobble) * on_road * 0.15 * near_f
		+ snow_color * snow * step(0.985, hash12(floor(p * 40.0))) * 0.6 * near_f;
}
