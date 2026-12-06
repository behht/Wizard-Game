// Everything else on a character: eyes, leather, wood, metal, crystals.
// The mask (UV2.y) blends in metal_color/metallic, or glow when glow_mask is on.
shader_type spatial;
#include "res://shaders/characters/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float roughness = 0.75;
uniform float metallic = 0.0;
uniform float mask_metallic = 0.0; // metal where the mask is 1
uniform float mask_roughness = 0.3;
uniform float glow = 0.0;          // emission from the albedo everywhere
uniform float mask_glow = 0.0;     // emission only where the mask is 1
uniform float detail_scale = 120.0;
uniform float detail_strength = 0.4;
uniform float specular = 0.5;
uniform float flash = 0.0;

varying vec3 rest_pos;

void vertex() {
	rest_pos = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	vec3 col = albedo_from_color(COLOR) * tint;
	float m = clamp(UV2.y, 0.0, 1.0);
	float detail = fbm3(rest_pos * detail_scale);
	ALBEDO = mix(col * (0.85 + 0.3 * detail), vec3(1.0, 0.55, 0.4), flash);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.6;
	METALLIC = mix(metallic, 1.0, m * mask_metallic);
	ROUGHNESS = mix(roughness - detail * 0.15, mask_roughness, m * step(0.01, mask_metallic + mask_glow));
	SPECULAR = specular;
	NORMAL = bump_normal(NORMAL, VERTEX, detail * 0.002, detail_strength);
	EMISSION = col * (glow + mask_glow * m) + vec3(1.0, 0.4, 0.2) * flash * 0.6;
}
