// Skin for the sculpted characters: pores and wrinkles in the shader,
// light that bleeds through thin parts (ears glow red against the moon).
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

// 0.5 grey = use the vertex colour as is. Goblins tint it green, purple...
uniform vec3 tint : source_color = vec3(0.5, 0.5, 0.5);
uniform float tint_strength = 2.0;
uniform float pore_scale = 260.0;
uniform float pore_strength = 0.35;
uniform float roughness = 0.62;
uniform vec3 translucency : source_color = vec3(0.35, 0.08, 0.05);
uniform float metallic_amount = 0.0;
uniform float flash = 0.0; // hit flash

varying vec3 rest_pos;

void vertex() {
	rest_pos = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	vec3 col = albedo_from_color(COLOR) * tint * tint_strength;
	float pores = fbm3(rest_pos * pore_scale);
	float blotch = fbm3(rest_pos * 22.0);
	col *= 0.9 + 0.2 * blotch;
	ALBEDO = mix(col, vec3(1.0, 0.55, 0.4), flash);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = roughness - pores * 0.12;
	METALLIC = metallic_amount;
	SPECULAR = 0.4;
	NORMAL = bump_normal(NORMAL, VERTEX, pores * 0.0012 + blotch * 0.002, pore_strength);
	BACKLIGHT = translucency * tint * tint_strength;
	RIM = 0.25;
	RIM_TINT = 0.4;
	EMISSION = vec3(1.0, 0.4, 0.2) * flash * 0.6;
}
