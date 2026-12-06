// Velvet / cloth: deep colour, soft sheen on the edges, fine weave, and an
// embroidered gold trim wherever the mesh mask (UV2.y) is above zero.
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 sheen_color : source_color = vec3(0.55, 0.4, 1.0);
uniform float sheen = 0.35;
uniform vec3 trim_color : source_color = vec3(0.95, 0.68, 0.26);
uniform bool use_trim = true;
// how many mask units wide the trim's soft edge is
uniform float trim_edge = 0.004;
uniform float weave_scale = 420.0;
uniform float roughness = 0.88;
uniform float flash = 0.0;

varying vec3 rest_pos;

void vertex() {
	rest_pos = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	vec3 base = albedo_from_color(COLOR) * tint;
	float trim = use_trim ? smoothstep(-trim_edge, trim_edge, UV2.y) : 0.0;
	float weave = vnoise3(rest_pos * weave_scale);
	float crumple = fbm3(rest_pos * 18.0);
	// tiny runes stitched into the trim
	float runes = step(0.55, vnoise3(rest_pos * vec3(140.0, 60.0, 140.0)));
	vec3 gold = trim_color * (0.6 + 0.4 * runes);
	ALBEDO = mix(mix(base * (0.85 + 0.3 * crumple), gold, trim), vec3(1.0, 0.55, 0.4), flash);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.7;
	METALLIC = trim * 0.8;
	ROUGHNESS = mix(roughness - weave * 0.1, 0.35, trim);
	NORMAL = bump_normal(NORMAL, VERTEX, weave * 0.0006 + crumple * 0.003 + runes * trim * 0.0008, 0.6);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.5);
	EMISSION = sheen_color * base * rim * sheen * 6.0 * (1.0 - trim) + gold * runes * trim * 0.08
			+ vec3(1.0, 0.4, 0.2) * flash * 0.6;
	BACKLIGHT = base * 0.4 * (1.0 - trim);
}
