// Hair and beards: strands running down the rest-pose Y axis, with a
// shimmering highlight band and soft rim light.
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
// strand frequency across (x, z) and along (y) the hair
uniform vec3 strand_scale = vec3(900.0, 14.0, 900.0);
uniform float roughness = 0.45;
uniform float rim_amount = 0.6;

varying vec3 rest_pos;

void vertex() {
	rest_pos = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	float strands = vnoise3(rest_pos * strand_scale);
	float clumps = vnoise3(rest_pos * strand_scale * 0.12);
	vec3 col = albedo_from_color(COLOR) * tint;
	col *= 0.7 + 0.45 * strands * (0.6 + 0.4 * clumps);
	ALBEDO = col;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.8;
	ROUGHNESS = roughness + 0.2 * (1.0 - strands);
	SPECULAR = 0.6;
	NORMAL = bump_normal(NORMAL, VERTEX, strands * 0.0012 + clumps * 0.002, 0.8);
	RIM = rim_amount;
	RIM_TINT = 0.7;
	BACKLIGHT = col * 0.5;
}
