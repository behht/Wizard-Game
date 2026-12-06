// Sculpted rocks: lavender-grey stone with cracks and strata, moss and
// glowing lichen on top. Mossy side is always up, however the rock is turned.
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

uniform vec3 moss_color : source_color = vec3(0.07, 0.15, 0.1);
uniform vec3 lichen_glow : source_color = vec3(0.3, 0.8, 1.0);
uniform float moss_amount = 0.55;

varying vec3 obj_pos;
varying vec3 world_normal;

void vertex() {
	obj_pos = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo_from_color(COLOR);
	float big = fbm3(obj_pos * 3.0);
	float fine = fbm3(obj_pos * 18.0);
	// crack lines
	float crack = 1.0 - smoothstep(0.0, 0.05, abs(vnoise3(obj_pos * 4.0) - 0.5));
	col *= 0.8 + 0.35 * big;
	col *= 1.0 - crack * 0.45;
	// moss on the top faces
	float up = clamp(world_normal.y, 0.0, 1.0);
	float moss = smoothstep(0.45, 0.8, up + (big - 0.5) * 0.6) * moss_amount;
	col = mix(col, moss_color * (0.7 + 0.6 * fine), moss);
	float lichen = step(0.82, vnoise3(obj_pos * 9.0)) * (1.0 - moss);
	ALBEDO = col;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.5;
	ROUGHNESS = mix(0.85, 1.0, moss);
	NORMAL = bump_normal(NORMAL, VERTEX, big * 0.02 + fine * 0.006 - crack * 0.01, 1.0);
	EMISSION = lichen_glow * lichen * 0.6;
}
